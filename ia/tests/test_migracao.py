import unittest

import apoio  # noqa: F401
from migrar_dados_privados import separar_dados_privados


class TestSepararDados(unittest.TestCase):
    def test_dados_pessoais_saem_do_documento_principal(self):
        publicos, privados = separar_dados_privados({
            "nome": "Ana", "turma": "3ª Série A", "notaMediaGeral": 7.0, "cpf": "000", "dataNascimento": "01/01/2009",
            "responsavel": {"nome": "Rui", "telefone": "9"}, "faixaRenda": "baixa", "renda": 1500.0,
            "telefone": "8", "email": "ana@familia.test",
        })
        self.assertEqual(publicos, {"nome": "Ana", "turma": "3ª Série A", "notaMediaGeral": 7.0})
        self.assertEqual(
            set(privados), {"cpf", "dataNascimento", "responsavel", "faixaRenda", "renda", "telefone", "email"}
        )

    def test_aluno_ja_migrado_nao_tem_nada_a_mover(self):
        self.assertEqual(separar_dados_privados({"nome": "Ana"}), ({"nome": "Ana"}, {}))


if __name__ == "__main__":
    unittest.main()
