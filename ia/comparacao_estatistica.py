"""Desvio entre dobras de todos os modelos e teste t corrigido contra o comitê (Tabela 6).

Atende à recomendação do orientador: apresentar a variação também para os modelos de
comparação e testar se a diferença para o comitê é significativa nas MESMAS dobras.

- Desvio entre dobras: desvio-padrão (populacional, como em `treinar_modelo.py`) da
  acurácia nas dobras de teste. Para os modelos que dependem da ordem de treino ou da
  semente, entram todas as execuções (rede única: 9 ordens x 5 dobras; comitê: 5
  sementes x 5 dobras).
- Teste t corrigido (Nadeau; Bengio, 2003): diferença pareada por dobra entre o comitê
  e cada modelo (média das execuções em cada dobra), com a variância corrigida pela
  sobreposição dos conjuntos de treino: t = média / sqrt((1/k + n_teste/n_treino) * s²),
  k = 5 dobras e 4 graus de liberdade (uma única partição, r = 1).

Mesmas dobras, sementes e ordens de `treinar_modelo.py` (as acurácias médias reproduzem
a Tabela 6). Saída: resultados/comparacao_estatistica.md
Uso: python comparacao_estatistica.py
"""

from __future__ import annotations

from datetime import datetime

import numpy as np
from scipy import stats
from sklearn.dummy import DummyClassifier
from sklearn.ensemble import RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, recall_score
from sklearn.model_selection import StratifiedKFold
from sklearn.tree import DecisionTreeClassifier

from fuzzy_artmap import FuzzyARTMAP
from servico_risco import carregar_base_csv
from treinar_modelo import (ARQUIVO_BASE, N_ORDENS, PASTA_RESULTADOS, SEMENTE, SEMENTES_COMITE, cv_comite)

ARQUIVO_SAIDA = PASTA_RESULTADOS / "comparacao_estatistica.md"


def por_dobra(y, previsto, folds) -> tuple[list[float], list[float]]:
    """Acurácia e recall de cada dobra de teste."""
    acc = [accuracy_score(y[teste], previsto[teste]) for _, teste in folds]
    rec = [recall_score(y[teste], previsto[teste], zero_division=0) for _, teste in folds]
    return acc, rec


def sklearn_por_dobra(modelo, X, y, folds):
    previsto = np.zeros_like(y)
    for treino, teste in folds:
        previsto[teste] = modelo.fit(X[treino], y[treino]).predict(X[teste])
    return [por_dobra(y, previsto, folds)]


def rede_unica_por_dobra(X, y, folds, **parametros):
    """Mesma sequência de ordens de `treinar_modelo.cv_rede_unica` (ordem do CSV + permutações)."""
    rng = np.random.default_rng(0)
    execucoes = []
    for o in range(N_ORDENS):
        previsto = np.zeros_like(y)
        for treino, teste in folds:
            ordem = treino if o == 0 else rng.permutation(treino)
            previsto[teste] = FuzzyARTMAP(**parametros).treinar(X, y, ordem).prever_lote(X[teste])
        execucoes.append(por_dobra(y, previsto, folds))
    return execucoes


def comite_por_dobra(X, y, folds):
    execucoes = []
    for semente in SEMENTES_COMITE:
        _, previsto, _ = cv_comite(X, y, folds, semente)
        execucoes.append(por_dobra(y, previsto, folds))
    return execucoes


def teste_t_corrigido(diferencas: np.ndarray, n_treino: int, n_teste: int) -> tuple[float, float]:
    """Teste t pareado com a correção de Nadeau e Bengio (2003); devolve (t, p bicaudal)."""
    k = len(diferencas)
    variancia = np.var(diferencas, ddof=1)
    if variancia == 0:
        return float("inf") if diferencas.mean() else 0.0, 0.0 if diferencas.mean() else 1.0
    t = diferencas.mean() / np.sqrt((1 / k + n_teste / n_treino) * variancia)
    p = 2 * stats.t.sf(abs(t), df=k - 1)
    return float(t), float(p)


def num(valor: float, casas: int = 1) -> str:
    return f"{valor:.{casas}f}".replace(".", ",")


def main() -> None:
    X, y = carregar_base_csv(ARQUIVO_BASE)
    folds = list(StratifiedKFold(n_splits=5, shuffle=True, random_state=SEMENTE).split(X, y))
    n_treino, n_teste = len(folds[0][0]), len(folds[0][1])

    print("Comitê (5 sementes)...")
    comite = comite_por_dobra(X, y, folds)
    print("Rede única, versão anterior e corrigida (9 ordens)...")
    modelos = [
        ("Chutar que ninguém evade", sklearn_por_dobra(DummyClassifier(strategy="most_frequent"), X, y, folds)),
        ("Regressão logística", sklearn_por_dobra(LogisticRegression(), X, y, folds)),
        ("Árvore de decisão (profundidade 3)",
         sklearn_por_dobra(DecisionTreeClassifier(max_depth=3, random_state=0), X, y, folds)),
        ("Random forest", sklearn_por_dobra(
            RandomForestClassifier(n_estimators=300, min_samples_leaf=5, random_state=0), X, y, folds)),
        ("Regra: frequência < 75%", [por_dobra(y, (X[:, 0] < 0.75).astype(int), folds)]),
        ("Regra: frequência < 70% ou nota < 4,5",
         [por_dobra(y, ((X[:, 0] < 0.70) | (X[:, 1] < 0.45)).astype(int), folds)]),
        ("ARTMAP-Fuzzy, versão original (1 rede)", rede_unica_por_dobra(
            X, y, folds, aprender_antes_do_map_field=True, predicao_versao_anterior=True)),
        ("ARTMAP-Fuzzy corrigida (1 rede)", rede_unica_por_dobra(X, y, folds)),
    ]

    def resumo(execucoes, indice):  # indice 0 = acurácia, 1 = recall
        matriz = np.array([e[indice] for e in execucoes])  # execuções x dobras
        return matriz.mean(), matriz.std(), matriz.mean(axis=0)

    acc_c, dp_c, dobras_acc_c = resumo(comite, 0)
    rec_c, _, dobras_rec_c = resumo(comite, 1)

    linhas = []
    for nome, execucoes in modelos:
        acc, dp, dobras_acc = resumo(execucoes, 0)
        rec, _, dobras_rec = resumo(execucoes, 1)
        t_acc, p_acc = teste_t_corrigido(dobras_acc_c - dobras_acc, n_treino, n_teste)
        t_rec, p_rec = teste_t_corrigido(dobras_rec_c - dobras_rec, n_treino, n_teste)
        linhas.append((nome, len(execucoes), acc, dp, acc_c - acc, t_acc, p_acc, rec, rec_c - rec, t_rec, p_rec))

    def p_fmt(p):
        return "< 0,001" if p < 0.001 else num(p, 3)

    md = [
        "# Desvio entre dobras e teste t corrigido (Tabela 6)",
        "",
        f"Gerado por `comparacao_estatistica.py` em {datetime.now():%d/%m/%Y %H:%M}. Base sintética de {len(y)} "
        f"alunos, validação cruzada estratificada de 5 dobras (`random_state={SEMENTE}`): {n_treino} alunos de "
        f"treino e {n_teste} de teste por dobra.",
        "",
        "**Desvio entre dobras:** desvio-padrão da acurácia nas dobras de teste (populacional, como em "
        "`treinar_modelo.py`). Rede única: 9 ordens x 5 dobras; comitê: 5 sementes x 5 dobras; demais: 5 dobras.",
        "",
        "**Teste t corrigido** (Nadeau; Bengio, 2003): diferença pareada por dobra entre o comitê e o modelo "
        "(média das execuções em cada dobra), t = média / raiz((1/5 + "
        f"{n_teste}/{n_treino}) x variância), 4 graus de liberdade, p bicaudal. Diferença positiva = o comitê "
        "foi melhor.",
        "",
        f"Comitê de 7 redes: acurácia {num(100 * acc_c)}% (desvio entre dobras {num(100 * dp_c)} p.p.), "
        f"recall {num(100 * rec_c)}%.",
        "",
        "## Acurácia",
        "",
        "| Modelo | Execuções | Acurácia | Desvio entre dobras (p.p.) | Comitê − modelo (p.p.) | t | p |",
        "|---|---|---|---|---|---|---|",
    ]
    for nome, n, acc, dp, dif, t, p, *_ in linhas:
        md.append(f"| {nome} | {n} | {num(100 * acc)}% | {num(100 * dp)} | {num(100 * dif, 1)} | {num(t, 2)} | "
                  f"{p_fmt(p)} |")
    md += [
        f"| **Comitê de 7 redes (sistema)** | {len(comite)} | {num(100 * acc_c)}% | {num(100 * dp_c)} | — | — | — |",
        "",
        "## Recall (classe evadiu)",
        "",
        "Recall médio das dobras: pode diferir em 0,1 p.p. do recall da Tabela 6, que é calculado sobre todas as "
        "previsões fora da dobra de uma vez.",
        "",
        "| Modelo | Recall | Comitê − modelo (p.p.) | t | p |",
        "|---|---|---|---|---|",
    ]
    for nome, _n, *_resto in linhas:
        rec, dif, t, p = _resto[5:9]
        md.append(f"| {nome} | {num(100 * rec)}% | {num(100 * dif)} | {num(t, 2)} | {p_fmt(p)} |")
    md += [
        "",
        "Com apenas 5 dobras (4 graus de liberdade) o teste tem pouco poder: p ≥ 0,05 significa que a diferença "
        "não pode ser distinguida da variação entre dobras, não que os modelos sejam iguais.",
        "",
    ]
    ARQUIVO_SAIDA.write_text("\n".join(md), encoding="utf-8")
    print(f"Relatório salvo em {ARQUIVO_SAIDA}")


if __name__ == "__main__":
    main()
