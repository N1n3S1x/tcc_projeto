"""Remoção dos alunos de teste das turmas antigas (criar_usuarios_teste.py),
com um Firestore e um Firebase Auth em memória."""

import io
import re
import unittest
from contextlib import redirect_stdout
from types import SimpleNamespace

from apoio import PASTA_IA

import criar_usuarios_teste as script


class _Snap:
    def __init__(self, caminho, dados, referencia):
        self.id = caminho[-1]
        self.exists = dados is not None
        self._dados = dados
        self.reference = referencia

    def to_dict(self):
        return dict(self._dados) if self._dados is not None else None


class _Ref:
    def __init__(self, banco, caminho):
        self.banco, self.caminho = banco, caminho

    def get(self):
        return _Snap(self.caminho, self.banco.docs.get(self.caminho), self)

    def delete(self):
        self.banco.docs.pop(self.caminho, None)

    def collection(self, nome):
        return _Colecao(self.banco, self.caminho + (nome,))


class _Colecao:
    def __init__(self, banco, caminho):
        self.banco, self.caminho = banco, caminho

    def document(self, nome):
        return _Ref(self.banco, self.caminho + (nome,))

    def stream(self):
        for caminho, dados in list(self.banco.docs.items()):
            if caminho[:-1] == self.caminho:
                yield _Snap(caminho, dados, _Ref(self.banco, caminho))


class _Banco:
    def __init__(self, docs):
        self.docs = {tuple(caminho.split("/")): dados for caminho, dados in docs.items()}

    def collection(self, nome):
        return _Colecao(self, (nome,))

    def recursive_delete(self, referencia):
        for caminho in [c for c in self.docs if c[: len(referencia.caminho)] == referencia.caminho]:
            del self.docs[caminho]

    def existe(self, caminho):
        return tuple(caminho.split("/")) in self.docs


class _Auth:
    class UserNotFoundError(Exception):
        pass

    def __init__(self, contas):
        self.contas = dict(contas)  # uid -> custom claims

    def get_user(self, uid):
        if uid not in self.contas:
            raise self.UserNotFoundError(uid)
        return SimpleNamespace(custom_claims=self.contas[uid])

    def delete_user(self, uid):
        del self.contas[uid]


def _cenario():
    banco = _Banco({
        "alunos/velho1": {"nome": "Ana", "turma": "9º Ano A", "desfechoAprendido": {"desfecho": 1}},
        "alunos/velho1/disciplinas/Português": {"notas": [7.0]},
        "alunos/velho1/privado/dados": {"cpf": "000"},
        "alunos/velho2": {"nome": "Bia", "turma": "Turma A"},
        "alunos/equipe": {"nome": "Doc com id de conta de equipe", "turma": "8º Ano B"},
        "alunos/novo1": {"nome": "Caio", "turma": "1ª Série A"},
        "alunos/novo1/disciplinas/Física": {"notas": [8.0]},
        "DBSistemaTCC/velho1": {"perfil": "aluno"},
        "DBSistemaTCC/equipe": {"perfil": "direcao"},
        "DBSistemaTCC/novo1": {"perfil": "aluno"},
        "matriculas/m1": {"alunoUid": "velho1", "turma": "9º Ano A"},
        "matriculas/m2": {"alunoUid": "novo1", "turma": "1ª Série A"},
        "ocorrencias/o1": {"alunoUid": "velho2", "turma": "Turma A"},
        "ocorrencias/o2": {"alunoUid": "novo1", "turma": "1ª Série A"},
        "chamadas/c1": {"turma": "9º Ano A", "presencas": {"velho1": True}},
        "chamadas/c2": {"turma": "1ª Série A", "presencas": {"novo1": True}},
        "atividades/a1": {"turma": "8º Ano B"},
        "atividades/a1/entregas/velho1": {"feita": True},
        "atividades/a2": {"turma": "2ª Série A"},
        "professores/p1": {"nome": "Rita", "turmas": ["9º Ano A", "1ª Série A"], "disciplinas": ["Português", "Física"]},
        "professores/p2": {"nome": "Gil", "turmas": ["3ª Série B"], "disciplinas": ["Química"]},
    })
    auth = _Auth({"velho1": {"perfil": "aluno"}, "equipe": {"perfil": "direcao"}, "novo1": {"perfil": "aluno"}})
    return banco, auth


def _rodar(banco, auth, aplicar):
    saida = io.StringIO()
    with redirect_stdout(saida):
        contagem = script.remover_turmas_antigas(banco, auth, aplicar=aplicar)
    return contagem, saida.getvalue()


class TestRemoverTurmasAntigas(unittest.TestCase):
    def test_sem_aplicar_so_mostra(self):
        banco, auth = _cenario()
        antes = dict(banco.docs)
        contagem, saida = _rodar(banco, auth, aplicar=False)
        self.assertEqual(banco.docs, antes)
        self.assertEqual(len(auth.contas), 3)
        self.assertEqual(
            contagem,
            {"alunos": 3, "matriculas": 1, "ocorrencias": 1, "chamadas": 1, "atividades": 1, "contas": 0},
        )
        self.assertIn("Ana  (9º Ano A)", saida)
        self.assertIn("Nada foi apagado", saida)

    def test_aplicar_apaga_so_o_que_e_das_turmas_antigas(self):
        banco, auth = _cenario()
        contagem, saida = _rodar(banco, auth, aplicar=True)

        for caminho in ["alunos/velho1", "alunos/velho1/disciplinas/Português", "alunos/velho1/privado/dados",
                        "alunos/velho2", "alunos/equipe", "DBSistemaTCC/velho1", "matriculas/m1",
                        "ocorrencias/o1", "chamadas/c1", "atividades/a1", "atividades/a1/entregas/velho1"]:
            self.assertFalse(banco.existe(caminho), caminho)
        for caminho in ["alunos/novo1", "alunos/novo1/disciplinas/Física", "DBSistemaTCC/novo1", "matriculas/m2",
                        "ocorrencias/o2", "chamadas/c2", "atividades/a2", "professores/p1", "professores/p2"]:
            self.assertTrue(banco.existe(caminho), caminho)

        self.assertEqual(contagem["contas"], 1)
        self.assertNotIn("velho1", auth.contas)
        self.assertIn("novo1", auth.contas)
        # Conta de equipe nunca é apagada, mesmo com o id de um aluno removido
        self.assertIn("equipe", auth.contas)
        self.assertTrue(banco.existe("DBSistemaTCC/equipe"))
        self.assertIn("perfil de equipe", saida)
        self.assertIn("Atualizar modelo", saida)  # Ana tinha desfecho aprendido
        self.assertIn("Rita (9º Ano A, Português)", saida)
        self.assertNotIn("Gil", saida)

    def test_rodar_de_novo_nao_encontra_nada(self):
        banco, auth = _cenario()
        _rodar(banco, auth, aplicar=True)
        contagem, _ = _rodar(banco, auth, aplicar=True)
        self.assertEqual(sum(contagem.values()), 0)


class TestListasDaEscola(unittest.TestCase):
    def test_mesmas_listas_do_app(self):
        dart = (PASTA_IA.parent / "lib" / "service" / "escola.dart").read_text(encoding="utf-8")

        def lista(nome):
            corpo = re.search(rf"{nome}\s*=\s*\[(.*?)\];", dart, re.S).group(1)
            return re.findall(r'"([^"]+)"', corpo)

        self.assertEqual(script.TURMAS, lista("turmasDaEscola"))
        self.assertEqual(script.DISCIPLINAS, lista("disciplinasDaEscola"))
        self.assertTrue(set(script.DISCIPLINAS_DA_PROFESSORA) <= set(script.DISCIPLINAS))


if __name__ == "__main__":
    unittest.main()
