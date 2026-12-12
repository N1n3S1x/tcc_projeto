"""O repositório junta as notas de `alunos/{id}/disciplinas` a cada aluno (banco
falso, sem rede): é delas que a API tira a média geral."""

import unittest

import apoio  # noqa: F401
from preprocessamento import NOTAS_DAS_DISCIPLINAS
from repositorio import RepositorioFirestore


class _Documento:
    def __init__(self, dados):
        self._dados = dados

    def to_dict(self):
        return self._dados


class _Disciplinas:
    def __init__(self, documentos):
        self.documentos = documentos
        self.campos = None

    def select(self, campos):
        self.campos = campos
        return self

    def stream(self):
        return iter(_Documento(d) for d in self.documentos)


class _Aluno:
    def __init__(self, banco, aluno_id):
        self.banco, self.aluno_id = banco, aluno_id

    def collection(self, nome):
        assert nome == "disciplinas"
        return self.banco.colecao_disciplinas(self.aluno_id)


class _Alunos:
    def __init__(self, banco):
        self.banco = banco

    def document(self, aluno_id):
        return _Aluno(self.banco, aluno_id)


class _BancoFalso:
    def __init__(self, disciplinas):
        self.disciplinas = disciplinas  # aluno_id -> documentos de alunos/{id}/disciplinas

    def collection(self, nome):
        assert nome == "alunos"
        return _Alunos(self)

    def colecao_disciplinas(self, aluno_id):
        return _Disciplinas(self.disciplinas.get(aluno_id, []))


class TestNotasDasDisciplinas(unittest.TestCase):
    def test_junta_as_notas_de_todas_as_disciplinas(self):
        banco = _BancoFalso({
            "joao": [{"nome": "Matemática", "notas": [8, 7.5, 0.0, 0.0]}, {"nome": "Língua Portuguesa", "notas": [6.0]}],
            "bia": [{"nome": "Artes"}],  # disciplina criada, sem o campo de notas
        })
        repo = RepositorioFirestore(banco)
        itens = repo._com_notas([("joao", {"nome": "João"}), ("bia", {}), ("antigo", {"notaMediaGeral": 7.0})])
        docs = dict(itens)
        self.assertEqual(docs["joao"][NOTAS_DAS_DISCIPLINAS], [8, 7.5, 0.0, 0.0, 6.0])
        self.assertEqual(docs["bia"][NOTAS_DAS_DISCIPLINAS], [])
        # Sem disciplinas (cadastro antigo): continua valendo a média gravada
        self.assertNotIn(NOTAS_DAS_DISCIPLINAS, docs["antigo"])
        self.assertEqual([i for i, _ in itens], ["joao", "bia", "antigo"])


if __name__ == "__main__":
    unittest.main()
