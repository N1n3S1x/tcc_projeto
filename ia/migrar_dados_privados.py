"""Move os dados pessoais dos alunos para `alunos/{id}/privado/dados`.

Rules do Firestore não filtram campos na leitura: enquanto CPF, renda e telefone
do responsável estiverem no documento principal, qualquer professor consegue
lê-los. A subcoleção privada só é lida pela gestão e pelo próprio aluno.

Cada aluno é movido num lote só (grava em `privado/dados` e apaga do documento
principal juntos), e rodar de novo não repete nada.

Uso (na pasta ia/, com chave_firebase.json ou FIREBASE_CREDENTIALS_JSON):
  python migrar_dados_privados.py             só mostra o que mudaria
  python migrar_dados_privados.py --aplicar   grava

Rode depois de publicar a API, as regras e o app. Em seguida use "Recalcular
riscos" no painel: isso regrava os textos antigos de fatores e perfil, que ainda
citam a renda.
"""

from __future__ import annotations

import argparse
import sys

from repositorio import OPERACOES_POR_LOTE, conectar_firestore

CAMPOS_PRIVADOS = ("cpf", "dataNascimento", "responsavel", "faixaRenda", "renda", "telefone", "email")


def separar_dados_privados(doc: dict) -> tuple[dict, dict]:
    """(campos que ficam no documento principal, campos pessoais)."""
    publicos = {k: v for k, v in doc.items() if k not in CAMPOS_PRIVADOS}
    privados = {k: v for k, v in doc.items() if k in CAMPOS_PRIVADOS}
    return publicos, privados


def migrar(db, aplicar: bool) -> dict:
    from firebase_admin import firestore

    alunos = db.collection("alunos")
    usuarios = db.collection("DBSistemaTCC")
    contagem = {"alunos": 0, "movidos": 0, "comAcesso": 0}
    lote, operacoes = db.batch(), 0
    # Paginação pelo id: um stream único pode expirar em escolas grandes
    ultimo = None
    while True:
        consulta = alunos.order_by("__name__").limit(OPERACOES_POR_LOTE)
        if ultimo is not None:
            consulta = consulta.start_after(ultimo)
        snaps = list(consulta.stream())
        if not snaps:
            break
        ultimo = snaps[-1]
        contas = {s.id: s.exists for s in db.get_all([usuarios.document(s.id) for s in snaps], field_paths=["perfil"])}
        for snap in snaps:
            contagem["alunos"] += 1
            doc = snap.to_dict() or {}
            _, privados = separar_dados_privados(doc)
            mudancas = {campo: firestore.DELETE_FIELD for campo in privados}
            if contas.get(snap.id) and not doc.get("temAcesso"):
                mudancas["temAcesso"] = True  # conta criada antes deste campo existir
                contagem["comAcesso"] += 1
            if privados:
                contagem["movidos"] += 1
            if not mudancas or not aplicar:
                continue
            if operacoes + 2 > OPERACOES_POR_LOTE:
                lote.commit()
                lote, operacoes = db.batch(), 0
            if privados:
                lote.set(snap.reference.collection("privado").document("dados"), privados, merge=True)
                operacoes += 1
            lote.update(snap.reference, mudancas)
            operacoes += 1
    if operacoes:
        lote.commit()
    return contagem


def main() -> None:
    parser = argparse.ArgumentParser(description="Move os dados pessoais dos alunos para a subcoleção privada.")
    parser.add_argument("--aplicar", action="store_true", help="grava as mudanças (sem isto, só mostra)")
    args = parser.parse_args()
    repositorio = conectar_firestore()
    if repositorio is None:
        sys.exit("Sem acesso ao Firebase: coloque a chave em ia/chave_firebase.json.")
    contagem = migrar(repositorio.db, args.aplicar)
    print(
        f"{contagem['alunos']} aluno(s) lidos; {contagem['movidos']} com dados pessoais a mover; "
        f"{contagem['comAcesso']} com conta a marcar como temAcesso."
    )
    print("Gravado." if args.aplicar else "Nada foi gravado. Para gravar, rode de novo com --aplicar.")


if __name__ == "__main__":
    main()
