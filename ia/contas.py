"""Contas de acesso no Firebase Authentication, atrás de uma classe pequena para
que as rotas da API possam ser testadas sem o Firebase.
"""

from __future__ import annotations


class EmailEmUso(Exception):
    """Já existe uma conta com este e-mail."""


class ContasFirebase:
    def __init__(self):
        from firebase_admin import auth

        self._auth = auth

    def obter_email(self, uid: str) -> str | None:
        """E-mail da conta ("" se ela não tiver) ou None se a conta não existir."""
        try:
            return self._auth.get_user(uid).email or ""
        except self._auth.UserNotFoundError:
            return None

    def criar(self, email: str, nome: str, uid: str | None = None, senha: str | None = None) -> str:
        try:
            return self._auth.create_user(uid=uid, email=email, display_name=nome, password=senha).uid
        except self._auth.EmailAlreadyExistsError as erro:
            raise EmailEmUso(email) from erro

    def remover(self, uid: str) -> None:
        self._auth.delete_user(uid)

    def definir_perfil(self, uid: str, perfil: str) -> None:
        """Custom claim lido pelas regras do Firestore e pela API."""
        atuais = self._auth.get_user(uid).custom_claims or {}
        self._auth.set_custom_user_claims(uid, {**atuais, "perfil": perfil})

    def link_de_senha(self, email: str) -> str:
        return self._auth.generate_password_reset_link(email)
