"""O que o repositório grava no Firestore ao dar acesso (banco falso, sem rede).
O campo `trocarSenha` é lido pela tela de login do app."""

import unittest

import apoio  # noqa: F401
from repositorio import RepositorioFirestore


class _Referencia:
    def __init__(self, caminho):
        self.caminho = caminho

    def collection(self, nome):
        return _Colecao(f"{self.caminho}/{nome}")


class _Colecao:
    def __init__(self, caminho):
        self.caminho = caminho

    def document(self, nome):
        return _Referencia(f"{self.caminho}/{nome}")


class _Lote:
    def __init__(self):
        self.gravado = {}
        self.confirmado = False

    def set(self, referencia, dados, merge=False):
        self.gravado[referencia.caminho] = dados

    def update(self, referencia, dados):
        self.gravado[referencia.caminho] = dados

    def commit(self):
        self.confirmado = True


class _Banco:
    def __init__(self):
        self.lote = _Lote()

    def collection(self, nome):
        return _Colecao(nome)

    def batch(self):
        return self.lote


class TestContasNoRepositorio(unittest.TestCase):
    def setUp(self):
        self.banco = _Banco()
        self.repo = RepositorioFirestore(self.banco)

    def test_senha_provisoria_marca_a_troca_obrigatoria(self):
        self.repo.registrar_acesso_professor("p1", "Rui", "rui@escola.test", trocar_senha=True)
        self.assertTrue(self.banco.lote.confirmado)
        self.assertIs(self.banco.lote.gravado["DBSistemaTCC/p1"]["trocarSenha"], True)
        self.assertEqual(self.banco.lote.gravado["professores/p1"], {"email": "rui@escola.test"})

    def test_acesso_por_link_nao_mexe_na_marca(self):
        # Gravação com merge: um novo link não pode apagar a obrigação de trocar a senha
        self.repo.registrar_acesso_professor("p1", "Rui", "rui@escola.test")
        self.assertNotIn("trocarSenha", self.banco.lote.gravado["DBSistemaTCC/p1"])

    def test_aluno_e_professor_novo_tambem_marcam(self):
        self.repo.registrar_conta_aluno("a1", "Ana", "ana@familia.test", trocar_senha=True)
        self.assertIs(self.banco.lote.gravado["DBSistemaTCC/a1"]["trocarSenha"], True)
        self.assertEqual(self.banco.lote.gravado["alunos/a1"], {"temAcesso": True})
        self.assertEqual(self.banco.lote.gravado["alunos/a1/privado/dados"], {"email": "ana@familia.test"})
        self.repo.registrar_conta_professor("p2", "Rita", "rita@escola.test", "", [], [], trocar_senha=True)
        self.assertIs(self.banco.lote.gravado["DBSistemaTCC/p2"]["trocarSenha"], True)


if __name__ == "__main__":
    unittest.main()
