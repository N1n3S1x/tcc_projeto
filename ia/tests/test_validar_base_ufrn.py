import unittest

import numpy as np
import pandas as pd

import apoio  # noqa: F401
import validar_base_ufrn as ufrn


class TestRotulo(unittest.TestCase):
    def test_situacao_final_e_a_mais_recente(self):
        situacoes = pd.DataFrame({
            "id_discente": ["a", "a", "b"],
            "situacao": ["FORMADO", "ATIVO", "CANCELADO"],
            "data_alteracao_situacao": ["2020/01/02 10:00:00.1", "2019/01/02 10:00:00.1", "2018/05/01 08:00:00.0"],
        })
        finais = ufrn.situacao_final(situacoes).set_index("id_discente")["situacao"]
        self.assertEqual(finais.to_dict(), {"a": "FORMADO", "b": "CANCELADO"})

    def test_regra_do_desfecho(self):
        casos = {  # situação, tem matrícula recente, rótulo esperado
            "formado": ("FORMADO", False, 0.0),
            "concluido": ("CONCLUÍDO", False, 0.0),
            "formado_recente": ("FORMADO", True, 0.0),
            "cancelado": ("CANCELADO", False, 1.0),
            "parou_de_se_matricular": ("ATIVO", False, 1.0),
            "trancou_e_sumiu": ("TRANCADO", False, 1.0),
            "ainda_no_curso": ("ATIVO", True, None),
            "formando": ("ATIVO - FORMANDO", False, None),
        }
        finais = pd.DataFrame({"id_discente": list(casos), "situacao": [c[0] for c in casos.values()]})
        recentes = {nome for nome, c in casos.items() if c[1]}
        rotulos = ufrn.rotular(finais, recentes)
        for i, (nome, caso) in enumerate(casos.items()):
            with self.subTest(nome):
                if caso[2] is None:
                    self.assertTrue(np.isnan(rotulos[i]))
                else:
                    self.assertEqual(rotulos[i], caso[2])


class TestIndicadores(unittest.TestCase):
    def setUp(self):
        self.turmas = pd.DataFrame({
            "id_turma": ["t1", "t2", "t3", "t4"],
            "id_componente_curricular": ["c60", "c40", "c60", "estagio"],
            "distancia": ["false", "false", "true", "false"],
        })
        self.componentes = pd.DataFrame({
            "id_componente": ["c60", "c40", "estagio"],
            "tipo_componente": ["DISCIPLINA", "MÓDULO", "ATIVIDADE"],
            "ch_total": ["60", "40", "100"],
        })

    def _indicadores(self, linhas):
        colunas = ["id_turma", "discente", "media_final", "numero_total_faltas", "descricao"]
        matriculas = pd.DataFrame(linhas, columns=colunas)
        return ufrn.indicadores_do_periodo(ufrn.componentes_validos(matriculas, self.turmas, self.componentes))

    def test_frequencia_ponderada_pela_carga_horaria_e_nota_com_virgula(self):
        saida = self._indicadores([
            ["t1", "a", "6,0", "15", "APROVADO"],
            ["t2", "a", "8,0", "5", "APROVADO POR NOTA"],
        ])
        self.assertAlmostEqual(saida.loc["a", "nota"], 7.0)
        self.assertAlmostEqual(saida.loc["a", "frequencia"], 1 - 20 / 100)

    def test_ignora_ead_atividade_e_matricula_sem_resultado(self):
        saida = self._indicadores([
            ["t1", "a", "6,0", "6", "APROVADO"],
            ["t3", "a", "0,0", "60", "REPROVADO"],  # a distância
            ["t4", "a", "0,0", "100", "REPROVADO"],  # atividade
            ["t2", "a", None, None, "TRANCADO"],
            ["t2", "b", None, None, "CANCELADO"],
        ])
        self.assertEqual(list(saida.index), ["a"])
        self.assertAlmostEqual(saida.loc["a", "nota"], 6.0)
        self.assertAlmostEqual(saida.loc["a", "frequencia"], 0.9)

    def test_faltas_acima_da_carga_horaria_nao_deixam_frequencia_negativa(self):
        saida = self._indicadores([["t1", "a", "0,0", "90", "REPROVADO POR FALTAS"]])
        self.assertEqual(saida.loc["a", "frequencia"], 0.0)

    def test_aluno_sem_nenhuma_chamada_fica_de_fora(self):
        saida = self._indicadores([["t1", "a", "7,0", None, "APROVADO"]])
        self.assertTrue(saida.empty)


class TestFaixaDeRenda(unittest.TestCase):
    def test_limites_com_o_salario_do_ano(self):
        sm = ufrn.SALARIO_MINIMO_ANO[2017]
        valores = [f"{2 * sm}", f"{2 * sm + 1}", f"{5 * sm}", f"{5 * sm + 1}", "0", None]
        faixa = ufrn.faixa_de_renda(pd.Series(valores, dtype=object), 2017)
        self.assertEqual(faixa[:5].tolist(), [0.0, 0.5, 0.5, 1.0, 0.0])
        self.assertTrue(np.isnan(faixa[5]))

    def test_mesmo_valor_muda_de_faixa_conforme_o_ano(self):
        valor = pd.Series(["1700"], dtype=object)
        self.assertEqual(ufrn.faixa_de_renda(valor, 2015)[0], 0.5)  # 2,2 SM em 2015
        self.assertEqual(ufrn.faixa_de_renda(valor, 2017)[0], 0.0)  # 1,8 SM em 2017


if __name__ == "__main__":
    unittest.main()
