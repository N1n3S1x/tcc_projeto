import unittest

from fastapi.testclient import TestClient

import apoio
from aplicacao import Configuracao, criar_app
from servico_risco import ServicoRisco

TOKENS = {"t-dir": "u-dir", "t-sec": "u-sec", "t-prof": "u-prof", "t-aluno": "u-aluno"}
# Variantes reais do campo `perfil` (a tela de teste chegou a gravar "Diretor")
PERFIS = {"u-dir": "Diretor", "u-sec": "secretaria", "u-prof": "professor", "u-aluno": "aluno"}


def verificar_token_falso(token):
    if token == "t-claim":  # perfil no custom claim, sem documento em DBSistemaTCC
        return {"uid": "u-claim", "perfil": "professor"}
    if token not in TOKENS:
        raise ValueError("token inválido")
    return {"uid": TOKENS[token]}


def cabecalho(token):
    return {"Authorization": f"Bearer {token}"}


class BaseAPI(unittest.TestCase):
    def setUp(self):
        self.repo = apoio.RepositorioMemoria(
            alunos={
                "a1": {"nome": "Ana", "turma": "3ª Série A", "statusMatricula": "Ativo",
                       "aulasRegistradas": 40, "faltas": 22, "notaMediaGeral": 3.0, "faixaRenda": "baixa"},
                "a2": {"nome": "Bia", "turma": "3ª Série A", "statusMatricula": "Ativo", "faixaRenda": "media"},
                "a3": {"nome": "Caio", "turma": "2ª Série B", "statusMatricula": "Evadido",
                       "frequencia": 45.0, "notaMediaGeral": 3.5, "faixaRenda": "baixa"},
                "a4": {"nome": "Duda", "turma": "2ª Série B", "statusMatricula": "Transferido",
                       "frequencia": 90.0, "notaMediaGeral": 8.0, "faixaRenda": "alta"},
                # Cadastro antigo, de antes do campo statusMatricula existir
                "a5": {"nome": "Edu", "turma": "3ª Série A", "frequencia": 95.0,
                       "notaMediaGeral": 9.0, "faixaRenda": "media"},
            },
            usuarios=PERFIS,
        )
        self.config = Configuracao(exigir_autenticacao=True)
        self.contas = apoio.ContasMemoria({"u-dir": "dir@escola.test", "u-prof": "prof@escola.test"})
        self.app = criar_app(
            servico=ServicoRisco.carregar_arquivo(apoio.ARQUIVO_MODELO),
            repositorio=self.repo,
            config=self.config,
            verificar_token=verificar_token_falso,
            contas=self.contas,
        )
        self.cliente = TestClient(self.app)


class TestAPI(BaseAPI):
    def test_status_publico(self):
        resposta = self.cliente.get("/")
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.json()["status"], "online")

    def test_autenticacao_e_perfis(self):
        corpo = {"frequencia": 85, "nota_media": 7.5, "faixa_renda": "media"}
        self.assertEqual(self.cliente.post("/prever-evasao", json=corpo).status_code, 401)
        self.assertEqual(self.cliente.post("/prever-evasao", json=corpo, headers=cabecalho("x")).status_code, 401)
        self.assertEqual(self.cliente.post("/prever-evasao", json=corpo, headers=cabecalho("t-aluno")).status_code, 403)
        resposta = self.cliente.post("/prever-evasao", json=corpo, headers=cabecalho("t-prof"))
        self.assertEqual(resposta.status_code, 200)
        self.assertIn(resposta.json()["classificacao"], {"Baixo", "Médio", "Alto"})
        self.assertEqual(self.cliente.post("/prever-evasao", json=corpo, headers=cabecalho("t-claim")).status_code, 200)

    def test_validacao_de_entrada(self):
        for corpo in (
            {"frequencia": 150, "nota_media": 7},
            {"frequencia": 85, "nota_media": 75},
            {"frequencia": 85, "nota_media": 7, "faixa_renda": "rica"},
        ):
            resposta = self.cliente.post("/prever-evasao", json=corpo, headers=cabecalho("t-prof"))
            self.assertEqual(resposta.status_code, 422, corpo)

    def test_risco_calculado_e_gravado_pela_api(self):
        resposta = self.cliente.post("/alunos/a1/risco", headers=cabecalho("t-prof"))
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.json()["classificacao"], "Alto")  # 45% de frequência, média 3,0
        self.assertEqual(self.repo.alunos["a1"]["classificacaoRisco"], "Alto")
        self.assertEqual(self.repo.alunos["a1"]["nomeBusca"], "ana")
        self.assertEqual(len(self.repo.historico["a1"]), 1)
        self.assertEqual(self.repo.historico["a1"][0]["solicitadoPor"], "u-prof")
        self.assertEqual(self.repo.historico["a1"][0]["para"], "Alto")
        # Resumo da turma atualizado no servidor (o app não precisa baixar os alunos)
        self.assertEqual(self.repo.resumos["3a-serie-a"]["alunosAtivos"], 2)  # a5 ainda sem situação
        self.assertEqual(self.repo.resumos["3a-serie-a"]["media"], 3.0)

    def test_renda_vem_da_subcolecao_privada(self):
        self.repo.alunos["a6"] = {"nome": "Gil", "statusMatricula": "Ativo", "frequencia": 50.0, "notaMediaGeral": 4.0}
        self.repo.privados["a6"] = {"faixaRenda": "alta"}
        resposta = self.cliente.post("/alunos/a6/risco", headers=cabecalho("t-sec")).json()
        self.assertEqual(resposta["entrada"]["faixaRenda"], "alta")

    def test_resposta_para_professor_nao_traz_a_renda(self):
        resposta = self.cliente.post("/alunos/a1/risco", headers=cabecalho("t-prof")).json()
        self.assertNotIn("entrada", resposta)
        self.assertNotIn("baixa", str(resposta))
        self.assertEqual(resposta["classificacao"], "Alto")

    def test_sem_mudanca_nada_e_regravado(self):
        self.cliente.post("/alunos/a1/risco", headers=cabecalho("t-prof"))
        gravacoes = self.repo.gravacoes
        resposta = self.cliente.post("/alunos/a1/risco", headers=cabecalho("t-prof")).json()
        self.assertFalse(resposta["alterado"])
        self.assertEqual(self.repo.gravacoes, gravacoes)
        self.assertEqual(len(self.repo.historico["a1"]), 1)

    def test_sem_dados_fica_nao_calculado(self):
        resposta = self.cliente.post("/alunos/a2/risco", headers=cabecalho("t-prof")).json()
        self.assertIsNone(resposta["risco"])
        self.assertEqual(self.repo.alunos["a2"]["classificacaoRisco"], "Não calculado")

    def _aluno_editado_no_console(self, notas):
        """Média gravada 9,0, mas as notas foram trocadas direto no console do Firebase."""
        self.repo.alunos["a7"] = {"nome": "João", "turma": "3ª Série A", "statusMatricula": "Ativo",
                                  "frequencia": 40.0, "notaMediaGeral": 9.0, "faixaRenda": "baixa"}
        self.repo.disciplinas["a7"] = notas
        return self.cliente.post("/alunos/a7/risco", headers=cabecalho("t-sec")).json()

    def test_nota_editada_no_console_atualiza_media_e_risco(self):
        resposta = self._aluno_editado_no_console({"Matemática": [3, 2.5, 0.0, 0.0], "Língua Portuguesa": [4, 3.5, 0.0, 0.0]})
        self.assertEqual(resposta["entrada"]["notaMedia"], 3.25)
        self.assertEqual(self.repo.alunos["a7"]["notaMediaGeral"], 3.25)
        esperado = self.app.state.servico.avaliar(40.0, 3.25, "baixa").classificacao
        self.assertEqual(self.repo.alunos["a7"]["classificacaoRisco"], esperado)
        self.assertEqual(self.repo.resumos["3a-serie-a"]["media"], (3.0 + 3.25) / 2)  # a1 e a7
        # Com a média em dia, o próximo recálculo não regrava nada
        gravacoes = self.repo.gravacoes
        self.assertFalse(self.cliente.post("/alunos/a7/risco", headers=cabecalho("t-sec")).json()["alterado"])
        self.assertEqual(self.repo.gravacoes, gravacoes)

    def test_notas_apagadas_no_console_apagam_a_media(self):
        resposta = self._aluno_editado_no_console({"Matemática": [0.0, 0.0, 0.0, 0.0]})
        self.assertIsNone(resposta["risco"])
        self.assertIn("nota média", resposta["motivo"])
        self.assertIsNone(self.repo.alunos["a7"]["notaMediaGeral"])

    def test_nota_invalida_no_console_nao_vira_media(self):
        resposta = self._aluno_editado_no_console({"Matemática": [85, 7.0, 0.0, 0.0]})
        self.assertIsNone(resposta["risco"])
        self.assertIn("fora da escala", resposta["motivo"])
        self.assertEqual(self.repo.alunos["a7"]["notaMediaGeral"], 9.0)

    def test_aluno_inexistente(self):
        self.assertEqual(self.cliente.post("/alunos/zz/risco", headers=cabecalho("t-prof")).status_code, 404)

    def test_recalculo_em_lote(self):
        self.assertEqual(self.cliente.post("/alunos/risco/recalcular", json={}, headers=cabecalho("t-prof")).status_code, 403)
        resposta = self.cliente.post("/alunos/risco/recalcular", json={"turma": "3ª Série A"}, headers=cabecalho("t-prof"))
        self.assertEqual(resposta.json()["processados"], 3)
        resposta = self.cliente.post("/alunos/risco/recalcular", json={}, headers=cabecalho("t-dir"))
        self.assertEqual(resposta.json()["processados"], 5)
        segunda = self.cliente.post("/alunos/risco/recalcular", json={}, headers=cabecalho("t-dir")).json()
        self.assertEqual(segunda["alterados"], 0)

    def test_recalculo_geral_em_segundo_plano(self):
        self.repo.resumos["turma-extinta"] = {"turma": "Turma extinta", "alunosAtivos": 3}
        self.assertEqual(self.cliente.post("/alunos/risco/recalcular-todos", headers=cabecalho("t-prof")).status_code, 403)
        resposta = self.cliente.post("/alunos/risco/recalcular-todos", headers=cabecalho("t-sec"))
        self.assertEqual(resposta.status_code, 202)
        self.app.state.thread_recalculo.join(timeout=60)
        estado = self.cliente.get("/alunos/risco/recalcular-todos", headers=cabecalho("t-sec")).json()
        self.assertEqual(estado["estado"], "concluido", estado)
        self.assertEqual((estado["total"], estado["processados"]), (5, 5))
        self.assertEqual(set(self.repo.resumos), {"3a-serie-a"})  # 2ª Série B não tem ativos; turma extinta some
        # O cadastro antigo ganhou a situação e passou a contar como ativo da turma
        self.assertEqual(self.repo.alunos["a5"]["statusMatricula"], "Ativo")
        self.assertEqual(self.repo.resumos["3a-serie-a"]["alunosAtivos"], 3)

    def test_desfecho_e_aprendido_uma_unica_vez(self):
        self.assertEqual(self.cliente.post("/alunos/a3/desfecho", headers=cabecalho("t-prof")).status_code, 403)
        resposta = self.cliente.post("/alunos/a3/desfecho", headers=cabecalho("t-sec")).json()
        self.assertTrue(resposta["aprendido"])
        self.assertEqual(self.repo.alunos["a3"]["desfechoAprendido"]["rotulo"], 1)
        self.assertIn("atual", self.repo.modelos)  # modelo atualizado vai para o Firestore
        self.assertEqual(resposta["risco"]["classificacao"], "Não calculado")  # evadido sai do painel
        segunda = self.cliente.post("/alunos/a3/desfecho", headers=cabecalho("t-sec")).json()
        self.assertFalse(segunda["aprendido"])

    def test_transferido_nao_e_aprendido_como_evasao(self):
        resposta = self.cliente.post("/alunos/a4/desfecho", headers=cabecalho("t-dir")).json()
        self.assertFalse(resposta["aprendido"])
        self.assertNotIn("atual", self.repo.modelos)

    def test_concluinte_com_intervencao_nao_e_aprendido(self):
        self.repo.alunos["a6"] = {"nome": "Gil", "turma": "2ª Série B", "statusMatricula": "Concluído", "frequencia": 60.0,
                                  "notaMediaGeral": 5.0, "faixaRenda": "baixa", "totalIntervencoes": 1}
        resposta = self.cliente.post("/alunos/a6/desfecho", headers=cabecalho("t-dir")).json()
        self.assertFalse(resposta["aprendido"])
        self.assertIn("intervenção", resposta["mensagem"])
        self.assertNotIn("atual", self.repo.modelos)

    def test_evadido_com_intervencao_nao_e_aprendido(self):
        self.repo.alunos["a7"] = {"nome": "Iara", "turma": "2ª Série B", "statusMatricula": "Evadido", "frequencia": 60.0,
                                  "notaMediaGeral": 5.0, "faixaRenda": "baixa", "totalIntervencoes": 1}
        resposta = self.cliente.post("/alunos/a7/desfecho", headers=cabecalho("t-dir")).json()
        self.assertFalse(resposta["aprendido"])
        self.assertIn("intervenção", resposta["mensagem"])
        self.assertNotIn("atual", self.repo.modelos)

    def test_retreino_ignora_aluno_com_intervencao(self):
        for aluno_id, status in (("a6", "Concluído"), ("a7", "Evadido")):
            self.repo.alunos[aluno_id] = {"nome": "Gil", "turma": "2ª Série B", "statusMatricula": status,
                                          "frequencia": 60.0, "notaMediaGeral": 5.0, "faixaRenda": "baixa",
                                          "totalIntervencoes": 1}
        self.cliente.post("/modelo/retreinar", headers=cabecalho("t-dir"))
        self.app.state.thread_retreino.join(timeout=120)
        origem = self.app.state.retreino["origemDados"]
        # Só o evadido sem intervenção (a3) entra; os dois com intervenção ficam fora
        self.assertEqual((origem["casos_reais"], origem["casos_ignorados"]), (1, 2))

    def test_retreino_publica_modelo_aprovado(self):
        self.assertEqual(self.cliente.post("/modelo/retreinar", headers=cabecalho("t-sec")).status_code, 403)
        self.assertEqual(self.cliente.post("/modelo/retreinar", headers=cabecalho("t-dir")).status_code, 202)
        self.app.state.thread_retreino.join(timeout=120)
        info = self.cliente.get("/modelo", headers=cabecalho("t-dir")).json()
        self.assertEqual(info["retreino"]["estado"], "concluido", info["retreino"])
        self.assertEqual(info["retreino"]["origemDados"]["casos_reais"], 1)  # só o evadido; transferido fica fora
        self.assertIn("atual", self.repo.modelos)

    def test_retreino_reprovado_mantem_o_modelo(self):
        self.config.recall_minimo = 0.999
        versao = self.app.state.servico.versao
        self.cliente.post("/modelo/retreinar", headers=cabecalho("t-dir"))
        self.app.state.thread_retreino.join(timeout=120)
        self.assertEqual(self.app.state.retreino["estado"], "rejeitado")
        self.assertEqual(self.app.state.servico.versao, versao)
        self.assertNotIn("atual", self.repo.modelos)

    def test_cors_so_para_origens_do_sistema(self):
        preflight = {"Access-Control-Request-Method": "POST", "Access-Control-Request-Headers": "authorization"}
        for origem, permitido in (
            ("https://sistematcc-4a365.web.app", True),
            ("http://localhost:53211", True),
            ("https://site-qualquer.com", False),
        ):
            resposta = self.cliente.options("/prever-evasao", headers={"Origin": origem, **preflight})
            self.assertEqual(resposta.headers.get("access-control-allow-origin") == origem, permitido, origem)


class TestContas(BaseAPI):
    PROFESSOR = {"nome": "Rita Lima", "email": "Rita@Escola.test", "turmas": ["3ª Série A"], "disciplinas": ["Matemática"]}

    def _acesso(self, aluno="a1", email="ana@familia.test", token="t-sec"):
        return self.cliente.post(f"/contas/aluno/{aluno}", json={"email": email}, headers=cabecalho(token))

    def test_so_direcao_e_secretaria_criam_contas(self):
        self.assertEqual(self.cliente.post("/contas/aluno/a1", json={"email": "a@b.co"}).status_code, 401)
        for token in ("t-prof", "t-aluno"):
            self.assertEqual(self._acesso(token=token).status_code, 403)
            resposta = self.cliente.post("/contas/professor", json=self.PROFESSOR, headers=cabecalho(token))
            self.assertEqual(resposta.status_code, 403)
            self.assertEqual(self.cliente.post("/contas/a1/link-senha", headers=cabecalho(token)).status_code, 403)
        self.assertEqual(self.contas.perfis, {})

    def test_conta_do_aluno_usa_o_id_da_matricula(self):
        resposta = self._acesso(email="Ana@Familia.test")
        self.assertEqual(resposta.status_code, 200)
        dados = resposta.json()
        self.assertEqual((dados["uid"], dados["email"], dados["novaConta"]), ("a1", "ana@familia.test", True))
        self.assertIn("redefinir", dados["link"])
        self.assertEqual(self.contas.contas["a1"], "ana@familia.test")
        self.assertEqual(self.contas.perfis["a1"], "aluno")
        self.assertEqual(self.repo.usuarios["a1"], "aluno")
        self.assertTrue(self.repo.alunos["a1"]["temAcesso"])
        self.assertNotIn("email", self.repo.alunos["a1"])  # e-mail só em privado/dados
        self.assertEqual(self.repo.privados["a1"]["email"], "ana@familia.test")

    def test_repetir_o_pedido_so_gera_novo_link(self):
        self._acesso()
        segunda = self._acesso()
        self.assertEqual(segunda.status_code, 200)
        self.assertFalse(segunda.json()["novaConta"])
        self.assertEqual(len([e for e in self.contas.contas.values() if e == "ana@familia.test"]), 1)

    def test_outro_email_nao_troca_a_conta_do_aluno(self):
        self._acesso()
        resposta = self._acesso(email="outra@familia.test")
        self.assertEqual(resposta.status_code, 409)
        self.assertEqual(self.contas.contas["a1"], "ana@familia.test")

    def test_email_de_outra_conta_e_recusado(self):
        resposta = self._acesso(email="dir@escola.test")
        self.assertEqual(resposta.status_code, 409)
        self.assertNotIn("a1", self.contas.contas)

    def test_aluno_inexistente_e_email_invalido(self):
        self.assertEqual(self._acesso(aluno="zz").status_code, 404)
        self.assertEqual(self._acesso(email="sem-arroba").status_code, 422)

    def test_aluno_criado_com_uid_da_direcao_nao_toma_a_conta(self):
        # Secretaria poderia gravar alunos/u-dir: o pedido não pode virar acesso à conta da direção
        self.repo.alunos["u-dir"] = {"nome": "Falso", "statusMatricula": "Ativo"}
        resposta = self._acesso(aluno="u-dir", email="dir@escola.test")
        self.assertEqual(resposta.status_code, 409)
        self.assertNotIn("u-dir", self.contas.perfis)
        self.assertEqual(self.repo.usuarios["u-dir"], "Diretor")

    def test_falha_ao_gravar_nao_deixa_conta_orfa(self):
        self.repo.falhar_registro = True
        cliente = TestClient(self.app, raise_server_exceptions=False)
        resposta = cliente.post("/contas/aluno/a1", json={"email": "ana@familia.test"}, headers=cabecalho("t-sec"))
        self.assertEqual(resposta.status_code, 500)
        self.assertNotIn("a1", self.contas.contas)
        resposta = cliente.post("/contas/professor", json=self.PROFESSOR, headers=cabecalho("t-sec"))
        self.assertEqual(resposta.status_code, 500)
        self.assertNotIn("rita@escola.test", self.contas.contas.values())

    def test_conta_do_professor(self):
        resposta = self.cliente.post("/contas/professor", json=self.PROFESSOR, headers=cabecalho("t-dir"))
        self.assertEqual(resposta.status_code, 201)
        uid = resposta.json()["uid"]
        self.assertEqual(self.contas.perfis[uid], "professor")
        self.assertEqual(self.repo.usuarios[uid], "professor")
        self.assertEqual(self.repo.professores[uid]["email"], "rita@escola.test")
        self.assertEqual(self.repo.professores[uid]["turmas"], ["3ª Série A"])
        self.assertIn("redefinir", resposta.json()["link"])

    def test_conta_existente_nao_vira_professor(self):
        # Alguém se cadastrou com o e-mail do professor antes da secretaria e sabe a senha
        self.contas.contas["invasor"] = "rita@escola.test"
        resposta = self.cliente.post("/contas/professor", json=self.PROFESSOR, headers=cabecalho("t-sec"))
        self.assertEqual(resposta.status_code, 409)
        self.assertNotIn("invasor", self.contas.perfis)

    def _professor_na_lista(self):
        self.repo.professores["p9"] = {"nome": "Rui Prado", "email": "rui@escola.test",
                                       "turmas": ["3ª Série A"], "disciplinas": ["Artes"]}

    def _acesso_professor(self, uid="p9", email="rui@escola.test", token="t-sec"):
        return self.cliente.post(f"/contas/professor/{uid}", json={"email": email}, headers=cabecalho(token))

    def test_professor_ja_cadastrado_recebe_acesso(self):
        self._professor_na_lista()
        resposta = self._acesso_professor(email="Rui@Escola.test")
        self.assertEqual(resposta.status_code, 200)
        dados = resposta.json()
        self.assertEqual((dados["uid"], dados["email"], dados["novaConta"]), ("p9", "rui@escola.test", True))
        self.assertIn("redefinir", dados["link"])
        self.assertEqual(self.contas.contas["p9"], "rui@escola.test")
        self.assertEqual(self.contas.perfis["p9"], "professor")
        self.assertEqual(self.repo.usuarios["p9"], "professor")
        self.assertEqual(self.repo.professores["p9"]["turmas"], ["3ª Série A"])  # não perde o que já tinha

    def test_acesso_de_professor_so_para_quem_cadastra(self):
        self._professor_na_lista()
        self.assertEqual(self.cliente.post("/contas/professor/p9", json={"email": "a@b.co"}).status_code, 401)
        for token in ("t-prof", "t-aluno"):
            self.assertEqual(self._acesso_professor(token=token).status_code, 403)
        self.assertNotIn("p9", self.contas.contas)

    def test_acesso_de_professor_repetido_so_gera_novo_link(self):
        self._professor_na_lista()
        self._acesso_professor()
        segunda = self._acesso_professor()
        self.assertEqual(segunda.status_code, 200)
        self.assertFalse(segunda.json()["novaConta"])

    def test_acesso_de_professor_recusa_outro_email_e_quem_nao_existe(self):
        self._professor_na_lista()
        self.assertEqual(self._acesso_professor(uid="zz").status_code, 404)
        self.assertEqual(self._acesso_professor(email="sem-arroba").status_code, 422)
        self._acesso_professor()
        self.assertEqual(self._acesso_professor(email="outro@escola.test").status_code, 409)
        self.assertEqual(self.contas.contas["p9"], "rui@escola.test")

    def test_email_cadastrado_por_fora_nao_vira_acesso_de_professor(self):
        # Alguém criou uma conta com o e-mail do professor e sabe a senha dela
        self._professor_na_lista()
        self.contas.contas["invasor"] = "rui@escola.test"
        self.assertEqual(self._acesso_professor().status_code, 409)
        self.assertNotIn("invasor", self.contas.perfis)
        self.assertNotIn("p9", self.contas.contas)

    def test_professor_criado_com_uid_da_direcao_nao_toma_a_conta(self):
        self.repo.professores["u-dir"] = {"nome": "Falso"}
        resposta = self._acesso_professor(uid="u-dir", email="dir@escola.test")
        self.assertEqual(resposta.status_code, 409)
        self.assertNotIn("u-dir", self.contas.perfis)
        self.assertEqual(self.repo.usuarios["u-dir"], "Diretor")

    def test_falha_ao_gravar_acesso_de_professor_nao_deixa_conta_orfa(self):
        self._professor_na_lista()
        self.repo.falhar_registro = True
        cliente = TestClient(self.app, raise_server_exceptions=False)
        resposta = cliente.post("/contas/professor/p9", json={"email": "rui@escola.test"}, headers=cabecalho("t-sec"))
        self.assertEqual(resposta.status_code, 500)
        self.assertNotIn("p9", self.contas.contas)

    SENHA = "provisoria1"

    def test_aluno_com_senha_inicial_entra_sem_link(self):
        resposta = self.cliente.post(
            "/contas/aluno/a1", json={"email": "ana@familia.test", "senha_inicial": self.SENHA}, headers=cabecalho("t-sec")
        )
        self.assertEqual(resposta.status_code, 200)
        dados = resposta.json()
        self.assertIsNone(dados["link"])
        self.assertTrue(dados["senhaProvisoria"])
        self.assertNotIn(self.SENHA, resposta.text)  # a senha não volta na resposta
        self.assertEqual(self.contas.senhas["a1"], self.SENHA)
        self.assertIn("a1", self.repo.trocar_senha)

    def test_sem_senha_inicial_continua_com_link(self):
        dados = self._acesso().json()
        self.assertIn("redefinir", dados["link"])
        self.assertFalse(dados["senhaProvisoria"])
        self.assertIsNone(self.contas.senhas["a1"])
        self.assertNotIn("a1", self.repo.trocar_senha)

    def test_professor_ja_cadastrado_com_senha_inicial(self):
        self._professor_na_lista()
        resposta = self.cliente.post(
            "/contas/professor/p9", json={"email": "rui@escola.test", "senha_inicial": self.SENHA}, headers=cabecalho("t-sec")
        )
        self.assertEqual(resposta.status_code, 200)
        self.assertIsNone(resposta.json()["link"])
        self.assertEqual(self.contas.senhas["p9"], self.SENHA)
        self.assertIn("p9", self.repo.trocar_senha)
        self.assertEqual(self.repo.professores["p9"]["turmas"], ["3ª Série A"])

    def test_professor_novo_com_senha_inicial(self):
        corpo = {**self.PROFESSOR, "senha_inicial": self.SENHA}
        resposta = self.cliente.post("/contas/professor", json=corpo, headers=cabecalho("t-sec"))
        self.assertEqual(resposta.status_code, 201)
        uid = resposta.json()["uid"]
        self.assertIsNone(resposta.json()["link"])
        self.assertEqual(self.contas.senhas[uid], self.SENHA)
        self.assertIn(uid, self.repo.trocar_senha)

    def test_senha_curta_e_recusada(self):
        resposta = self.cliente.post(
            "/contas/aluno/a1", json={"email": "ana@familia.test", "senha_inicial": "12345"}, headers=cabecalho("t-sec")
        )
        self.assertEqual(resposta.status_code, 422)
        self.assertNotIn("a1", self.contas.contas)

    def test_senha_inicial_nao_troca_a_de_conta_existente(self):
        self._acesso()
        resposta = self.cliente.post(
            "/contas/aluno/a1", json={"email": "ana@familia.test", "senha_inicial": self.SENHA}, headers=cabecalho("t-sec")
        )
        self.assertEqual(resposta.status_code, 409)
        self.assertIn("em branco", resposta.json()["detail"])
        self.assertIsNone(self.contas.senhas["a1"])
        self.assertNotIn("a1", self.repo.trocar_senha)

    def test_falha_ao_gravar_com_senha_nao_deixa_conta_orfa(self):
        self.repo.falhar_registro = True
        cliente = TestClient(self.app, raise_server_exceptions=False)
        resposta = cliente.post(
            "/contas/aluno/a1", json={"email": "ana@familia.test", "senha_inicial": self.SENHA}, headers=cabecalho("t-sec")
        )
        self.assertEqual(resposta.status_code, 500)
        self.assertNotIn("a1", self.contas.contas)

    def test_link_de_senha_so_para_aluno_e_professor(self):
        self.assertEqual(self.cliente.post("/contas/u-prof/link-senha", headers=cabecalho("t-sec")).status_code, 200)
        self.assertEqual(self.cliente.post("/contas/u-dir/link-senha", headers=cabecalho("t-sec")).status_code, 403)
        self.assertEqual(self.cliente.post("/contas/u-sec/link-senha", headers=cabecalho("t-dir")).status_code, 403)
        self.assertEqual(self.cliente.post("/contas/zz/link-senha", headers=cabecalho("t-dir")).status_code, 403)
        self.assertEqual(self.cliente.post("/contas/u-aluno/link-senha", headers=cabecalho("t-sec")).status_code, 404)


class TestModoDesenvolvimento(unittest.TestCase):
    def test_sem_autenticacao_e_sem_banco(self):
        app = criar_app(
            servico=ServicoRisco.carregar_arquivo(apoio.ARQUIVO_MODELO),
            config=Configuracao(exigir_autenticacao=False),
            conectar_banco=False,
        )
        cliente = TestClient(app)
        self.assertEqual(cliente.post("/prever-evasao", json={"frequencia": 50, "nota_media": 4}).status_code, 200)
        self.assertEqual(cliente.post("/alunos/a1/risco").status_code, 503)
        self.assertEqual(cliente.post("/contas/aluno/a1", json={"email": "a@b.co"}).status_code, 503)


if __name__ == "__main__":
    unittest.main()
