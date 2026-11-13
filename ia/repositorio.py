"""Acesso ao Firestore pela API (Firebase Admin SDK, que não passa pelas regras
de segurança). Só a API grava os campos de risco, o resumo por turma e o modelo.
"""

from __future__ import annotations

import json
import logging
import os
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from preprocessamento import NOTAS_DAS_DISCIPLINAS, slug
from servico_risco import CAMPOS_RESULTADO

log = logging.getLogger("api_ia")

PASTA = Path(__file__).resolve().parent
COLECAO_ALUNOS = "alunos"
COLECAO_USUARIOS = "DBSistemaTCC"
COLECAO_MODELOS = "modelos_ia"
COLECAO_RESUMO_TURMAS = "estatisticas_turmas"
COLECAO_PROFESSORES = "professores"
STATUS_COM_DESFECHO = ["Evadido", "Concluído"]
OPERACOES_POR_LOTE = 450  # limite do Firestore: 500 por lote

# A API só lê o que usa (CPF, contatos e responsáveis ficam de fora: LGPD).
# faixaRenda e renda aqui só valem para cadastros ainda não migrados para
# `privado/dados` (ver migrar_dados_privados.py).
CAMPOS_LIDOS = [
    "nome", "nomeBusca", "turma", "statusMatricula", "aulasRegistradas", "faltas", "frequencia",
    "notaMediaGeral", "faixaRenda", "renda", *CAMPOS_RESULTADO, "versaoModelo", "desfechoAprendido",
    "totalIntervencoes",
]
CAMPOS_PRIVADOS_LIDOS = ["faixaRenda", "renda"]
LEITURAS_POR_LOTE = 300
SUBCOLECAO_DISCIPLINAS = "disciplinas"
LEITURAS_EM_PARALELO = 16


def _agregar(consulta) -> dict:
    """Executa uma consulta de agregação e devolve {alias: valor}."""
    resultado = consulta.get()
    linhas = resultado[0] if resultado and isinstance(resultado[0], list) else resultado
    return {r.alias: r.value for r in linhas}


class RepositorioFirestore:
    def __init__(self, db):
        from firebase_admin import firestore

        self.db = db
        self._carimbo = firestore.SERVER_TIMESTAMP
        self._filtro = firestore.FieldFilter

    def _alunos(self):
        return self.db.collection(COLECAO_ALUNOS)

    def _privado(self, aluno_id: str):
        return self._alunos().document(aluno_id).collection("privado").document("dados")

    def _com_privados(self, itens: list[tuple[str, dict]]) -> list[tuple[str, dict]]:
        """Junta a renda (só a gestão lê `privado/dados`) ao documento do aluno."""
        privados: dict[str, dict] = {}
        for inicio in range(0, len(itens), LEITURAS_POR_LOTE):
            refs = [self._privado(i) for i, _ in itens[inicio : inicio + LEITURAS_POR_LOTE]]
            for snap in self.db.get_all(refs, field_paths=CAMPOS_PRIVADOS_LIDOS):
                if snap.exists:
                    privados[snap.reference.parent.parent.id] = snap.to_dict() or {}
        return [(i, {**doc, **privados.get(i, {})}) for i, doc in itens]

    def _notas_do_aluno(self, aluno_id: str) -> list | None:
        """Todas as notas de `alunos/{id}/disciplinas`; None se não há disciplinas."""
        disciplinas = self._alunos().document(aluno_id).collection(SUBCOLECAO_DISCIPLINAS)
        snaps = list(disciplinas.select(["notas"]).stream())
        if not snaps:
            return None
        notas: list = []
        for snap in snaps:
            valor = (snap.to_dict() or {}).get("notas")
            notas.extend(valor if isinstance(valor, list) else [] if valor is None else [valor])
        return notas

    def _com_notas(self, itens: list[tuple[str, dict]]) -> list[tuple[str, dict]]:
        """Junta as notas por disciplina a cada aluno. A média geral é calculada a
        partir delas, porque `notaMediaGeral` só é atualizada quando o professor
        lança notas pelo app, e não quando alguém as edita no console."""
        with ThreadPoolExecutor(LEITURAS_EM_PARALELO) as leitores:
            notas = list(leitores.map(self._notas_do_aluno, [i for i, _ in itens]))
        return [(i, doc if n is None else {**doc, NOTAS_DAS_DISCIPLINAS: n}) for (i, doc), n in zip(itens, notas)]

    def _completar(self, itens: list[tuple[str, dict]]) -> list[tuple[str, dict]]:
        return self._com_notas(self._com_privados(itens))

    # ---------------- leitura ----------------
    def obter_aluno(self, aluno_id: str) -> dict | None:
        snap = self._alunos().document(aluno_id).get(field_paths=CAMPOS_LIDOS)
        if not snap.exists:
            return None
        return self._completar([(aluno_id, snap.to_dict() or {})])[0][1]

    def listar_alunos(self, turma: str | None = None, ids: list[str] | None = None) -> list[tuple[str, dict]]:
        if ids:
            snaps = self.db.get_all([self._alunos().document(i) for i in ids], field_paths=CAMPOS_LIDOS)
        else:
            consulta = self._alunos().select(CAMPOS_LIDOS)
            if turma:
                consulta = consulta.where(filter=self._filtro("turma", "==", turma))
            snaps = consulta.stream()
        return self._completar([(s.id, s.to_dict() or {}) for s in snaps if s.exists])

    def listar_desfechos(self) -> list[tuple[str, dict]]:
        consulta = self._alunos().select(CAMPOS_LIDOS).where(
            filter=self._filtro("statusMatricula", "in", STATUS_COM_DESFECHO)
        )
        return self._completar([(s.id, s.to_dict() or {}) for s in consulta.stream()])

    def obter_perfil_usuario(self, uid: str) -> str | None:
        snap = self.db.collection(COLECAO_USUARIOS).document(uid).get()
        return (snap.to_dict() or {}).get("perfil") if snap.exists else None

    # ---------------- gravação ----------------
    def gravar_resultados(self, itens: list[tuple[str, dict | None, dict | None]]) -> int:
        """Grava (aluno_id, campos, histórico) em lotes. Itens sem nada a gravar
        são ignorados. Devolve quantos alunos foram alterados."""
        lote, operacoes, alterados = self.db.batch(), 0, 0
        for aluno_id, campos, historico in itens:
            necessarias = (1 if campos else 0) + (1 if historico else 0)
            if not necessarias:
                continue
            if operacoes + necessarias > OPERACOES_POR_LOTE:
                lote.commit()
                lote, operacoes = self.db.batch(), 0
            ref = self._alunos().document(aluno_id)
            if campos:
                if any(c in campos for c in CAMPOS_RESULTADO):
                    campos = {**campos, "riscoAtualizadoEm": self._carimbo}
                if "notaMediaGeral" in campos:  # mesmo carimbo que o app grava
                    campos = {**campos, "notaAtualizadaEm": self._carimbo}
                lote.update(ref, campos)
            if historico:
                lote.set(ref.collection("historicoRisco").document(), {**historico, "em": self._carimbo})
            operacoes += necessarias
            alterados += 1
        if operacoes:
            lote.commit()
        return alterados

    def marcar_desfecho_aprendido(self, aluno_id: str, info: dict) -> None:
        self._alunos().document(aluno_id).update({"desfechoAprendido": {**info, "em": self._carimbo}})

    # ---------------- contas de acesso ----------------
    def _perfil_de_acesso(self, lote, uid: str, nome: str, email: str, perfil: str, trocar_senha: bool) -> None:
        dados = {"nome": nome, "email": email, "perfil": perfil, "criadoEm": self._carimbo}
        if trocar_senha:  # senha provisória: o app obriga a troca no primeiro login
            dados["trocarSenha"] = True
        lote.set(self.db.collection(COLECAO_USUARIOS).document(uid), dados, merge=True)

    def registrar_conta_aluno(self, aluno_id: str, nome: str, email: str, trocar_senha: bool = False) -> None:
        lote = self.db.batch()
        self._perfil_de_acesso(lote, aluno_id, nome, email, "aluno", trocar_senha)
        lote.update(self._alunos().document(aluno_id), {"temAcesso": True})
        lote.set(self._privado(aluno_id), {"email": email}, merge=True)
        lote.commit()

    def registrar_conta_professor(
        self, uid: str, nome: str, email: str, telefone: str, turmas, disciplinas, trocar_senha: bool = False
    ) -> None:
        lote = self.db.batch()
        self._perfil_de_acesso(lote, uid, nome, email, "professor", trocar_senha)
        lote.set(
            self.db.collection(COLECAO_PROFESSORES).document(uid),
            {
                "nome": nome,
                "email": email,
                "telefone": telefone,
                "matricula": int(time.time() * 1000) % 100_000_000,
                "turmas": list(turmas),
                "disciplinas": list(disciplinas),
            },
        )
        lote.commit()

    def obter_professor(self, uid: str) -> dict | None:
        snap = self.db.collection(COLECAO_PROFESSORES).document(uid).get(field_paths=["nome", "email"])
        return (snap.to_dict() or {}) if snap.exists else None

    def registrar_acesso_professor(self, uid: str, nome: str, email: str, trocar_senha: bool = False) -> None:
        """Conta para um professor já cadastrado: turmas e disciplinas continuam as mesmas."""
        lote = self.db.batch()
        self._perfil_de_acesso(lote, uid, nome, email, "professor", trocar_senha)
        lote.update(self.db.collection(COLECAO_PROFESSORES).document(uid), {"email": email})
        lote.commit()

    # ---------------- resumo por turma (painel da diretoria) ----------------
    def atualizar_resumo_turmas(self, turmas) -> None:
        """Alunos ativos e média geral de cada turma, com agregações no servidor
        (o app lê um documento por turma em vez de baixar todos os alunos; a média
        por agregação nem existe no Firestore do Windows desktop)."""
        colecao = self.db.collection(COLECAO_RESUMO_TURMAS)
        for turma in {t for t in turmas if t}:
            ativos = self._alunos().where(filter=self._filtro("statusMatricula", "==", "Ativo")).where(
                filter=self._filtro("turma", "==", turma)
            )
            total = _agregar(ativos.count(alias="ativos"))["ativos"]
            if not total:
                colecao.document(slug(turma)).delete()
                continue
            notas = _agregar(
                ativos.where(filter=self._filtro("notaMediaGeral", ">=", 0))
                .count(alias="comNota")
                .avg("notaMediaGeral", alias="media")
            )
            colecao.document(slug(turma)).set(
                {
                    "turma": turma,
                    "alunosAtivos": int(total),
                    "alunosComNota": int(notas.get("comNota") or 0),
                    "media": notas.get("media"),
                    "atualizadoEm": self._carimbo,
                }
            )

    def remover_resumos_exceto(self, turmas) -> None:
        manter = {slug(t) for t in turmas if t}
        for snap in self.db.collection(COLECAO_RESUMO_TURMAS).stream():
            if snap.id not in manter:
                snap.reference.delete()

    # ---------------- modelo ----------------
    def carregar_modelo(self) -> dict | None:
        snap = self.db.collection(COLECAO_MODELOS).document("atual").get()
        return snap.to_dict() if snap.exists else None

    def salvar_modelo(self, dados: dict, manter_anterior: bool = False) -> None:
        """O disco do Render é apagado a cada reinício: o modelo vive no Firestore."""
        colecao = self.db.collection(COLECAO_MODELOS)
        if manter_anterior:
            atual = colecao.document("atual").get()
            if atual.exists:
                colecao.document("anterior").set(atual.to_dict())
        colecao.document("atual").set(dados)


def conectar_firestore() -> RepositorioFirestore | None:
    """Usa FIREBASE_CREDENTIALS_JSON (Render) ou ia/chave_firebase.json (local)."""
    try:
        import firebase_admin
        from firebase_admin import credentials, firestore

        if not firebase_admin._apps:
            json_ambiente = os.environ.get("FIREBASE_CREDENTIALS_JSON")
            if json_ambiente:
                credencial = credentials.Certificate(json.loads(json_ambiente))
            else:
                credencial = credentials.Certificate(str(PASTA / "chave_firebase.json"))
            firebase_admin.initialize_app(credencial)
        log.info("Conectado ao Firestore.")
        return RepositorioFirestore(firestore.client())
    except Exception as erro:  # sem credencial: a API sobe, mas sem banco
        log.error("Firestore indisponível: %s", erro)
        return None
