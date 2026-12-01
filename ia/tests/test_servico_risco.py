import json
import unittest

import apoio
from servico_risco import (
    NAO_CALCULADO,
    ServicoRisco,
    carregar_base_csv,
    classificar,
    preparar_gravacao,
    treinar_servico,
    validacao_cruzada,
)

ATIVO = {"statusMatricula": "Ativo"}


class TestServicoComModeloPublicado(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.servico = ServicoRisco.carregar_arquivo(apoio.ARQUIVO_MODELO)

    def test_perfis_extremos(self):
        self.assertEqual(self.servico.avaliar(30, 2.0, "baixa").classificacao, "Alto")
        self.assertEqual(self.servico.avaliar(98, 9.5, "alta").classificacao, "Baixo")

    def test_regressao_do_bug_da_renda(self):
        """Na versão anterior este aluno (40%, nota 2,0, R$ 1.200) saía "Baixo"
        porque o app enviava a renda dividida por 5000 e o modelo foi treinado
        com faixas 0 / 0,5 / 1."""
        doc = {**ATIVO, "frequencia": 40, "notaMediaGeral": 2.0, "renda": 1200.0}
        resultado = self.servico.avaliar_documento(doc)
        self.assertEqual(resultado.classificacao, "Alto")
        self.assertEqual(resultado.entrada["faixaRenda"], "baixa")

    def test_resultado_tem_score_explicacao_e_versao(self):
        resultado = self.servico.avaliar(70, 5.5, "media")
        self.assertTrue(0.0 <= resultado.risco <= 1.0)
        self.assertEqual(resultado.classificacao, classificar(resultado.risco))
        self.assertIn("perfil aprendido", resultado.perfil)
        self.assertEqual(resultado.versao_modelo, self.servico.versao)

    def test_falta_de_dados_nunca_vira_baixo_risco(self):
        resultado = self.servico.avaliar_documento({**ATIVO, "faixaRenda": "baixa"})
        self.assertIsNone(resultado.risco)
        self.assertEqual(resultado.classificacao, NAO_CALCULADO)
        self.assertIn("frequência", resultado.motivo)

    def test_aluno_inativo_nao_recebe_risco(self):
        doc = {"statusMatricula": "Evadido", "frequencia": 40, "notaMediaGeral": 2.0, "faixaRenda": "baixa"}
        self.assertEqual(self.servico.avaliar_documento(doc).classificacao, NAO_CALCULADO)

    def test_renda_nao_informada_ainda_permite_o_calculo(self):
        resultado = self.servico.avaliar_documento({**ATIVO, "frequencia": 50, "notaMediaGeral": 3.0})
        self.assertIsNotNone(resultado.risco)
        self.assertIsNone(resultado.entrada["faixaRenda"])

    def test_renda_nao_aparece_nos_textos_lidos_por_professores(self):
        for faixa in ("baixa", "media", "alta", None):
            resultado = self.servico.avaliar(40, 3.0, faixa)
            textos = " ".join([*resultado.fatores, resultado.perfil or ""]).lower()
            self.assertNotIn("renda", textos, faixa)
            self.assertNotIn("salário", textos, faixa)

    def test_aluno_com_intervencao_nao_ensina_o_modelo(self):
        concluiu = {"statusMatricula": "Concluído", "frequencia": 60.0, "notaMediaGeral": 5.0, "faixaRenda": "baixa"}
        evadiu = {**concluiu, "statusMatricula": "Evadido"}
        self.assertEqual(ServicoRisco.caso_de_treino(concluiu)[0][1], 0)
        self.assertEqual(ServicoRisco.caso_de_treino(evadiu)[0][1], 1)
        # Com intervenção, os DOIS desfechos ficam fora: excluir só quem concluiu
        # deixaria no treino apenas os casos em que a intervenção não funcionou
        for doc in (concluiu, evadiu):
            caso, motivo = ServicoRisco.caso_de_treino({**doc, "totalIntervencoes": 2})
            self.assertIsNone(caso, doc["statusMatricula"])
            self.assertIn("intervenção", motivo)
        # Zero intervenções não exclui ninguém
        self.assertEqual(ServicoRisco.caso_de_treino({**evadiu, "totalIntervencoes": 0})[0][1], 1)

    def test_campos_gravados_no_firestore(self):
        campos = self.servico.avaliar(80, 6.0, "media").campos_aluno()
        self.assertEqual(
            set(campos),
            {"riscoEvasao", "classificacaoRisco", "fatoresRisco", "perfilRisco", "motivoRisco", "versaoModelo"},
        )

    def test_modelo_salvo_e_aceito_pelo_firestore(self):
        dados = self.servico.para_dict()
        self.assertFalse(apoio.tem_lista_aninhada(dados))
        json.dumps(dados)


class TestGravacaoSoDoQueMudou(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.servico = ServicoRisco.carregar_arquivo(apoio.ARQUIVO_MODELO)

    def setUp(self):
        self.doc = {**ATIVO, "nome": "Ana  Júlia", "frequencia": 45, "notaMediaGeral": 3.0, "faixaRenda": "baixa"}
        self.resultado = self.servico.avaliar_documento(self.doc)

    def test_primeiro_calculo_grava_tudo_e_registra_o_nivel(self):
        campos, historico = preparar_gravacao(self.doc, self.resultado, "u1")
        self.assertEqual(campos["classificacaoRisco"], "Alto")
        self.assertEqual(campos["nomeBusca"], "ana julia")
        self.assertEqual((historico["de"], historico["para"]), (None, "Alto"))

    def test_resultado_igual_nao_grava_nada(self):
        gravado = {**self.doc, **self.resultado.campos_aluno(), "nomeBusca": "ana julia"}
        self.assertEqual(preparar_gravacao(gravado, self.resultado, "u1"), (None, None))

    def test_cadastro_antigo_sem_situacao_vira_ativo(self):
        antigo = {k: v for k, v in self.doc.items() if k != "statusMatricula"}
        gravado = {**antigo, **self.resultado.campos_aluno(), "nomeBusca": "ana julia"}
        campos, historico = preparar_gravacao(gravado, self.resultado, "u1")
        self.assertEqual(campos, {"statusMatricula": "Ativo"})
        self.assertIsNone(historico)
        transferido = {**gravado, "statusMatricula": "Transferido"}
        self.assertNotIn("statusMatricula", preparar_gravacao(transferido, self.resultado, "u1")[0] or {})

    def test_score_muda_no_mesmo_nivel_sem_historico(self):
        gravado = {**self.doc, **self.resultado.campos_aluno(), "nomeBusca": "ana julia", "riscoEvasao": 0.99}
        campos, historico = preparar_gravacao(gravado, self.resultado, "u1")
        self.assertEqual(campos["riscoEvasao"], self.resultado.risco)
        self.assertIsNone(historico)


class TestCasosDeTreino(unittest.TestCase):
    def test_conversao_de_desfechos(self):
        base = {"frequencia": 50, "notaMediaGeral": 4.0, "faixaRenda": "baixa"}
        (x, rotulo), _ = ServicoRisco.caso_de_treino({**base, "statusMatricula": "Evadido"})
        self.assertEqual(rotulo, 1)
        self.assertEqual(x.tolist(), [0.5, 0.4, 0.0])
        (_, rotulo), _ = ServicoRisco.caso_de_treino({**base, "statusMatricula": "Concluído"})
        self.assertEqual(rotulo, 0)
        for status in ("Transferido", "Ativo"):
            caso, motivo = ServicoRisco.caso_de_treino({**base, "statusMatricula": status})
            self.assertIsNone(caso)
            self.assertIn("Desfecho desconhecido", motivo)

    def test_caso_sem_renda_nao_entra_no_treino(self):
        caso, motivo = ServicoRisco.caso_de_treino({"statusMatricula": "Evadido", "frequencia": 50, "notaMediaGeral": 4})
        self.assertIsNone(caso)
        self.assertIn("renda", motivo)

    def test_aprendizado_incremental_atualiza_metadados(self):
        servico = ServicoRisco.carregar_arquivo(apoio.ARQUIVO_MODELO)
        versao = servico.versao
        caso, _ = ServicoRisco.caso_de_treino(
            {"statusMatricula": "Evadido", "frequencia": 99, "notaMediaGeral": 9.9, "faixaRenda": "alta"}
        )
        servico.aprender_caso(*caso)
        self.assertEqual(servico.metadados["casos_incrementais"], 1)
        self.assertNotEqual(servico.versao, versao)
        self.assertEqual(servico.avaliar(99, 9.9, "alta").classificacao, "Alto")


class TestTreino(unittest.TestCase):
    def test_validacao_cruzada_e_treino_na_base(self):
        X, y = carregar_base_csv(apoio.PASTA_IA / "dados" / "dados_alunos_tcc.csv")
        metricas = validacao_cruzada(X, y)
        self.assertGreater(metricas["recall"], 0.75)
        self.assertGreater(metricas["f1"], 0.75)
        servico = treinar_servico(X[:300], y[:300], {"base_sintetica": 300}, metricas, n_redes=3)
        copia = ServicoRisco.de_dict(json.loads(json.dumps(servico.para_dict())))
        self.assertEqual(copia.avaliar(60, 5, "media").risco, servico.avaliar(60, 5, "media").risco)


if __name__ == "__main__":
    unittest.main()
