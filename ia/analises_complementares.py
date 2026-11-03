"""Análises complementares pedidas no parecer do orientador (Cap. 6 da monografia).

Saídas: resultados/analises_complementares.md e resultados/analises_complementares.json
  1. Caracterização da base sintética e das dobras
  2. Métricas completas do comitê: especificidade, média ± desvio, níveis de risco × desfecho
  3. Ablação das variáveis (desempenho sem cada uma)
  4. Erro por faixa de renda e efeito isolado da renda (viés)
  5. Regras simples sugeridas no parecer
  6. Latência da inferência e da API local; com --producao, também do serviço no Render

Usa as mesmas dobras, sementes e o mesmo desvio-padrão (populacional) de treinar_modelo.py.

Uso: python analises_complementares.py [--producao]
"""

from __future__ import annotations

import argparse
import json
import statistics
import time
import urllib.request
from datetime import datetime
from pathlib import Path

import numpy as np
from sklearn.model_selection import StratifiedKFold

from fuzzy_artmap import ComiteFuzzyARTMAP
from gerar_dados_ficticios import PERFIS, teto_bayes
from servico_risco import LIMITES_NIVEL, ServicoRisco, carregar_base_csv, classificar, treinar_servico
from treinar_modelo import ARQUIVO_BASE, ARQUIVO_MODELO, N_REDES, PASTA_RESULTADOS, SEMENTE, SEMENTES_COMITE, pct

URL_PRODUCAO = "https://api-tcc-fuzzy-artmap.onrender.com/"
NOMES_VARIAVEIS = ("frequência", "nota média", "faixa de renda")
RENDAS = {"baixa": 0.0, "média": 0.5, "alta": 1.0}
ABLACAO = [
    ("Completo (frequência, nota, renda)", (0, 1, 2)),
    ("Sem frequência", (1, 2)),
    ("Sem nota média", (0, 2)),
    ("Sem faixa de renda", (0, 1)),
    ("Só frequência", (0,)),
    ("Só nota média", (1,)),
    ("Só faixa de renda", (2,)),
]


def num(valor: float, casas: int = 1) -> str:
    return f"{valor:.{casas}f}".replace(".", ",")


def media_desvio(valores, casas: int = 1, em_pct: bool = True) -> str:
    fator = 100 if em_pct else 1
    m, d = np.mean(valores) * fator, np.std(valores) * fator if len(valores) > 1 else 0.0
    return f"{num(m, casas)}{'%' if em_pct else ''} ± {num(d, casas)}"


def metricas_completas(y, previsto) -> dict:
    y, previsto = np.asarray(y), np.asarray(previsto)
    vp = int(np.sum((y == 1) & (previsto == 1)))
    fp = int(np.sum((y == 0) & (previsto == 1)))
    fn = int(np.sum((y == 1) & (previsto == 0)))
    vn = int(np.sum((y == 0) & (previsto == 0)))
    precisao = vp / (vp + fp) if vp + fp else 0.0
    recall = vp / (vp + fn) if vp + fn else 0.0
    return {
        "acuracia": (vp + vn) / len(y),
        "precisao": precisao,
        "recall": recall,
        "especificidade": vn / (vn + fp) if vn + fp else 0.0,
        "taxa_falso_positivo": fp / (fp + vn) if fp + vn else 0.0,
        "f1": 2 * precisao * recall / (precisao + recall) if precisao + recall else 0.0,
        "vp": vp, "fp": fp, "fn": fn, "vn": vn, "n": int(len(y)),
    }


def cv_comite(X, y, folds, semente: int, colunas=(0, 1, 2), contrafactual_renda: bool = False):
    """Score fora da dobra (fração de votos) do comitê treinado só com `colunas`.

    Com `contrafactual_renda`, também pontua os alunos de teste trocando apenas a
    faixa de renda (frequência e nota iguais), para isolar o efeito da renda.
    """
    Xc = X[:, list(colunas)]
    score = np.zeros(len(y))
    trocada = {nome: np.zeros(len(y)) for nome in RENDAS} if contrafactual_renda else None
    for treino, teste in folds:
        comite = ComiteFuzzyARTMAP(n_redes=N_REDES, semente=semente, n_entradas=len(colunas))
        comite.treinar(Xc[treino], y[treino])
        score[teste] = comite.score_lote(Xc[teste])
        if contrafactual_renda:
            for nome, valor in RENDAS.items():
                Xt = Xc[teste].copy()
                Xt[:, 2] = valor
                trocada[nome][teste] = comite.score_lote(Xt) # type: ignore
    return score, (score >= 0.5).astype(int), trocada


def tabela(cabecalho: list[str], linhas: list[list[str]]) -> str:
    saida = ["| " + " | ".join(cabecalho) + " |", "|" + "---|" * len(cabecalho)]
    saida += ["| " + " | ".join(linha) + " |" for linha in linhas]
    return "\n".join(saida)


# ---------------------------------------------------------------------------
# 1. Base e dobras
# ---------------------------------------------------------------------------
def analisar_base(X, y, folds) -> tuple[dict, str]:
    por_renda = []
    for nome, valor in RENDAS.items():
        grupo = np.isclose(X[:, 2], valor)
        por_renda.append({"faixa": nome, "n": int(grupo.sum()), "evadiram": int(y[grupo].sum())})
    bons = (X[:, 0] >= 0.85) & (X[:, 1] >= 0.80)
    bons_por_renda = {nome: int(np.sum(bons & np.isclose(X[:, 2], v))) for nome, v in RENDAS.items()}
    dobras = [{"n": len(teste), "evadiram": int(y[teste].sum())} for _, teste in folds]
    dados = {
        "n": int(len(y)), "evadiram": int(y.sum()), "teto_bayes": teto_bayes(),
        "por_renda": por_renda, "dobras": dobras, "bons_alunos_por_renda": bons_por_renda,
    }

    perfis = [
        [nome, pct(peso, 0), f"{pct(f[0], 0)} a {pct(f[1], 0)}", f"{num(n[0] * 10)} a {num(n[1] * 10)}",
         ", ".join({0.0: "baixa", 0.5: "média", 1.0: "alta"}[r] for r in rendas), pct(p, 0)]
        for nome, (peso, f, n, rendas, p) in PERFIS.items()
    ]
    md = [
        "## 1. Base sintética e dobras",
        "",
        f"**{dados['n']} alunos**, semente 42 (`gerar_dados_ficticios.py`). Evadiram **{dados['evadiram']} "
        f"({pct(y.mean())})**; não evadiram {dados['n'] - dados['evadiram']}. Cada aluno é sorteado em um perfil; "
        "frequência e nota vêm de uma distribuição uniforme na faixa do perfil (2 casas decimais), a renda é "
        "sorteada entre as opções do perfil e o desfecho é sorteado com a probabilidade do perfil.",
        "",
        tabela(["Perfil", "Peso", "Frequência", "Nota média", "Faixas de renda", "P(evadir)"], perfis),
        "",
        f"Como parte dos desfechos é sorteada, nenhum modelo passa de **{pct(dados['teto_bayes'])}** de acurácia "
        "nesta base (erro de Bayes).",
        "",
        tabela(["Faixa de renda", "Alunos", "Evadiram", "% evadiu"],
               [[r["faixa"], str(r["n"]), str(r["evadiram"]), pct(r["evadiram"] / r["n"])] for r in por_renda]),
        "",
        "**Dobras** (validação cruzada estratificada, 5 dobras, `random_state=42`): "
        + "; ".join(f"dobra {i + 1}: {d['n']} alunos ({d['evadiram']} evadiram)" for i, d in enumerate(dobras))
        + ". Em cada rodada, 4 dobras (1.200 alunos) treinam e 1 dobra (300) testa.",
        "",
        "**Lacuna do gerador:** alunos com frequência ≥ 85% e nota ≥ 8,0 por faixa de renda — "
        + ", ".join(f"{k}: {v}" for k, v in bons_por_renda.items())
        + ". O perfil \"excelente\" só sorteia renda média ou alta, então a base não tem nenhum aluno de renda "
        "baixa com bom desempenho.",
    ]
    return dados, "\n".join(md)


# ---------------------------------------------------------------------------
# 2. Métricas completas do comitê
# ---------------------------------------------------------------------------
def analisar_comite(X, y, folds) -> tuple[dict, str, dict]:
    por_semente, por_dobra, guardado = [], [], {}
    for semente in SEMENTES_COMITE:
        score, previsto, trocada = cv_comite(X, y, folds, semente, contrafactual_renda=(semente == SEMENTE))
        por_semente.append(metricas_completas(y, previsto))
        por_dobra += [metricas_completas(y[teste], previsto[teste]) for _, teste in folds]
        if semente == SEMENTE:
            guardado = {"score": score, "previsto": previsto, "trocada": trocada}
            dobras_42 = [metricas_completas(y[teste], previsto[teste]) for _, teste in folds]

    chaves = ("acuracia", "precisao", "recall", "especificidade", "f1")
    rotulos = ("Acurácia", "Precisão", "Recall (evadiu)", "Especificidade", "F1")
    linhas = [[r, media_desvio([m[c] for m in por_semente]), media_desvio([m[c] for m in por_dobra]),
               " · ".join(pct(m[c]) for m in dobras_42)] for c, r in zip(chaves, rotulos)]

    m42 = metricas_completas(y, guardado["previsto"])
    niveis = np.array([classificar(s) for s in guardado["score"]])
    linhas_nivel = []
    for nivel, votos in (("Baixo", "0 a 2"), ("Médio", "3 ou 4"), ("Alto", "5 a 7")):
        grupo = niveis == nivel
        linhas_nivel.append([nivel, votos, str(int(grupo.sum())), str(int(y[grupo].sum())),
                             pct(y[grupo].mean()) if grupo.any() else "—"])

    dados = {
        "por_semente": por_semente,
        "media_por_semente": {c: float(np.mean([m[c] for m in por_semente])) for c in chaves},
        "desvio_por_semente": {c: float(np.std([m[c] for m in por_semente])) for c in chaves},
        "media_por_dobra": {c: float(np.mean([m[c] for m in por_dobra])) for c in chaves},
        "desvio_por_dobra": {c: float(np.std([m[c] for m in por_dobra])) for c in chaves},
        "dobras_semente_42": dobras_42,
        "matriz_semente_42": {k: m42[k] for k in ("vp", "fp", "fn", "vn")},
        "niveis": [{"nivel": l[0], "votos": l[1], "alunos": int(l[2]), "evadiram": int(l[3])} for l in linhas_nivel],
    }
    md = [
        "## 2. Métricas completas do comitê de 7 redes",
        "",
        "Classe positiva: **evadiu**. Problema **binário**: cada rede prevê evadiu/não evadiu; o comitê prevê "
        "\"evade\" quando pelo menos 4 das 7 redes votam assim (score ≥ 0,5). O score de risco é a fração de votos "
        f"e só define a faixa exibida: Baixo < {num(LIMITES_NIVEL[0][0], 2)} ≤ Médio < "
        f"{num(LIMITES_NIVEL[1][0], 2)} ≤ Alto. As métricas são da classe positiva (não há média macro/micro).",
        "",
        tabela(["Métrica", f"Média ± desvio entre {len(SEMENTES_COMITE)} sementes",
                f"Média ± desvio entre {len(por_dobra)} dobras", "Por dobra (semente 42)"], linhas),
        "",
        f"Matriz de confusão (semente 42): VP = {m42['vp']}, FN = {m42['fn']}, FP = {m42['fp']}, VN = {m42['vn']}. "
        "As sementes mudam só a ordem em que cada rede vê os alunos de treino; as dobras são as mesmas.",
        "",
        "**Faixa de risco × desfecho real** (semente 42, previsões fora da dobra):",
        "",
        tabela(["Faixa", "Votos para \"evade\"", "Alunos", "Evadiram", "% evadiu"], linhas_nivel),
    ]
    return dados, "\n".join(md), guardado


# ---------------------------------------------------------------------------
# 3. Ablação
# ---------------------------------------------------------------------------
def analisar_ablacao(X, y, folds) -> tuple[list, str]:
    resultados = []
    for nome, colunas in ABLACAO:
        execucoes = [metricas_completas(y, cv_comite(X, y, folds, s, colunas)[1]) for s in SEMENTES_COMITE]
        resultados.append({
            "configuracao": nome, "colunas": [NOMES_VARIAVEIS[c] for c in colunas],
            **{c: float(np.mean([e[c] for e in execucoes])) for c in ("acuracia", "recall", "especificidade", "f1")},
            "desvio_acuracia": float(np.std([e["acuracia"] for e in execucoes])),
        })
        print(f"  {nome}: {pct(resultados[-1]['acuracia'])}")
    base = resultados[0]["acuracia"]
    linhas = [[r["configuracao"], f"{pct(r['acuracia'])} ± {num(r['desvio_acuracia'] * 100)}",
               "—" if i == 0 else f"{'+' if r['acuracia'] > base else ''}{num((r['acuracia'] - base) * 100)} p.p.",
               pct(r["recall"]), pct(r["especificidade"]), num(r["f1"], 3)]
              for i, r in enumerate(resultados)]
    md = [
        "## 3. Ablação das variáveis",
        "",
        f"Comitê de 7 redes retreinado sem cada variável (mesmas dobras; média de {len(SEMENTES_COMITE)} sementes). "
        "A queda de acurácia ao retirar uma variável mede o quanto o modelo depende dela.",
        "",
        tabela(["Configuração", "Acurácia", "Δ vs. completo", "Recall", "Especificidade", "F1"], linhas),
    ]
    return resultados, "\n".join(md)


# ---------------------------------------------------------------------------
# 4. Viés de renda
# ---------------------------------------------------------------------------
def analisar_renda(X, y, guardado, servico: ServicoRisco) -> tuple[dict, str]:
    previsto, score, trocada = guardado["previsto"], guardado["score"], guardado["trocada"]
    grupos, linhas = [], []
    for nome, valor in RENDAS.items():
        g = np.isclose(X[:, 2], valor)
        m = metricas_completas(y[g], previsto[g])
        alto = float(np.mean([classificar(s) == "Alto" for s in score[g]]))
        grupos.append({"faixa": nome, **m, "fracao_alto": alto})
        linhas.append([nome, str(m["n"]), pct(y[g].mean()), pct(m["acuracia"]), pct(m["recall"]),
                       pct(m["taxa_falso_positivo"]), pct(m["precisao"]), pct(alto)])

    bons = (X[:, 0] >= 0.85) & (X[:, 1] >= 0.80)
    efeito = {nome: {"todos": float(np.mean(trocada[nome] >= 0.5)), "bons_alunos": float(np.mean(trocada[nome][bons] >= 0.5)),
                     "bons_alunos_score": float(np.mean(trocada[nome][bons]))} for nome in RENDAS}
    linhas_efeito = [[nome, pct(e["todos"]), pct(e["bons_alunos"]), num(e["bons_alunos_score"], 2)]
                     for nome, e in efeito.items()]

    exemplos = [("A", 95, 8.5, "alta"), ("B", 88, 4.2, "media"), ("C", 60, 5.0, "baixa"), ("D", 98, 9.0, "baixa"),
                ("D com renda média", 98, 9.0, "media"), ("D com renda alta", 98, 9.0, "alta")]
    linhas_ex = []
    for nome, f, n, r in exemplos:
        res = servico.avaliar(f, n, r)
        linhas_ex.append([nome, f"{f}%", num(n), {"baixa": "baixa", "media": "média", "alta": "alta"}[r],
                          num(res.risco, 2), res.classificacao]) # type: ignore

    dados = {"por_faixa": grupos, "efeito_isolado": efeito,
             "exemplos_6_3": [{"aluno": l[0], "risco": l[4], "faixa": l[5]} for l in linhas_ex]}
    md = [
        "## 4. Erro por faixa de renda (viés)",
        "",
        "Previsões fora da dobra do comitê (semente 42), separadas pela faixa de renda do aluno.",
        "",
        tabela(["Renda", "Alunos", "% evadiu (real)", "Acurácia", "Recall", "Taxa de falso positivo", "Precisão",
                "% marcado Alto"], linhas),
        "",
        "**Efeito isolado da renda:** os mesmos alunos de teste pontuados de novo trocando só a faixa de renda "
        "(frequência e nota iguais). \"Bons alunos\" = frequência ≥ 85% e nota ≥ 8,0.",
        "",
        tabela(["Renda atribuída", "% previsto \"evade\" (todos)", "% previsto \"evade\" (bons alunos)",
                "Score médio (bons alunos)"], linhas_efeito),
        "",
        "**Exemplos da Tabela da seção 6.3, calculados pelo modelo publicado:**",
        "",
        tabela(["Aluno", "Frequência", "Nota", "Renda", "Score", "Faixa"], linhas_ex),
        "",
        "Leitura: com frequência e nota iguais, a renda baixa aumenta o risco de alunos de bom desempenho porque o "
        "gerador nunca criou esse perfil (seção 1). O viés vem da base, não do algoritmo, e precisa constar nas "
        "limitações e na discussão ética.",
    ]
    return dados, "\n".join(md)


# ---------------------------------------------------------------------------
# 5. Regras simples
# ---------------------------------------------------------------------------
def analisar_regras(X, y) -> tuple[list, str]:
    regras = [
        ("Frequência < 75% (sugerida no parecer)", X[:, 0] < 0.75),
        ("Frequência < 75% ou nota < 5,0 (LDB + recuperação)", (X[:, 0] < 0.75) | (X[:, 1] < 0.50)),
        ("Frequência < 70% ou nota < 4,5 (de avaliacao.md)", (X[:, 0] < 0.70) | (X[:, 1] < 0.45)),
    ]
    resultados = [{"regra": nome, **metricas_completas(y, cond.astype(int))} for nome, cond in regras]
    linhas = [[r["regra"], pct(r["acuracia"]), pct(r["precisao"]), pct(r["recall"]), pct(r["especificidade"]),
               num(r["f1"], 3)] for r in resultados]
    md = [
        "## 5. Regras simples (sem aprendizado)",
        "",
        "Aplicadas à base inteira (não há treino, então não há vazamento).",
        "",
        tabela(["Regra", "Acurácia", "Precisão", "Recall", "Especificidade", "F1"], linhas),
    ]
    return resultados, "\n".join(md)


# ---------------------------------------------------------------------------
# 6. Latência
# ---------------------------------------------------------------------------
def _cronometrar(funcao, repeticoes: int) -> list[float]:
    tempos = []
    for _ in range(repeticoes):
        inicio = time.perf_counter()
        funcao()
        tempos.append((time.perf_counter() - inicio) * 1000)
    return tempos


def _resumo_ms(tempos: list[float]) -> dict:
    ordenados = sorted(tempos)
    return {"mediana_ms": statistics.median(ordenados), "p95_ms": ordenados[int(0.95 * (len(ordenados) - 1))],
            "n": len(ordenados)}


def analisar_latencia(X, y, servico: ServicoRisco, producao: bool) -> tuple[dict, str]:
    from fastapi.testclient import TestClient

    from aplicacao import Configuracao, criar_app

    inferencia = _resumo_ms(_cronometrar(lambda: servico.avaliar(85, 7.5, "media"), 500))

    app = criar_app(servico=servico, config=Configuracao(exigir_autenticacao=False), conectar_banco=False)
    cliente = TestClient(app)
    corpo = {"frequencia": 85, "nota_media": 7.5, "faixa_renda": "media"}
    cliente.post("/prever-evasao", json=corpo)  # aquecimento
    http_local = _resumo_ms(_cronometrar(lambda: cliente.post("/prever-evasao", json=corpo), 200))

    inicio = time.perf_counter()
    treinar_servico(X, y, {"origem": "medição de tempo"})
    treino_s = time.perf_counter() - inicio

    dados = {"inferencia": inferencia, "http_local": http_local, "treino_completo_s": treino_s}
    linhas = [
        ["Cálculo do risco de 1 aluno (modelo em memória, com explicação)", num(inferencia["mediana_ms"], 2),
         num(inferencia["p95_ms"], 2)],
        ["Requisição `POST /prever-evasao` na API local (sem rede e sem banco)", num(http_local["mediana_ms"], 2),
         num(http_local["p95_ms"], 2)],
    ]
    if producao:
        def get():
            with urllib.request.urlopen(URL_PRODUCAO, timeout=180) as resposta:
                resposta.read()
        primeira = _cronometrar(get, 1)[0]
        quente = _resumo_ms(_cronometrar(get, 10))
        dados["producao"] = {"url": URL_PRODUCAO, "primeira_ms": primeira, "seguintes": quente,
                             "medido_em": datetime.now().isoformat(timespec="minutes")}
        linhas += [
            ["`GET /` no Render — 1ª requisição (pode incluir o serviço \"acordando\")", num(primeira, 0), "—"],
            ["`GET /` no Render — 10 requisições seguintes", num(quente["mediana_ms"], 0), num(quente["p95_ms"], 0)],
        ]
    md = [
        "## 6. Latência",
        "",
        tabela(["O que foi medido", "Mediana (ms)", "Percentil 95 (ms)"], linhas),
        "",
        f"Treino completo do comitê (7 redes, {len(y)} alunos): {num(treino_s)} s.",
        "",
        "O tempo percebido no app inclui ainda a rede até o Render e a leitura e gravação no Firestore. "
        "No plano gratuito, o Render desliga o serviço sem uso e a primeira requisição demora mais.",
    ]
    return dados, "\n".join(md)


def main() -> None:
    parser = argparse.ArgumentParser(description="Análises complementares pedidas no parecer.")
    parser.add_argument("--producao", action="store_true", help="mede também a latência da API publicada no Render")
    args = parser.parse_args()

    X, y = carregar_base_csv(ARQUIVO_BASE)
    folds = list(StratifiedKFold(n_splits=5, shuffle=True, random_state=SEMENTE).split(X, y))
    servico = ServicoRisco.carregar_arquivo(ARQUIVO_MODELO)

    print("1. Base e dobras...")
    base, md_base = analisar_base(X, y, folds)
    print("2. Comitê (5 sementes)...")
    comite, md_comite, guardado = analisar_comite(X, y, folds)
    print("3. Ablação...")
    ablacao, md_ablacao = analisar_ablacao(X, y, folds)
    print("4. Renda...")
    renda, md_renda = analisar_renda(X, y, guardado, servico)
    print("5. Regras simples...")
    regras, md_regras = analisar_regras(X, y)
    print("6. Latência...")
    latencia, md_latencia = analisar_latencia(X, y, servico, args.producao)

    PASTA_RESULTADOS.mkdir(exist_ok=True)
    resumo = {"gerado_em": datetime.now().isoformat(timespec="minutes"), "versao_modelo": servico.versao,
              "base": base, "comite": comite, "ablacao": ablacao, "renda": renda, "regras": regras,
              "latencia": latencia}
    (PASTA_RESULTADOS / "analises_complementares.json").write_text(
        json.dumps(resumo, ensure_ascii=False, indent=2), encoding="utf-8")
    cabecalho = (
        "# Análises complementares (parecer do orientador)\n\n"
        f"Gerado por `analises_complementares.py` em {datetime.now():%d/%m/%Y %H:%M}. Modelo publicado: "
        f"`{servico.versao}`. Mesmas dobras e sementes de `avaliacao.md`."
    )
    texto = "\n\n".join([cabecalho, md_base, md_comite, md_ablacao, md_renda, md_regras, md_latencia]) + "\n"
    (PASTA_RESULTADOS / "analises_complementares.md").write_text(texto, encoding="utf-8")
    print(f"Pronto: {PASTA_RESULTADOS / 'analises_complementares.md'}")


if __name__ == "__main__":
    main()
