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
  deleteField,
  doc,
  getCountFromServer,
  getDoc,
  getDocs,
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
    await assertSucceeds(getDoc(doc(db, "professores/prof")));
    await assertFails(getDoc(doc(db, "funcionarios/dir")));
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
      nome: "Bia", turma: "8º Ano B", faixaRenda: "baixa", statusMatricula: "Ativo",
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
