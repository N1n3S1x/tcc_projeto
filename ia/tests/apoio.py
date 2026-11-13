"""Utilidades dos testes: caminho de importação e um repositório em memória
que imita o Firestore (mesma interface de repositorio.RepositorioFirestore)."""

import json
import sys
from pathlib import Path

PASTA_IA = Path(__file__).resolve().parents[1]
if str(PASTA_IA) not in sys.path:
    sys.path.insert(0, str(PASTA_IA))

ARQUIVO_MODELO = PASTA_IA / "modelo" / "modelo_fuzzy_artmap.json"

from contas import EmailEmUso  # noqa: E402
from preprocessamento import NOTAS_DAS_DISCIPLINAS, slug  # noqa: E402


class ContasMemoria:
    """Mesma interface de contas.ContasFirebase."""

    def __init__(self, contas=None):
        self.contas = dict(contas or {})  # uid -> e-mail
        self.perfis = {}
        self.senhas = {}
        self.proximo = 0

    def obter_email(self, uid):
        return self.contas.get(uid)

    def criar(self, email, nome, uid=None, senha=None):
        if email in self.contas.values():
            raise EmailEmUso(email)
        self.proximo += 1
        uid = uid or f"novo-{self.proximo}"
        self.contas[uid] = email
        self.senhas[uid] = senha
        return uid

    def remover(self, uid):
        del self.contas[uid]

    def definir_perfil(self, uid, perfil):
        self.perfis[uid] = perfil

    def link_de_senha(self, email):
        return f"https://exemplo.test/redefinir?email={email}"


class RepositorioMemoria:
    def __init__(self, alunos=None, usuarios=None, privados=None, disciplinas=None):
        self.alunos = {k: dict(v) for k, v in (alunos or {}).items()}
        self.privados = {k: dict(v) for k, v in (privados or {}).items()}
        # aluno_id -> {disciplina: lista de notas}, como alunos/{id}/disciplinas
        self.disciplinas = {k: dict(v) for k, v in (disciplinas or {}).items()}
        self.usuarios = dict(usuarios or {})
        self.professores: dict[str, dict] = {}
        self.trocar_senha: set[str] = set()  # quem precisa trocar a senha no primeiro login
        self.falhar_registro = False
        self.historico: dict[str, list] = {}
        self.modelos: dict[str, dict] = {}
        self.resumos: dict[str, dict] = {}
        self.gravacoes = 0  # operações de escrita (para testar que nada é regravado à toa)

    def _com_privados(self, aluno_id, doc):
        privados = self.privados.get(aluno_id, {})
        doc = {**doc, **{c: privados[c] for c in ("faixaRenda", "renda") if c in privados}}
        if self.disciplinas.get(aluno_id):
            doc[NOTAS_DAS_DISCIPLINAS] = [n for notas in self.disciplinas[aluno_id].values() for n in notas]
        return doc

    def obter_aluno(self, aluno_id):
        doc = self.alunos.get(aluno_id)
        return self._com_privados(aluno_id, doc) if doc is not None else None

    def listar_alunos(self, turma=None, ids=None):
        itens = [(i, self.alunos[i]) for i in ids if i in self.alunos] if ids else list(self.alunos.items())
        return [(i, self._com_privados(i, d)) for i, d in itens if not turma or d.get("turma") == turma]

    def listar_desfechos(self):
        return [
            (i, self._com_privados(i, d))
            for i, d in self.alunos.items()
            if d.get("statusMatricula") in ("Evadido", "Concluído")
        ]

    def _marcar_troca(self, uid, trocar_senha):
        if trocar_senha:
            self.trocar_senha.add(uid)

    def registrar_conta_aluno(self, aluno_id, nome, email, trocar_senha=False):
        if self.falhar_registro:
            raise RuntimeError("Firestore indisponível")
        self._marcar_troca(aluno_id, trocar_senha)
        self.usuarios[aluno_id] = "aluno"
        self.alunos[aluno_id]["temAcesso"] = True
        self.privados.setdefault(aluno_id, {})["email"] = email

    def registrar_conta_professor(self, uid, nome, email, telefone, turmas, disciplinas, trocar_senha=False):
        if self.falhar_registro:
            raise RuntimeError("Firestore indisponível")
        self._marcar_troca(uid, trocar_senha)
        self.usuarios[uid] = "professor"
        self.professores[uid] = {
            "nome": nome, "email": email, "telefone": telefone,
            "turmas": list(turmas), "disciplinas": list(disciplinas),
        }

    def obter_professor(self, uid):
        doc = self.professores.get(uid)
        return dict(doc) if doc is not None else None

    def registrar_acesso_professor(self, uid, nome, email, trocar_senha=False):
        if self.falhar_registro:
            raise RuntimeError("Firestore indisponível")
        self._marcar_troca(uid, trocar_senha)
        self.usuarios[uid] = "professor"
        self.professores[uid]["email"] = email

    def gravar_resultados(self, itens):
        alterados = 0
        for aluno_id, campos, historico in itens:
            if not campos and not historico:
                continue
            if campos:
                self.alunos[aluno_id].update(campos)
                self.gravacoes += 1
            if historico:
                self.historico.setdefault(aluno_id, []).append(historico)
                self.gravacoes += 1
            alterados += 1
        return alterados

    def atualizar_resumo_turmas(self, turmas):
        for turma in {t for t in turmas if t}:
            ativos = [d for d in self.alunos.values() if d.get("turma") == turma and d.get("statusMatricula") == "Ativo"]
            if not ativos:
                self.resumos.pop(slug(turma), None)
                continue
            notas = [d["notaMediaGeral"] for d in ativos if isinstance(d.get("notaMediaGeral"), (int, float))]
            self.resumos[slug(turma)] = {
                "turma": turma,
                "alunosAtivos": len(ativos),
                "alunosComNota": len(notas),
                "media": sum(notas) / len(notas) if notas else None,
            }

    def remover_resumos_exceto(self, turmas):
        manter = {slug(t) for t in turmas if t}
        self.resumos = {k: v for k, v in self.resumos.items() if k in manter}

    def marcar_desfecho_aprendido(self, aluno_id, info):
        self.alunos[aluno_id]["desfechoAprendido"] = dict(info)

    def obter_perfil_usuario(self, uid):
        return self.usuarios.get(uid)

    def carregar_modelo(self):
        return self.modelos.get("atual")

    def salvar_modelo(self, dados, manter_anterior=False):
        if manter_anterior and "atual" in self.modelos:
            self.modelos["anterior"] = self.modelos["atual"]
        self.modelos["atual"] = json.loads(json.dumps(dados))  # garante que é serializável


def tem_lista_aninhada(valor) -> bool:
    """O Firestore não aceita arrays diretamente dentro de arrays."""
    if isinstance(valor, dict):
        return any(tem_lista_aninhada(v) for v in valor.values())
    if isinstance(valor, list):
        return any(isinstance(v, list) or tem_lista_aninhada(v) for v in valor)
    return False
