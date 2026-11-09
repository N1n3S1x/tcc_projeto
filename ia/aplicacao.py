"""API do Sistema de Apoio à Decisão: risco de evasão com Fuzzy ARTMAP.

A API é a única responsável por calcular e gravar o risco dos alunos: o app só
pede o cálculo. Assim a normalização fica num lugar só e o cliente não consegue
forjar o risco de ninguém.
"""

from __future__ import annotations

import logging
import os
import threading
from dataclasses import dataclass, field
from pathlib import Path
from typing import Literal

import numpy as np
from fastapi import Depends, FastAPI, Header, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

import preprocessamento as pp
from contas import ContasFirebase, EmailEmUso
from servico_risco import (
    ServicoRisco,
    agora_iso,
    carregar_base_csv,
    preparar_gravacao,
    treinar_servico,
    validacao_cruzada,
)

log = logging.getLogger("api_ia")
PASTA = Path(__file__).resolve().parent

PERFIS_GESTAO = frozenset({"direcao", "coordenacao", "secretaria"})
PERFIS_EQUIPE = PERFIS_GESTAO | {"professor"}
PERFIS_CADASTRO = frozenset({"direcao", "secretaria"})  # criam contas e geram links de senha
# Só para estas contas: a secretaria não pode gerar um link e entrar como direção
PERFIS_COM_LINK_DE_SENHA = frozenset({"aluno", "professor"})
PADRAO_EMAIL = r"^[^@\s]+@[^@\s]+\.[^@\s]+$"
ORIGENS_PADRAO = "https://sistematcc-4a365.web.app,https://sistematcc-4a365.firebaseapp.com"


def _ligado(valor: str | None, padrao: bool) -> bool:
    if valor is None:
        return padrao
    return valor.strip().lower() not in {"0", "false", "nao", "não", "no", "off"}


@dataclass
class Configuracao:
    exigir_autenticacao: bool = True
    origens_permitidas: list[str] = field(default_factory=lambda: ORIGENS_PADRAO.split(","))
    arquivo_modelo: Path = PASTA / "modelo" / "modelo_fuzzy_artmap.json"
    arquivo_base: Path = PASTA / "dados" / "dados_alunos_tcc.csv"
    # Critério mínimo para publicar um modelo re-treinado (senão mantém o atual)
    recall_minimo: float = 0.70
    f1_minimo: float = 0.70

    @classmethod
    def do_ambiente(cls) -> "Configuracao":
        origens = os.environ.get("ORIGENS_PERMITIDAS", ORIGENS_PADRAO)
        return cls(
            exigir_autenticacao=_ligado(os.environ.get("EXIGIR_AUTENTICACAO"), True),
            origens_permitidas=[o.strip() for o in origens.split(",") if o.strip()],
            recall_minimo=float(os.environ.get("RECALL_MINIMO", 0.70)),
            f1_minimo=float(os.environ.get("F1_MINIMO", 0.70)),
        )


@dataclass
class Usuario:
    uid: str
    perfil: str | None


class EntradaRisco(BaseModel):
    frequencia: float = Field(ge=0, le=100, description="Frequência do aluno em % (0 a 100).")
    nota_media: float = Field(ge=0, le=10, description="Média geral, de 0 a 10.")
    faixa_renda: Literal["baixa", "media", "alta"] | None = Field(
        default=None, description="Faixa de renda familiar (opcional)."
    )


class PedidoRecalculo(BaseModel):
    aluno_ids: list[str] | None = Field(default=None, max_length=500)
    turma: str | None = None


class PedidoAcesso(BaseModel):
    email: str = Field(pattern=PADRAO_EMAIL, max_length=254)
    senha_inicial: str | None = Field(default=None, min_length=6, max_length=128)


class PedidoProfessor(BaseModel):
    nome: str = Field(min_length=3, max_length=120)
    email: str = Field(pattern=PADRAO_EMAIL, max_length=254)
    telefone: str = Field(default="", max_length=30)
    turmas: list[str] = Field(default_factory=list, max_length=50)
    disciplinas: list[str] = Field(default_factory=list, max_length=30)
    senha_inicial: str | None = Field(default=None, min_length=6, max_length=128)


def carregar_servico(repositorio, config: Configuracao) -> ServicoRisco:
    """Modelo publicado no Firestore; se não houver, o arquivo do repositório."""
    if repositorio is not None:
        try:
            dados = repositorio.carregar_modelo()
            if dados:
                servico = ServicoRisco.de_dict(dados)
                log.info("Modelo carregado do Firestore (versão %s).", servico.versao)
                return servico
        except Exception as erro:
            log.error("Modelo do Firestore inválido; usando o arquivo local: %s", erro)
    servico = ServicoRisco.carregar_arquivo(config.arquivo_modelo)
    log.info("Modelo carregado de %s (versão %s).", config.arquivo_modelo.name, servico.versao)
    return servico


def _verificar_token_firebase(token: str) -> dict:
    from firebase_admin import auth

    return auth.verify_id_token(token)


def criar_app(
    servico: ServicoRisco | None = None,
    repositorio=None,
    config: Configuracao | None = None,
    verificar_token=_verificar_token_firebase,
    conectar_banco: bool = True,
    contas=None,
) -> FastAPI:
    config = config or Configuracao.do_ambiente()
    if repositorio is None and conectar_banco:
        from repositorio import conectar_firestore

        repositorio = conectar_firestore()

    app = FastAPI(
        title="API Fuzzy ARTMAP - Predição de Evasão",
        description="API do TCC: calcula o risco de evasão escolar e explica o resultado.",
        version="2.1.0",
    )
    app.state.servico = servico or carregar_servico(repositorio, config)
    app.state.retreino = {"estado": "nunca executado"}
    app.state.thread_retreino = None
    trava_retreino = threading.Lock()
    app.state.recalculo = {"estado": "nunca executado"}
    app.state.thread_recalculo = None
    trava_recalculo = threading.Lock()

    app.add_middleware(
        CORSMiddleware,
        allow_origins=config.origens_permitidas,
        allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",  # flutter run (porta aleatória)
        allow_methods=["GET", "POST"],
        allow_headers=["Authorization", "Content-Type"],
    )

    @app.exception_handler(pp.DadosInvalidos)
    def _dados_invalidos(_: Request, erro: pp.DadosInvalidos):
        return JSONResponse(status_code=422, content={"detail": str(erro)})

    # ---------------- autenticação e perfis ----------------
    def exigir_repositorio():
        if repositorio is None:
            raise HTTPException(503, "Banco de dados indisponível na API.")
        return repositorio

    def usuario_atual(authorization: str | None = Header(default=None)) -> Usuario:
        if not config.exigir_autenticacao:  # só para desenvolvimento local
            return Usuario(uid="desenvolvimento", perfil="direcao")
        if not authorization or not authorization.lower().startswith("bearer "):
            raise HTTPException(401, "Envie o token do Firebase no cabeçalho 'Authorization: Bearer <token>'.")
        try:
            dados_token = verificar_token(authorization.split(" ", 1)[1].strip())
        except Exception:
            raise HTTPException(401, "Token inválido ou expirado. Faça login novamente.")
        # Custom claim (definido pelo Admin SDK) evita uma leitura no banco
        perfil = pp.normalizar_perfil(dados_token.get("perfil"))
        if perfil is None:
            perfil = pp.normalizar_perfil(exigir_repositorio().obter_perfil_usuario(dados_token["uid"]))
        return Usuario(uid=dados_token["uid"], perfil=perfil)

    def exigir_perfil(permitidos: frozenset):
        def dependencia(usuario: Usuario = Depends(usuario_atual)) -> Usuario:
            if usuario.perfil not in permitidos:
                raise HTTPException(403, "Seu perfil não tem permissão para esta operação.")
            return usuario

        return dependencia

    equipe = exigir_perfil(PERFIS_EQUIPE)
    gestao = exigir_perfil(PERFIS_GESTAO)
    direcao = exigir_perfil(frozenset({"direcao"}))
    cadastro = exigir_perfil(PERFIS_CADASTRO)

    def processar(repo, alunos: list[tuple[str, dict]], usuario: Usuario, atualizar_resumo: bool = True) -> dict:
        """Calcula o risco de vários alunos e grava, em lotes, só o que mudou."""
        servico = app.state.servico
        itens, respostas, por_classificacao, turmas = [], {}, {}, set()
        for aluno_id, doc in alunos:
            resultado = servico.avaliar_documento(doc)
            campos, historico = preparar_gravacao(doc, resultado, usuario.uid)
            itens.append((aluno_id, campos, historico))
            respostas[aluno_id] = (resultado, campos is not None)
            por_classificacao[resultado.classificacao] = por_classificacao.get(resultado.classificacao, 0) + 1
            turmas.add(doc.get("turma"))
        alterados = repo.gravar_resultados(itens)
        if atualizar_resumo:
            repo.atualizar_resumo_turmas(turmas)
        return {
            "processados": len(alunos),
            "alterados": alterados,
            "porClassificacao": por_classificacao,
            "versaoModelo": servico.versao,
            "_respostas": respostas,
            "_turmas": turmas,
        }

    def publico(resumo: dict) -> dict:
        return {k: v for k, v in resumo.items() if not k.startswith("_")}

    # ---------------- rotas ----------------
    @app.get("/")
    def status_api():
        """Status da API (também usado pelo app para "acordar" o Render)."""
        return {
            "status": "online",
            "sistema": "API Fuzzy ARTMAP TCC",
            "versaoModelo": app.state.servico.versao,
            "bancoDeDados": repositorio is not None,
        }

    @app.post("/prever-evasao")
    def prever_evasao(entrada: EntradaRisco, usuario: Usuario = Depends(equipe)):
        """Simulação: risco para valores informados (não grava nada no banco)."""
        resultado = app.state.servico.avaliar(entrada.frequencia, entrada.nota_media, entrada.faixa_renda)
        return resultado.para_resposta()

    @app.post("/alunos/{aluno_id}/risco")
    def recalcular_aluno(aluno_id: str, usuario: Usuario = Depends(equipe)):
        """Calcula o risco a partir do documento do aluno e grava o resultado."""
        repo = exigir_repositorio()
        doc = repo.obter_aluno(aluno_id)
        if doc is None:
            raise HTTPException(404, "Aluno não encontrado.")
        resultado, alterado = processar(repo, [(aluno_id, doc)], usuario)["_respostas"][aluno_id]
        resposta = resultado.para_resposta()
        if usuario.perfil not in PERFIS_GESTAO:
            resposta.pop("entrada")  # traz a faixa de renda, que professor não vê
        return {"alunoId": aluno_id, "alterado": alterado, **resposta}

    @app.post("/alunos/risco/recalcular")
    def recalcular_varios(pedido: PedidoRecalculo, usuario: Usuario = Depends(equipe)):
        """Recalcula uma lista de alunos ou uma turma (usado após chamada e notas).
        Para a escola inteira, prefira /alunos/risco/recalcular-todos."""
        repo = exigir_repositorio()
        if not pedido.aluno_ids and not pedido.turma and usuario.perfil not in PERFIS_GESTAO:
            raise HTTPException(403, "Só a gestão pode recalcular todos os alunos de uma vez.")
        return publico(processar(repo, repo.listar_alunos(turma=pedido.turma, ids=pedido.aluno_ids), usuario))

    def executar_recalculo_geral(repo, usuario: Usuario):
        try:
            alunos = repo.listar_alunos()
            app.state.recalculo.update(total=len(alunos))
            total = {"processados": 0, "alterados": 0, "porClassificacao": {}}
            turmas: set = set()
            for inicio in range(0, len(alunos), 400):  # progresso visível e lotes de gravação
                parte = processar(repo, alunos[inicio : inicio + 400], usuario, atualizar_resumo=False)
                total["processados"] += parte["processados"]
                total["alterados"] += parte["alterados"]
                for nivel, n in parte["porClassificacao"].items():
                    total["porClassificacao"][nivel] = total["porClassificacao"].get(nivel, 0) + n
                turmas |= parte["_turmas"]
                app.state.recalculo["processados"] = total["processados"]
            repo.atualizar_resumo_turmas(turmas)
            repo.remover_resumos_exceto(turmas)
            app.state.recalculo = {
                "estado": "concluido",
                "concluidoEm": agora_iso(),
                "total": len(alunos),
                **total,
                "versaoModelo": app.state.servico.versao,
            }
        except Exception as erro:
            log.exception("Falha no recálculo geral")
            app.state.recalculo = {"estado": "erro", "concluidoEm": agora_iso(), "mensagem": str(erro)}
        finally:
            trava_recalculo.release()

    @app.post("/alunos/risco/recalcular-todos", status_code=202)
    def recalcular_todos(usuario: Usuario = Depends(gestao)):
        """Recalcula a escola inteira em segundo plano (acompanhe pelo GET)."""
        repo = exigir_repositorio()
        if not trava_recalculo.acquire(blocking=False):
            raise HTTPException(409, "Já existe um recálculo geral em andamento.")
        app.state.recalculo = {
            "estado": "executando",
            "iniciadoEm": agora_iso(),
            "solicitadoPor": usuario.uid,
            "processados": 0,
            "total": None,
        }
        app.state.thread_recalculo = threading.Thread(
            target=executar_recalculo_geral, args=(repo, usuario), daemon=True
        )
        app.state.thread_recalculo.start()
        return app.state.recalculo

    @app.get("/alunos/risco/recalcular-todos")
    def estado_recalculo(usuario: Usuario = Depends(gestao)):
        return app.state.recalculo

    @app.post("/alunos/{aluno_id}/desfecho")
    def registrar_desfecho(aluno_id: str, usuario: Usuario = Depends(gestao)):
        """Chamado quando a situação do aluno muda. Se o desfecho for conhecido
        (Evadido/Concluído), o modelo aprende o caso na hora (aprendizado
        incremental do ARTMAP). Em todos os casos o risco é atualizado."""
        repo = exigir_repositorio()
        doc = repo.obter_aluno(aluno_id)
        if doc is None:
            raise HTTPException(404, "Aluno não encontrado.")
        servico = app.state.servico
        caso, mensagem = servico.caso_de_treino(doc)
        aprendido = False
        if caso is not None:
            x, rotulo = caso
            anterior = doc.get("desfechoAprendido") or {}
            if anterior.get("rotulo") == rotulo:
                mensagem = "Este desfecho já tinha sido aprendido pelo modelo."
            elif "rotulo" in anterior:
                mensagem = "O desfecho mudou depois de aprendido; rode o re-treino completo para corrigir o modelo."
            else:
                servico.aprender_caso(x, rotulo)
                repo.salvar_modelo(servico.para_dict())
                repo.marcar_desfecho_aprendido(aluno_id, {"rotulo": rotulo, "versaoModelo": servico.versao})
                aprendido = True
                mensagem = "Desfecho aprendido pelo modelo (aprendizado incremental)."
        resultado, _ = processar(repo, [(aluno_id, doc)], usuario)["_respostas"][aluno_id]
        return {
            "alunoId": aluno_id,
            "aprendido": aprendido,
            "mensagem": mensagem,
            "versaoModelo": servico.versao,
            "risco": resultado.para_resposta(),
        }

    @app.get("/modelo")
    def info_modelo(usuario: Usuario = Depends(gestao)):
        servico = app.state.servico
        meta = servico.metadados
        return {
            "versao": servico.versao,
            "treinadoEm": meta.get("treinado_em"),
            "atualizadoEm": meta.get("atualizado_em"),
            "origemDados": meta.get("origem_dados"),
            "metricasValidacao": meta.get("metricas_validacao"),
            "casosIncrementais": meta.get("casos_incrementais", 0),
            "categoriasPorRede": servico.comite.n_categorias,
            "retreino": app.state.retreino,
        }

    # ---------------- contas de acesso ----------------
    # Padrão do sistema para dar acesso: sem senha inicial, a conta nasce sem senha
    # e a pessoa define a dela pelo link; com senha inicial, ela é provisória e o
    # app obriga a troca no primeiro login. A senha só é repassada ao Firebase.
    def exigir_contas():
        nonlocal contas
        exigir_repositorio()
        if contas is None:
            contas = ContasFirebase()
        return contas

    def gerar_link(gestor, email: str) -> str:
        try:
            return gestor.link_de_senha(email)
        except Exception:
            log.exception("Falha ao gerar o link de senha")
            raise HTTPException(502, "A conta está pronta, mas o link não foi gerado. Peça um novo link.")

    def criar_conta(gestor, email: str, nome: str, uid: str | None = None, senha: str | None = None) -> str:
        try:
            return gestor.criar(email, nome, uid=uid, senha=senha)
        except EmailEmUso:
            raise HTTPException(409, "Já existe uma conta com este e-mail.")
        except ValueError as erro:
            raise HTTPException(422, f"Dados inválidos para criar a conta: {erro}")

    def resposta_de_acesso(gestor, uid: str, email: str, nova: bool, senha: str | None) -> dict:
        return {
            "uid": uid,
            "email": email,
            "novaConta": nova,
            "senhaProvisoria": senha is not None,
            "link": None if senha is not None else gerar_link(gestor, email),
        }

    def dar_acesso(repo, gestor, uid: str, pedido: PedidoAcesso, nome: str, perfil: str, gravar) -> dict:
        """Dá acesso a quem já está cadastrado. O UID da conta é o id do documento,
        que é o que as telas e as regras esperam. Repetir o pedido só gera um novo link."""
        email = pedido.email.strip().lower()
        senha = pedido.senha_inicial
        email_atual = gestor.obter_email(uid)
        nova = email_atual is None
        if not nova:
            # O id do documento é escolhido por quem cadastra: sem esta conferência,
            # um cadastro criado com o UID da direção daria acesso à conta dela
            atual = repo.obter_perfil_usuario(uid)
            if atual and pp.normalizar_perfil(atual) != perfil:
                raise HTTPException(409, "Este identificador já pertence a uma conta com outro perfil.")
            if (email_atual or "").lower() != email:
                raise HTTPException(409, f"Esta pessoa já tem acesso com outro e-mail ({email_atual}).")
            if senha is not None:
                # Ninguém troca em silêncio a senha de uma conta que já está em uso
                raise HTTPException(409, "Esta pessoa já tem conta. Deixe a senha em branco para gerar um link.")
        if nova:
            criar_conta(gestor, email, nome, uid=uid, senha=senha)
        try:
            gestor.definir_perfil(uid, perfil)
            gravar(uid, nome, email, trocar_senha=senha is not None)
        except Exception:
            if nova:
                gestor.remover(uid)
            raise
        return resposta_de_acesso(gestor, uid, email, nova, senha)

    @app.post("/contas/aluno/{aluno_id}")
    def criar_acesso_aluno(aluno_id: str, pedido: PedidoAcesso, usuario: Usuario = Depends(cadastro)):
        """Dá acesso a um aluno já matriculado."""
        repo, gestor = exigir_repositorio(), exigir_contas()
        doc = repo.obter_aluno(aluno_id)
        if doc is None:
            raise HTTPException(404, "Aluno não encontrado.")
        return dar_acesso(repo, gestor, aluno_id, pedido, doc.get("nome") or "Aluno", "aluno", repo.registrar_conta_aluno)

    @app.post("/contas/professor", status_code=201)
    def criar_conta_professor(pedido: PedidoProfessor, usuario: Usuario = Depends(cadastro)):
        """Uma conta com este e-mail, mesmo sem perfil, nunca é reaproveitada: qualquer
        pessoa pode se cadastrar no Firebase com o e-mail de um professor e, com a
        senha já escolhida por ela, entraria como professor."""
        repo, gestor = exigir_repositorio(), exigir_contas()
        email = pedido.email.strip().lower()
        nome = pedido.nome.strip()
        senha = pedido.senha_inicial
        uid = criar_conta(gestor, email, nome, senha=senha)
        try:
            gestor.definir_perfil(uid, "professor")
            repo.registrar_conta_professor(
                uid, nome, email, pedido.telefone.strip(), pedido.turmas, pedido.disciplinas, trocar_senha=senha is not None
            )
        except Exception:
            gestor.remover(uid)
            raise
        return resposta_de_acesso(gestor, uid, email, True, senha)

    @app.post("/contas/professor/{uid}")
    def criar_acesso_professor(uid: str, pedido: PedidoAcesso, usuario: Usuario = Depends(cadastro)):
        """Dá acesso a um professor que já está na lista, sem mexer nas turmas dele."""
        repo, gestor = exigir_repositorio(), exigir_contas()
        doc = repo.obter_professor(uid)
        if doc is None:
            raise HTTPException(404, "Professor não encontrado.")
        return dar_acesso(repo, gestor, uid, pedido, doc.get("nome") or "Professor", "professor", repo.registrar_acesso_professor)

    @app.post("/contas/{uid}/link-senha")
    def novo_link_de_senha(uid: str, usuario: Usuario = Depends(cadastro)):
        repo, gestor = exigir_repositorio(), exigir_contas()
        if pp.normalizar_perfil(repo.obter_perfil_usuario(uid)) not in PERFIS_COM_LINK_DE_SENHA:
            raise HTTPException(403, "Só é possível gerar link para contas de aluno ou professor.")
        email = gestor.obter_email(uid)
        if not email:
            raise HTTPException(404, "Esta pessoa ainda não tem conta de acesso.")
        return {"uid": uid, "email": email, "novaConta": False, "link": gerar_link(gestor, email)}

    def executar_retreino(repo):
        try:
            X_base, y_base = carregar_base_csv(config.arquivo_base)
            X_reais, y_reais, ignorados = [], [], 0
            for _, doc in repo.listar_desfechos():
                caso, _ = ServicoRisco.caso_de_treino(doc)
                if caso is None:
                    ignorados += 1
                    continue
                X_reais.append(caso[0])
                y_reais.append(caso[1])
            X = np.vstack([X_base, np.array(X_reais)]) if X_reais else X_base
            y = np.concatenate([y_base, np.array(y_reais, dtype=int)])
            atual = app.state.servico
            metricas = validacao_cruzada(X, y, n_redes=atual.comite.n_redes)
            origem = {"base_sintetica": int(len(y_base)), "casos_reais": len(y_reais), "casos_ignorados": ignorados}
            resumo = {
                "metricas": metricas,
                "origemDados": origem,
                "metricasModeloAnterior": atual.metadados.get("metricas_validacao"),
            }
            if metricas["recall"] < config.recall_minimo or metricas["f1"] < config.f1_minimo:
                app.state.retreino = {
                    "estado": "rejeitado",
                    "concluidoEm": agora_iso(),
                    "mensagem": (
                        f"O modelo novo ficou abaixo do mínimo (recall ≥ {config.recall_minimo:.0%} e "
                        f"F1 ≥ {config.f1_minimo:.0%}); o modelo atual foi mantido."
                    ),
                    **resumo,
                }
                return
            novo = treinar_servico(X, y, origem, metricas, n_redes=atual.comite.n_redes)
            repo.salvar_modelo(novo.para_dict(), manter_anterior=True)
            app.state.servico = novo
            app.state.retreino = {
                "estado": "concluido",
                "concluidoEm": agora_iso(),
                "versao": novo.versao,
                "mensagem": "Modelo re-treinado e publicado. Recalcule os riscos para atualizar os alunos.",
                **resumo,
            }
        except Exception as erro:
            log.exception("Falha no re-treino")
            app.state.retreino = {"estado": "erro", "concluidoEm": agora_iso(), "mensagem": str(erro)}
        finally:
            trava_retreino.release()

    @app.post("/modelo/retreinar", status_code=202)
    def retreinar(usuario: Usuario = Depends(direcao)):
        """Re-treino completo (base + desfechos confirmados) em segundo plano.
        O modelo novo só é publicado se passar no critério mínimo de qualidade."""
        repo = exigir_repositorio()
        if not trava_retreino.acquire(blocking=False):
            raise HTTPException(409, "Já existe um re-treino em andamento.")
        app.state.retreino = {"estado": "executando", "iniciadoEm": agora_iso(), "solicitadoPor": usuario.uid}
        app.state.thread_retreino = threading.Thread(target=executar_retreino, args=(repo,), daemon=True)
        app.state.thread_retreino.start()
        return app.state.retreino

    return app
