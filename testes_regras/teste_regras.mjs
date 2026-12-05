// Testes das regras do Firestore (../firestore.rules) no emulador.
// Rodar:  cd testes_regras && npm install && npm test
// Simulam os acessos reais do app para cada perfil, inclusive os que devem falhar.

import { after, before, beforeEach, describe, test } from "node:test";
import { readFileSync } from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  addDoc,
  collection,
  deleteDoc,
  deleteField,
  doc,
  getCountFromServer,
  getDoc,
  getDocs,
  increment,
  limit,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from "firebase/firestore";

let ambiente;

before(async () => {
  ambiente = await initializeTestEnvironment({
    projectId: "demo-tcc-regras",
    firestore: {
      rules: readFileSync(new URL("../firestore.rules", import.meta.url), "utf8"),
      host: "127.0.0.1",
      port: 8085,
    },
  });
});

after(() => ambiente.cleanup());

beforeEach(async () => {
  await ambiente.clearFirestore();
  await ambiente.withSecurityRulesDisabled(async (contexto) => {
    const db = contexto.firestore();
    // Perfis só no documento (sem custom claim): testa o caminho de leitura do banco.
    await setDoc(doc(db, "DBSistemaTCC/dir"), { perfil: "Diretor" }); // variante antiga
    await setDoc(doc(db, "DBSistemaTCC/sec"), { perfil: "secretaria" });
    await setDoc(doc(db, "DBSistemaTCC/coord"), { perfil: "coordenacao" });
    await setDoc(doc(db, "DBSistemaTCC/prof"), { perfil: "professor" });
    await setDoc(doc(db, "DBSistemaTCC/aluno1"), { perfil: "aluno" });
    await setDoc(doc(db, "professores/prof"), { nome: "Maria", turmas: ["9º Ano A"] });
    await setDoc(doc(db, "funcionarios/dir"), { nome: "Carlos", perfil: "Diretor" });
    await setDoc(doc(db, "alunos/aluno1"), {
      nome: "João", turma: "9º Ano A", statusMatricula: "Ativo",
      riscoEvasao: 0.2, classificacaoRisco: "Baixo", aulasRegistradas: 10, faltas: 1,
    });
    await setDoc(doc(db, "alunos/aluno2"), { nome: "Ana", turma: "9º Ano A", statusMatricula: "Ativo" });
    await setDoc(doc(db, "alunos/aluno1/privado/dados"), {
      cpf: "000.000.000-00", faixaRenda: "baixa", responsavel: { nome: "Rui", telefone: "9" },
    });
    await setDoc(doc(db, "alunos/aluno2/privado/dados"), { cpf: "111.111.111-11" });
    await setDoc(doc(db, "alunos/aluno1/intervencoes/i1"), {
      tipo: "Contato com a família", descricao: "Ligação", responsavelUid: "sec", status: "Em andamento",
    });
    await setDoc(doc(db, "alunos/aluno1/disciplinas/Matemática"), { nome: "Matemática", notas: [8, 0, 0, 0] });
    await setDoc(doc(db, "ocorrencias/o1"), { professorUid: "prof", alunoUid: "aluno1" });
    await setDoc(doc(db, "ocorrencias/o2"), { professorUid: "outro", alunoUid: "aluno2" });
    await setDoc(doc(db, "modelos_ia/atual"), { versao: "x" });
    await setDoc(doc(db, "estatisticas_turmas/9o-ano-a"), { turma: "9º Ano A", alunosAtivos: 2, media: 7.1 });
  });
});

const como = (uid, claims) => ambiente.authenticatedContext(uid, claims).firestore();
const anonimo = () => ambiente.unauthenticatedContext().firestore();

describe("acesso sem login", () => {
  test("nada é público", async () => {
    await assertFails(getDoc(doc(anonimo(), "alunos/aluno1")));
    await assertFails(getDocs(collection(anonimo(), "alunos")));
    await assertFails(getDocs(collection(anonimo(), "DBSistemaTCC")));
  });
});

describe("aluno", () => {
  test("lê só o próprio documento e as próprias notas", async () => {
    const db = como("aluno1");
    await assertSucceeds(getDoc(doc(db, "alunos/aluno1")));
    await assertSucceeds(getDocs(collection(db, "alunos/aluno1/disciplinas")));
    await assertFails(getDoc(doc(db, "alunos/aluno2")));
    await assertFails(getDocs(collection(db, "alunos")));
  });

  test("não altera notas, frequência nem o risco", async () => {
    const db = como("aluno1");
    await assertFails(updateDoc(doc(db, "alunos/aluno1"), { notaMediaGeral: 10 }));
    await assertFails(updateDoc(doc(db, "alunos/aluno1"), { classificacaoRisco: "Baixo" }));
    await assertFails(setDoc(doc(db, "alunos/aluno1/disciplinas/Matemática"), { notas: [10, 10, 10, 10] }));
  });

  test("lê os próprios dados privados, mas não os altera nem vê as intervenções", async () => {
    const db = como("aluno1");
    await assertSucceeds(getDoc(doc(db, "alunos/aluno1/privado/dados")));
    await assertFails(getDoc(doc(db, "alunos/aluno2/privado/dados")));
    await assertFails(setDoc(doc(db, "alunos/aluno1/privado/dados"), { faixaRenda: "alta" }, { merge: true }));
    await assertFails(getDocs(collection(db, "alunos/aluno1/intervencoes")));
  });

  test("meu perfil: o aluno copia para a ficha só o e-mail já confirmado no login", async () => {
    const db = como("aluno1", { email: "joao.novo@familia.com" });
    // O e-mail do token (já confirmado pelo link) pode ir para os dados privados
    await assertSucceeds(updateDoc(doc(db, "alunos/aluno1/privado/dados"), { email: "joao.novo@familia.com" }));
    await assertSucceeds(updateDoc(doc(db, "DBSistemaTCC/aluno1"), { email: "joao.novo@familia.com" }));
    // Outro e-mail, outro campo ou a ficha de outro aluno: não
    await assertFails(updateDoc(doc(db, "alunos/aluno1/privado/dados"), { email: "qualquer@x.com" }));
    await assertFails(updateDoc(doc(db, "alunos/aluno1/privado/dados"), {
      email: "joao.novo@familia.com", faixaRenda: "alta",
    }));
    await assertFails(updateDoc(doc(como("aluno2", { email: "joao.novo@familia.com" }), "alunos/aluno1/privado/dados"), {
      email: "joao.novo@familia.com",
    }));
    // Professor continua sem acesso aos dados privados
    await assertFails(updateDoc(doc(como("prof", { email: "joao.novo@familia.com" }), "alunos/aluno1/privado/dados"), {
      email: "joao.novo@familia.com",
    }));
  });

  test("ninguém se promove", async () => {
    await assertFails(updateDoc(doc(como("aluno1"), "DBSistemaTCC/aluno1"), { perfil: "direcao" }));
    await assertSucceeds(updateDoc(doc(como("aluno1"), "DBSistemaTCC/aluno1"), { nome: "João S." }));
    await assertSucceeds(setDoc(doc(como("novo"), "DBSistemaTCC/novo"), { perfil: "aluno", nome: "Novo" }));
    await assertFails(setDoc(doc(como("novo2"), "DBSistemaTCC/novo2"), { perfil: "direcao" }));
  });
});

describe("professor", () => {
  test("lê a turma e lança chamada e média, mas não mexe no risco nem na situação", async () => {
    const db = como("prof");
    await assertSucceeds(getDocs(query(collection(db, "alunos"), where("turma", "==", "9º Ano A"))));
    await assertSucceeds(updateDoc(doc(db, "alunos/aluno1"), {
      aulasRegistradas: 11, faltas: 1, faltasJustificadas: 0, frequencia: 90.91,
      frequenciaAtualizadaEm: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(doc(db, "alunos/aluno1"), {
      notaMediaGeral: deleteField(), notaAtualizadaEm: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(db, "alunos/aluno1/disciplinas/Português"),
      { nome: "Português", notas: [7, 0, 0, 0] }, { merge: true }));
    await assertFails(updateDoc(doc(db, "alunos/aluno1"), { riscoEvasao: 0 }));
    await assertFails(updateDoc(doc(db, "alunos/aluno1"), { statusMatricula: "Evadido" }));
    await assertFails(getDocs(collection(db, "matriculas")));
    await assertFails(getDoc(doc(db, "alunos/aluno1/historicoRisco/h1")));
    await assertFails(getDoc(doc(db, "alunos/aluno1/privado/dados"))); // CPF, renda, responsável
    await assertFails(setDoc(doc(db, "alunos/aluno1/privado/dados"), { cpf: "x" }, { merge: true }));
    await assertFails(getDocs(collection(db, "alunos/aluno1/intervencoes")));
    await assertFails(addDoc(collection(db, "alunos/aluno1/intervencoes"), { responsavelUid: "prof" }));
    await assertSucceeds(getDoc(doc(db, "professores/prof")));
    await assertFails(getDoc(doc(db, "funcionarios/dir")));
  });

  test("atividades: lista as que publicou e só altera as suas", async () => {
    const db = como("prof");
    await assertSucceeds(addDoc(collection(db, "atividades"), { titulo: "Lista 1", turma: "9º Ano A", professorUid: "prof" }));
    await assertFails(addDoc(collection(db, "atividades"), { titulo: "Forjada", turma: "9º Ano A", professorUid: "outro" }));
    const minhas = await assertSucceeds(getDocs(query(collection(db, "atividades"), where("professorUid", "==", "prof"))));
    if (minhas.size !== 1) throw new Error(`esperava 1 atividade, veio ${minhas.size}`);
  });

  test("atividades: edita, fecha e marca quem fez só nas suas", async () => {
    await ambiente.withSecurityRulesDisabled(async (contexto) => {
      await setDoc(doc(contexto.firestore(), "atividades/a1"), {
        titulo: "Lista 1", turma: "9º Ano A", professorUid: "prof", status: "Ativa",
      });
    });
    const dono = como("prof");
    const outro = como("prof2", { perfil: "professor" });
    await assertSucceeds(updateDoc(doc(dono, "atividades/a1"), { titulo: "Lista 2", descricao: "Nova" }));
    await assertSucceeds(updateDoc(doc(dono, "atividades/a1"), { status: "Encerrada" }));
    await assertSucceeds(updateDoc(doc(dono, "atividades/a1"), { dataFim: new Date(2026, 11, 20) }));
    await assertFails(updateDoc(doc(outro, "atividades/a1"), { status: "Ativa" }));

    await assertSucceeds(setDoc(doc(dono, "atividades/a1/entregas/aluno1"), { alunoNome: "João", entregueEm: serverTimestamp() }));
    await assertSucceeds(getDocs(collection(dono, "atividades/a1/entregas")));
    await assertSucceeds(deleteDoc(doc(dono, "atividades/a1/entregas/aluno1")));
    await assertSucceeds(setDoc(doc(dono, "atividades/a1/entregas/aluno1"), { alunoNome: "João" }));

    await assertFails(getDocs(collection(outro, "atividades/a1/entregas")));
    await assertFails(setDoc(doc(outro, "atividades/a1/entregas/aluno2"), { alunoNome: "Ana" }));
    await assertFails(getDocs(collection(como("aluno1"), "atividades/a1/entregas")));
    await assertFails(setDoc(doc(como("aluno1"), "atividades/a1/entregas/aluno1"), { alunoNome: "João" }));
    await assertSucceeds(getDocs(collection(como("sec"), "atividades/a1/entregas")));
  });

  test("ocorrências: vê só as suas e registra em seu nome", async () => {
    const db = como("prof");
    await assertSucceeds(getDocs(query(collection(db, "ocorrencias"), where("professorUid", "==", "prof"))));
    await assertFails(getDocs(collection(db, "ocorrencias")));
    await assertSucceeds(addDoc(collection(db, "ocorrencias"), { professorUid: "prof", alunoUid: "aluno1" }));
    await assertFails(addDoc(collection(db, "ocorrencias"), { professorUid: "outro", alunoUid: "aluno1" }));
  });

  for (const [descricao, claims] of [
    ["com o perfil no custom claim", { perfil: "professor" }],
    ["sem custom claim (perfil lido do banco)", undefined],
  ]) {
    test(`chamada de uma turma de 40 alunos numa única gravação — ${descricao}`, async () => {
      await ambiente.withSecurityRulesDisabled(async (contexto) => {
        const db = contexto.firestore();
        for (let i = 0; i < 40; i++) {
          await setDoc(doc(db, `alunos/t${i}`), { nome: `A${i}`, turma: "9º Ano B", statusMatricula: "Ativo" });
        }
      });
      const db = como("prof", claims);
      const lote = writeBatch(db);
      lote.set(doc(db, "chamadas/9-ano-b_matematica_2026-10-13"), {
        turma: "9º Ano B", professorUid: "prof", presencas: {}, atualizadoEm: serverTimestamp(),
      });
      for (let i = 0; i < 40; i++) {
        lote.update(doc(db, `alunos/t${i}`), {
          aulasRegistradas: 1, faltas: i % 4 === 0 ? 1 : 0, faltasJustificadas: 0,
          frequencia: i % 4 === 0 ? 0 : 100, frequenciaAtualizadaEm: serverTimestamp(),
        });
      }
      await assertSucceeds(lote.commit());
    });
  }
});

describe("gestão", () => {
  test("secretaria matricula sem gravar campos de risco", async () => {
    const db = como("sec");
    const base = {
      nome: "Bia", turma: "8º Ano B", statusMatricula: "Ativo",
      aulasRegistradas: 0, faltas: 0, faltasJustificadas: 0, criadoEm: serverTimestamp(),
    };
    await assertSucceeds(addDoc(collection(db, "alunos"), base));
    // O resultado "vazio" é permitido (o aluno já entra na lista ordenada do painel)
    await assertSucceeds(addDoc(collection(db, "alunos"), {
      ...base, nomeBusca: "bia", riscoEvasao: null, classificacaoRisco: "Não calculado",
    }));
    await assertFails(addDoc(collection(db, "alunos"), { ...base, riscoEvasao: 0, classificacaoRisco: "Baixo" }));
    await assertFails(addDoc(collection(db, "alunos"), { ...base, riscoEvasao: null, classificacaoRisco: "Baixo" }));
    await assertFails(addDoc(collection(db, "alunos"), { ...base, riscoEvasao: 0.9 }));
    await assertFails(addDoc(collection(db, "alunos"), { ...base, riscoEvasao: null, perfilRisco: "forjado" }));
    await assertSucceeds(addDoc(collection(db, "matriculas"), { aluno: "Bia", turma: "8º Ano B", status: "Confirmada" }));
  });

  test("matrícula: dados pessoais só na subcoleção privada, gravados junto com o aluno", async () => {
    const db = como("sec");
    const base = { nome: "Bia", turma: "8º Ano B", statusMatricula: "Ativo", riscoEvasao: null };
    const lote = writeBatch(db);
    const aluno = doc(collection(db, "alunos"));
    lote.set(aluno, base);
    lote.set(doc(db, `alunos/${aluno.id}/privado/dados`), {
      cpf: "000", dataNascimento: "01/01/2012", responsavel: { nome: "Rui", telefone: "9" }, faixaRenda: "baixa",
    });
    lote.set(doc(collection(db, "matriculas")), { alunoUid: aluno.id, aluno: "Bia", status: "Confirmada" });
    await assertSucceeds(lote.commit());
    for (const pessoal of [{ cpf: "000" }, { faixaRenda: "baixa" }, { telefone: "9" }, { email: "a@b.co" }]) {
      await assertFails(addDoc(collection(db, "alunos"), { ...base, ...pessoal }));
      await assertFails(updateDoc(doc(db, "alunos/aluno2"), pessoal));
    }
    // Nem a direção recoloca dados pessoais no documento que os professores leem
    await assertFails(updateDoc(doc(como("dir"), "alunos/aluno2"), { responsavel: { nome: "Rui" } }));
  });

  test("gestão lê e corrige os dados privados", async () => {
    for (const uid of ["dir", "sec", "coord"]) {
      await assertSucceeds(getDoc(doc(como(uid), "alunos/aluno1/privado/dados")));
    }
    await assertSucceeds(setDoc(doc(como("sec"), "alunos/aluno1/privado/dados"), { telefone: "8" }, { merge: true }));
  });

  test("intervenções: assinadas por quem registra e só o desfecho muda depois", async () => {
    const db = como("sec");
    await assertSucceeds(getDocs(collection(db, "alunos/aluno1/intervencoes")));
    const nova = { tipo: "Reforço escolar", descricao: "Matemática", status: "Em andamento" };
    await assertSucceeds(addDoc(collection(db, "alunos/aluno1/intervencoes"), { ...nova, responsavelUid: "sec" }));
    await assertFails(addDoc(collection(db, "alunos/aluno1/intervencoes"), { ...nova, responsavelUid: "dir" }));
    await assertFails(addDoc(collection(db, "alunos/aluno1/intervencoes"), nova));
    await assertSucceeds(updateDoc(doc(db, "alunos/aluno1/intervencoes/i1"), {
      status: "Concluída", resultado: "Família compareceu", concluidaEm: serverTimestamp(), concluidaPorNome: "Pedro",
    }));
    await assertFails(updateDoc(doc(db, "alunos/aluno1/intervencoes/i1"), { descricao: "Reescrita" }));
    await assertFails(updateDoc(doc(db, "alunos/aluno1/intervencoes/i1"), { responsavelUid: "dir" }));
    await assertFails(deleteDoc(doc(db, "alunos/aluno1/intervencoes/i1")));
    await assertSucceeds(deleteDoc(doc(como("dir"), "alunos/aluno1/intervencoes/i1")));
    // O contador usado pelo painel e pelo treino é gravado junto com a intervenção
    await assertSucceeds(updateDoc(doc(db, "alunos/aluno1"), {
      totalIntervencoes: increment(1), ultimaIntervencaoEm: serverTimestamp(),
    }));
  });

  test("ficha do aluno: histórico e ocorrências", async () => {
    const db = como("coord");
    await assertSucceeds(getDocs(query(collection(db, "alunos/aluno1/historicoRisco"), orderBy("em", "desc"), limit(20))));
    await assertSucceeds(getDocs(query(collection(db, "ocorrencias"), where("alunoUid", "==", "aluno1"), limit(20))));
    await assertFails(addDoc(collection(db, "alunos/aluno1/historicoRisco"), { para: "Baixo" }));
  });

  test("meu perfil: o professor muda só o nome e o telefone do próprio cadastro", async () => {
    const db = como("prof");
    await assertSucceeds(updateDoc(doc(db, "professores/prof"), {
      nome: "Maria da Silva", telefone: "(91) 99999-0000", dadosAtualizadosEm: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(doc(db, "professores/prof"), { nome: "Maria da Silva", telefone: "" }));
    // Turmas, disciplinas, e-mail e matrícula continuam com a gestão
    await assertFails(updateDoc(doc(db, "professores/prof"), { nome: "Maria", disciplinas: ["Artes"] }));
    await assertFails(updateDoc(doc(db, "professores/prof"), { email: "outro@escola.test" }));
    await assertFails(updateDoc(doc(db, "professores/prof"), { matricula: 1 }));
    // Nome vazio ou telefone gigante não passam
    await assertFails(updateDoc(doc(db, "professores/prof"), { nome: "" }));
    await assertFails(updateDoc(doc(db, "professores/prof"), { telefone: "9".repeat(40) }));
    // Só o próprio cadastro, e só quem é professor
    await ambiente.withSecurityRulesDisabled(async (contexto) => {
      await setDoc(doc(contexto.firestore(), "professores/prof2"), { nome: "Rita Lima" });
    });
    await assertFails(updateDoc(doc(db, "professores/prof2"), { nome: "Rita Lima", telefone: "(91) 3333-0000" }));
    await assertFails(updateDoc(doc(como("aluno1"), "professores/prof"), { nome: "Maria", telefone: "x" }));
  });

  test("frequência: o professor consulta as aulas registradas da turma e disciplina", async () => {
    await ambiente.withSecurityRulesDisabled(async (contexto) => {
      await setDoc(doc(contexto.firestore(), "chamadas/9-ano-a_matematica_2026-10-13"), {
        turma: "9º Ano A", disciplina: "Matemática", professorUid: "prof", presencas: { aluno1: "falta" },
      });
    });
    const historico = (db) => getDocs(query(collection(db, "chamadas"),
      where("turma", "==", "9º Ano A"), where("disciplina", "==", "Matemática")));
    await assertSucceeds(historico(como("prof")));
    await assertSucceeds(historico(como("coord")));
    await assertFails(historico(como("aluno1")));
  });

  test("gestão atualiza turmas e disciplinas do professor", async () => {
    await assertSucceeds(updateDoc(doc(como("sec"), "professores/prof"), { turmas: ["9º Ano B"], disciplinas: ["Artes"] }));
    await assertFails(updateDoc(doc(como("prof"), "professores/prof"), { turmas: ["9º Ano B"] }));
    await assertFails(updateDoc(doc(como("aluno1"), "professores/prof"), { turmas: [] }));
  });

  test("troca de senha provisória: a própria pessoa limpa a marca, sem mudar o perfil", async () => {
    await ambiente.withSecurityRulesDisabled(async (contexto) => {
      await updateDoc(doc(contexto.firestore(), "DBSistemaTCC/prof"), { trocarSenha: true });
    });
    await assertSucceeds(updateDoc(doc(como("prof"), "DBSistemaTCC/prof"), { trocarSenha: false }));
    await assertFails(updateDoc(doc(como("prof"), "DBSistemaTCC/prof"), { trocarSenha: false, perfil: "direcao" }));
    await assertFails(updateDoc(doc(como("aluno1"), "DBSistemaTCC/prof"), { trocarSenha: false }));
  });

  test("tela de professores: gestão vê quem já tem conta", async () => {
    const consulta = (db) => query(collection(db, "DBSistemaTCC"),
      where("perfil", "in", ["professor", "Professor", "professora", "Professora"]));
    await assertSucceeds(getDocs(consulta(como("sec"))));
    await assertSucceeds(getDocs(consulta(como("sec", { perfil: "secretaria" }))));
    await assertFails(getDocs(consulta(como("prof"))));
    await assertFails(getDocs(consulta(como("aluno1"))));
  });

  test("calendário: gestão cria e apaga, os demais não acessam", async () => {
    const db = como("sec");
    const evento = { titulo: "Reunião de pais", data: new Date(2026, 10, 20), criadoPorUid: "sec" };
    const criado = await assertSucceeds(addDoc(collection(db, "eventos"), evento));
    await assertSucceeds(getDocs(query(collection(db, "eventos"), where("data", ">=", new Date(2026, 10, 1)), orderBy("data"))));
    await assertFails(addDoc(collection(db, "eventos"), { ...evento, criadoPorUid: "dir" }));
    await assertFails(addDoc(collection(como("prof"), "eventos"), { ...evento, criadoPorUid: "prof" }));
    await assertFails(getDocs(collection(como("aluno1"), "eventos")));
    await assertFails(updateDoc(doc(db, `eventos/${criado.id}`), { titulo: "Outro" }));
    await assertSucceeds(deleteDoc(doc(db, `eventos/${criado.id}`)));
  });

  for (const [descricao, claims] of [
    ['perfil antigo "Diretor" no banco', undefined],
    ["perfil no custom claim", { perfil: "direcao" }],
  ]) {
    test(`calendário: a consulta do mês funciona para a direção — ${descricao}`, async () => {
      await assertSucceeds(getDocs(query(collection(como("dir", claims), "eventos"),
        where("data", ">=", new Date(2026, 10, 1)), where("data", "<", new Date(2026, 11, 1)), orderBy("data"))));
    });
  }

  test('direção (perfil antigo "Diretor") muda a situação, mas não o risco', async () => {
    const db = como("dir");
    await assertSucceeds(updateDoc(doc(db, "alunos/aluno1"), {
      statusMatricula: "Evadido", evadiu_historico: 1, situacaoAtualizadaEm: serverTimestamp(),
    }));
    // Tentar forjar o risco (mudança real de valor) é bloqueado até para a direção
    await assertFails(updateDoc(doc(db, "alunos/aluno1"), { classificacaoRisco: "Alto", riscoEvasao: 1 }));
    await assertSucceeds(getDoc(doc(db, "modelos_ia/atual")));
    await assertFails(setDoc(doc(db, "modelos_ia/atual"), { versao: "forjada" }));
    await assertSucceeds(getDocs(collection(db, "DBSistemaTCC")));
    await assertSucceeds(getDoc(doc(db, "funcionarios/dir")));
    await assertSucceeds(getDoc(doc(db, "alunos/aluno1/historicoRisco/h1")));
    await assertSucceeds(getCountFromServer(collection(db, "ocorrencias")));
  });

  test("painel: lista paginada por risco e resumo por turma", async () => {
    const db = como("dir");
    await assertSucceeds(getDocs(query(collection(db, "alunos"),
      where("statusMatricula", "==", "Ativo"), orderBy("riscoEvasao", "desc"), limit(50))));
    await assertSucceeds(getCountFromServer(query(collection(db, "alunos"),
      where("statusMatricula", "==", "Ativo"), where("classificacaoRisco", "==", "Alto"))));
    await assertSucceeds(getDocs(collection(db, "estatisticas_turmas")));
    await assertFails(setDoc(doc(db, "estatisticas_turmas/9o-ano-a"), { media: 10 }));
    await assertFails(getDocs(collection(como("prof"), "estatisticas_turmas")));
    await assertFails(getDocs(collection(como("aluno1"), "estatisticas_turmas")));
  });

  test("só a direção altera perfis de acesso", async () => {
    await assertSucceeds(getDocs(collection(como("coord"), "alunos")));
    await assertFails(updateDoc(doc(como("coord"), "DBSistemaTCC/prof"), { perfil: "direcao" }));
    await assertFails(updateDoc(doc(como("sec"), "DBSistemaTCC/prof"), { perfil: "direcao" }));
    await assertSucceeds(updateDoc(doc(como("dir"), "DBSistemaTCC/prof"), { perfil: "coordenacao" }));
  });
});
