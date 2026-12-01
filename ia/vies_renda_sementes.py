"""Erro por faixa de renda nas cinco sementes e efeito do limiar de alerta (Seção 6.5).

`analises_complementares.py` mostra o erro por renda só na semente 42; aqui ele é
repetido nas cinco sementes usadas nas demais métricas (média e intervalo) e
comparado entre limiares de alerta (4, 5 ou 6 votos de 7), sem a renda e com a
regressão logística. Mesmas dobras e sementes de `treinar_modelo.py`.

Este script não mede latência nem altera os outros arquivos de resultados.

Saída: resultados/vies_renda_sementes.md
Uso: python vies_renda_sementes.py
"""

from __future__ import annotations

from datetime import datetime

import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import StratifiedKFold

from analises_complementares import RENDAS, cv_comite, metricas_completas, num, tabela
from servico_risco import carregar_base_csv
from treinar_modelo import ARQUIVO_BASE, N_REDES, PASTA_RESULTADOS, SEMENTE, SEMENTES_COMITE

ARQUIVO_SAIDA = PASTA_RESULTADOS / "vies_renda_sementes.md"


def por_renda(X, y, previsto) -> dict:
    """Métricas separadas por faixa de renda (a renda é a 3ª coluna da base)."""
    return {nome: metricas_completas(y[X[:, 2] == valor], previsto[X[:, 2] == valor]) for nome, valor in RENDAS.items()}


def resumo(X, y, scores: list[np.ndarray], limiar: float) -> dict:
    """Médias entre execuções: acurácia, recall e taxa de falso positivo por renda."""
    execucoes = []
    for score in scores:
        previsto = (score >= limiar - 1e-9).astype(int)
        execucoes.append({"geral": metricas_completas(y, previsto), "renda": por_renda(X, y, previsto)})
    media = lambda f: float(np.mean([f(e) for e in execucoes]))  # noqa: E731
    return {
        "acuracia": media(lambda e: e["geral"]["acuracia"]),
        "recall": media(lambda e: e["geral"]["recall"]),
        "fp": {r: media(lambda e, r=r: e["renda"][r]["taxa_falso_positivo"]) for r in RENDAS},
        "recall_renda": {r: media(lambda e, r=r: e["renda"][r]["recall"]) for r in RENDAS},
    }


def main() -> None:
    X, y = carregar_base_csv(ARQUIVO_BASE)
    folds = list(StratifiedKFold(n_splits=5, shuffle=True, random_state=SEMENTE).split(X, y))

    print("Comitê com as três variáveis, 5 sementes...")
    com_renda = {s: cv_comite(X, y, folds, s)[0] for s in SEMENTES_COMITE}
    print("Comitê sem a renda, 5 sementes...")
    sem_renda = [cv_comite(X, y, folds, s, colunas=(0, 1))[0] for s in SEMENTES_COMITE]
    print("Regressão logística...")
    logistica = np.zeros(len(y))
    for treino, teste in folds:
        logistica[teste] = LogisticRegression().fit(X[treino], y[treino]).predict_proba(X[teste])[:, 1]

    # 1. Erro por renda em cada semente (limiar atual: 4 de 7 votos)
    linhas_sementes, fp_por_semente = [], {r: [] for r in RENDAS}
    for semente, score in com_renda.items():
        renda = por_renda(X, y, (score >= 0.5).astype(int))
        for r in RENDAS:
            fp_por_semente[r].append(renda[r]["taxa_falso_positivo"])
        linhas_sementes.append(
            [str(semente)]
            + [num(100 * renda[r]["taxa_falso_positivo"]) + "%" for r in RENDAS]
            + [num(100 * renda[r]["recall"]) + "%" for r in RENDAS]
        )
    atual = resumo(X, y, list(com_renda.values()), 4 / N_REDES)
    linhas_sementes.append(
        ["**Média**"]
        + [f"**{num(100 * atual['fp'][r])}%**" for r in RENDAS]
        + [f"**{num(100 * atual['recall_renda'][r])}%**" for r in RENDAS]
    )

    # 2. Limiar de alerta, sem renda e regressão logística
    opcoes = [
        ("Comitê, alerta com 4 de 7 votos (atual)", list(com_renda.values()), 4 / N_REDES),
        ("Comitê, alerta com 5 de 7 votos (faixa Alto do painel)", list(com_renda.values()), 5 / N_REDES),
        ("Comitê, alerta com 6 de 7 votos", list(com_renda.values()), 6 / N_REDES),
        ("Comitê sem a renda, 4 de 7 votos", sem_renda, 4 / N_REDES),
        ("Comitê sem a renda, 5 de 7 votos", sem_renda, 5 / N_REDES),
        ("Regressão logística (probabilidade ≥ 0,5)", [logistica], 0.5),
    ]
    linhas_opcoes = []
    for nome, scores, limiar in opcoes:
        r = resumo(X, y, scores, limiar)
        linhas_opcoes.append(
            [nome, num(100 * r["acuracia"]) + "%", num(100 * r["recall"]) + "%"]
            + [num(100 * r["fp"][faixa]) + "%" for faixa in RENDAS]
        )

    md = [
        "# Erro por faixa de renda nas cinco sementes e limiar de alerta",
        "",
        f"Gerado por `vies_renda_sementes.py` em {datetime.now():%d/%m/%Y %H:%M}. Base sintética de {len(y)} alunos, "
        f"validação cruzada estratificada de 5 dobras (`random_state={SEMENTE}`), sementes {SEMENTES_COMITE}. "
        "Previsões fora da dobra. Taxa de falso positivo = alunos que não evadiram e receberam alerta ÷ alunos que "
        "não evadiram, dentro de cada faixa.",
        "",
        "## 1. Erro por faixa de renda em cada semente (alerta com 4 de 7 votos)",
        "",
        tabela(
            ["Semente"] + [f"Falso positivo ({r})" for r in RENDAS] + [f"Recall ({r})" for r in RENDAS],
            linhas_sementes,
        ),
        "",
        f"A semente {SEMENTE} (a da Tabela 10 e de `analises_complementares.md`) é a de menor taxa de falso positivo "
        f"na renda baixa ({num(100 * fp_por_semente['baixa'][0])}%); nas outras sementes ela vai de "
        f"{num(100 * min(fp_por_semente['baixa'][1:]))}% a {num(100 * max(fp_por_semente['baixa'][1:]))}%.",
        "",
        "## 2. Limiar de alerta, modelo sem a renda e regressão logística (média das execuções)",
        "",
        tabela(
            ["Opção", "Acurácia", "Recall", "Falso positivo (baixa)", "Falso positivo (média)", "Falso positivo (alta)"],
            linhas_opcoes,
        ),
        "",
        "Leitura: tirar a renda ou trocar de modelo não reduz o falso positivo na renda baixa; subir o limiar reduz, "
        "ao custo de recall. O painel já pinta de vermelho (Alto) só quem tem de 5 a 7 votos. O limiar de 4 votos é o "
        "usado nas métricas do trabalho; os outros foram calculados depois de conhecer os resultados e servem para "
        "discutir a troca entre recall e falsos positivos, não para escolher o limiar com estes mesmos dados.",
        "",
    ]
    ARQUIVO_SAIDA.write_text("\n".join(md), encoding="utf-8")
    print(f"Relatório salvo em {ARQUIVO_SAIDA}")


if __name__ == "__main__":
    main()
