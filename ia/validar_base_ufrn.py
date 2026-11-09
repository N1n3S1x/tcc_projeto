"""Valida o MÉTODO (comitê Fuzzy ARTMAP) com alunos reais de uma universidade BRASILEIRA.

Base: Portal de Dados Abertos da UFRN (https://dados.ufrn.br), conjuntos "Matrículas em
Componentes", "Turmas", "Componentes Curriculares", "Situações de Discentes" e "Dados
Sócio-Econômicos de Discentes", ligados pelo código mascarado do aluno. Ao contrário da
UCI 697 (validar_base_publica.py), aqui as variáveis têm o mesmo sentido e a mesma
escala do TCC: frequência (%), média final (0 a 10) e renda em reais (vira faixa).

Rótulo: o histórico de situações é um registro de alterações e quase nunca grava o
cancelamento (de 1,5% a 4,1% dos alunos, contra mais de 52% no total oficial). Por isso:
concluiu = última situação FORMADO/CONCLUÍDO; desconhecido = FORMANDO ou com matrícula
desde 2024; evadiu = todos os demais. O relatório confere essa regra com os totais
oficiais do arquivo "Discentes", do qual só são lidas colunas sem dado pessoal.

Uso: python validar_base_ufrn.py [--producao]   (baixa cerca de 1 GB na 1ª execução; guarda só o necessário)
"""

from __future__ import annotations

import argparse
import json
import re
import urllib.request
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd

from fuzzy_artmap import ComiteFuzzyARTMAP
from preprocessamento import FAIXAS_RENDA, LIMITES_FAIXA_SM
from treinar_modelo import ARQUIVO_MODELO, metricas, pct, resumir, tabela_markdown
from validar_base_publica import SEMENTE, avaliar

PASTA = Path(__file__).resolve().parent
CACHE = PASTA / "dados" / "publicos" / "ufrn"
RELATORIO = PASTA / "resultados" / "validacao_base_ufrn.md"
API = "https://dados.ufrn.br/api/3/action/package_show?id="

# Ingressantes de 2015 a 2017: mais de 9 anos depois, quase todos já têm desfecho, e o
# 1º período (de onde saem os atributos) é anterior à pandemia.
COORTES = [(ano, periodo) for ano in (2015, 2016, 2017) for periodo in (1, 2)]
ANOS_COORTE = sorted({ano for ano, _ in COORTES})
PERIODOS_RECENTES = [(ano, periodo) for ano in (2024, 2025, 2026) for periodo in (1, 2)]

# Decretos 8.381/2014, 8.618/2015 e 8.948/2016 (a renda é convertida pelo valor do ano).
SALARIO_MINIMO_ANO = {2015: 788.00, 2016: 880.00, 2017: 937.00}

SITUACOES_CONCLUIU = {"FORMADO", "CONCLUÍDO"}
# Só entram disciplinas com resultado e chamada: ATIVIDADE (estágio, TCC) não tem faltas.
TIPOS_COM_FREQUENCIA = {"DISCIPLINA", "MÓDULO"}
RESULTADOS_FINAIS = {
    "APROVADO", "APROVADO POR NOTA", "REPROVADO", "REPROVADO POR NOTA", "REPROVADO POR FALTAS",
    "REPROVADO POR MÉDIA E POR FALTAS", "REPROVADO POR NOTA E FALTA",
}


# ---------------------------------------------------------------------------
# Regras (sem acesso à rede: cobertas por tests/test_validar_base_ufrn.py)
# ---------------------------------------------------------------------------
def _numero(coluna: pd.Series) -> pd.Series:
    """Os arquivos usam vírgula decimal ('6,7')."""
    return pd.to_numeric(coluna.str.replace(",", ".", regex=False), errors="coerce")


def situacao_final(situacoes: pd.DataFrame) -> pd.DataFrame:
    """Última situação registrada de cada aluno (uma linha por id_discente)."""
    data = pd.to_datetime(situacoes["data_alteracao_situacao"].str.slice(0, 19), format="%Y/%m/%d %H:%M:%S", errors="coerce")
    ordenadas = situacoes.assign(data=data).sort_values("data", kind="stable")
    return ordenadas.groupby("id_discente").tail(1).drop(columns="data").reset_index(drop=True)


def rotular(finais: pd.DataFrame, com_matricula_recente: set) -> pd.Series:
    """1 = evadiu, 0 = concluiu, NaN = desfecho desconhecido (mesmo princípio do sistema)."""
    concluiu = finais["situacao"].isin(SITUACOES_CONCLUIU)
    desconhecido = finais["situacao"].eq("ATIVO - FORMANDO") | finais["id_discente"].isin(com_matricula_recente)
    rotulo = pd.Series(1.0, index=finais.index)
    rotulo[desconhecido] = np.nan
    rotulo[concluiu] = 0.0  # quem se formou tem desfecho, mesmo com matrícula recente
    return rotulo


def componentes_validos(matriculas: pd.DataFrame, turmas: pd.DataFrame, componentes: pd.DataFrame) -> pd.DataFrame:
    """Disciplinas presenciais com resultado final, com nota, faltas e carga horária."""
    m = matriculas[matriculas["descricao"].isin(RESULTADOS_FINAIS)]
    m = m.merge(turmas, on="id_turma").merge(componentes, left_on="id_componente_curricular", right_on="id_componente")
    m = m[(m["distancia"] != "true") & m["tipo_componente"].isin(TIPOS_COM_FREQUENCIA)]
    return pd.DataFrame({
        "discente": m["discente"],
        "descricao": m["descricao"],
        "nota": _numero(m["media_final"]),
        "faltas": _numero(m["numero_total_faltas"]),
        "ch": _numero(m["ch_total"]),
    })


def indicadores_do_periodo(validos: pd.DataFrame) -> pd.DataFrame:
    """Nota média (0 a 10) e frequência (0 a 1) de cada aluno no período."""
    com_chamada = validos[validos["faltas"].notna() & validos["ch"].notna()]
    soma = com_chamada.groupby("discente")[["faltas", "ch"]].sum()
    saida = pd.DataFrame({
        "nota": validos.groupby("discente")["nota"].mean(),
        "frequencia": (1 - soma["faltas"] / soma["ch"]).clip(0, 1),
    })
    return saida.dropna()


def faixa_de_renda(renda: pd.Series, ano: int) -> pd.Series:
    """Mesmos limites do sistema (até 2 SM, de 2 a 5 SM, acima de 5 SM), com o SM do ano."""
    salarios = _numero(renda) / SALARIO_MINIMO_ANO[ano]
    faixa = pd.Series(FAIXAS_RENDA["alta"], index=renda.index)
    faixa[salarios <= LIMITES_FAIXA_SM[1]] = FAIXAS_RENDA["media"]
    faixa[salarios <= LIMITES_FAIXA_SM[0]] = FAIXAS_RENDA["baixa"]
    return faixa.where(salarios.notna())


# ---------------------------------------------------------------------------
# Download: cada arquivo vira um .csv.gz só com as colunas usadas
# ---------------------------------------------------------------------------
def _recursos(pacote: str) -> list[dict]:
    with urllib.request.urlopen(API + pacote, timeout=120) as resposta:
        return [r for r in json.load(resposta)["result"]["resources"] if not r["url"].lower().endswith(".pdf")]


def _urls_por_periodo(pacote: str) -> dict[tuple[int, int], str]:
    urls = {}
    for recurso in _recursos(pacote):
        achado = re.search(r"(\d{4})\.(\d)", recurso["name"])
        if achado:
            urls[int(achado[1]), int(achado[2])] = recurso["url"]
    return urls


def _ler_url(url: str, colunas: list[str]) -> pd.DataFrame:
    return pd.read_csv(url, sep=";", dtype=str, usecols=colunas, encoding="utf-8", on_bad_lines="skip")


def _em_cache(nome: str, gerar) -> pd.DataFrame:
    arquivo = CACHE / f"{nome}.csv.gz"
    if not arquivo.exists():
        print(f"  baixando {nome} ...", flush=True)
        CACHE.mkdir(parents=True, exist_ok=True)
        gerar().to_csv(arquivo, index=False)
    return pd.read_csv(arquivo, dtype=str)


def _situacoes() -> pd.DataFrame:
    colunas = ["id_discente", "ano_ingresso", "periodo_ingresso", "nivel_ensino", "situacao", "data_alteracao_situacao"]
    anos = {str(ano) for ano in ANOS_COORTE}
    partes = []
    for recurso in _recursos("situacoes-de-discentes"):
        parte = _ler_url(recurso["url"], colunas)
        partes.append(parte[parte["nivel_ensino"].eq("GRADUAÇÃO") & parte["ano_ingresso"].isin(anos)])
    return pd.concat(partes, ignore_index=True)


def _matriculas(url: str) -> pd.DataFrame:
    colunas = ["id_turma", "discente", "media_final", "numero_total_faltas", "descricao"]
    # Uma linha por unidade avaliativa; média e total de faltas se repetem em todas elas.
    return _ler_url(url, colunas).groupby(["id_turma", "discente"], as_index=False).last()


def _componentes() -> pd.DataFrame:
    colunas = ["id_componente", "tipo_componente", "ch_total"]
    partes = [_ler_url(r["url"], colunas) for r in _recursos("componentes-curriculares")]
    return pd.concat(partes, ignore_index=True).drop_duplicates("id_componente")


def _matricula_recente(urls: dict) -> pd.DataFrame:
    partes = [_ler_url(urls[p], ["discente"]) for p in PERIODOS_RECENTES if p in urls]
    return pd.concat(partes, ignore_index=True).drop_duplicates()


def _totais_oficiais() -> pd.DataFrame:
    """O arquivo "Discentes" tem nome e matrícula: lê só 3 colunas e guarda só contagens."""
    partes = []
    for recurso in _recursos("discentes"):
        achado = re.search(r"Ingressantes em (\d{4})", recurso["name"])
        if achado and int(achado[1]) in ANOS_COORTE:
            partes.append(_ler_url(recurso["url"], ["ano_ingresso", "status", "nivel_ensino"]))
    alunos = pd.concat(partes, ignore_index=True)
    alunos = alunos[alunos["nivel_ensino"].eq("GRADUAÇÃO")]
    return alunos.groupby(["ano_ingresso", "status"]).size().rename("alunos").reset_index()


# ---------------------------------------------------------------------------
# Montagem da base
# ---------------------------------------------------------------------------
def montar_base() -> tuple[pd.DataFrame, dict]:
    urls_matriculas = _urls_por_periodo("matriculas-componentes")
    urls_turmas = _urls_por_periodo("turmas")
    urls_socio = _urls_por_periodo("dados-socio-economicos-de-discentes")

    finais = situacao_final(_em_cache("situacoes", _situacoes))
    recentes = _em_cache("matricula_recente", lambda: _matricula_recente(urls_matriculas))
    finais["rotulo"] = rotular(finais, set(recentes["discente"]))
    componentes = _em_cache("componentes", _componentes)

    partes, reprovados_por_falta, aprovados, faltas_lancadas = [], [], [], []
    for ano, periodo in COORTES:
        sufixo = f"{ano}_{periodo}"
        matriculas = _em_cache(f"matriculas_{sufixo}", lambda: _matriculas(urls_matriculas[ano, periodo]))
        turmas = _em_cache(f"turmas_{sufixo}", lambda: _ler_url(
            urls_turmas[ano, periodo], ["id_turma", "id_componente_curricular", "distancia"]))
        socio = _em_cache(f"socio_{sufixo}", lambda: _ler_url(urls_socio[ano, periodo], ["id_discente", "renda"]))

        validos = componentes_validos(matriculas, turmas, componentes)
        por_falta = validos[validos["descricao"].str.contains("FALTA") & validos["faltas"].notna()]
        reprovados_por_falta.append(1 - por_falta["faltas"] / por_falta["ch"])
        aprovou = validos[validos["descricao"].isin({"APROVADO", "APROVADO POR NOTA"}) & validos["faltas"].notna()]
        aprovados.append(1 - aprovou["faltas"] / aprovou["ch"])
        faltas_lancadas.append(validos["faltas"].dropna())

        # Só a renda declarada no período de ingresso: aparecer num questionário posterior
        # já indicaria que o aluno continuou no curso.
        renda = socio.dropna(subset="renda").groupby("id_discente")["renda"].last()
        turma = finais[finais["ano_ingresso"].eq(str(ano)) & finais["periodo_ingresso"].eq(str(periodo))]
        turma = turma.join(indicadores_do_periodo(validos), on="id_discente")
        turma["renda"] = faixa_de_renda(turma["id_discente"].map(renda), ano)
        partes.append(turma)

    todos = pd.concat(partes, ignore_index=True)
    com_rotulo = todos[todos["rotulo"].notna()]
    base = com_rotulo.dropna(subset=["nota", "frequencia"])
    freq_por_falta, freq_aprovados = pd.concat(reprovados_por_falta), pd.concat(aprovados)
    sem_atributos = com_rotulo[com_rotulo["nota"].isna()]

    oficiais = _em_cache("discentes_totais", _totais_oficiais)
    oficiais["alunos"] = oficiais["alunos"].astype(int)
    conferencia = []
    for ano in ANOS_COORTE:
        de_ano = todos[todos["ano_ingresso"].eq(str(ano))]
        contagem = oficiais[oficiais["ano_ingresso"].eq(str(ano))].set_index("status")["alunos"]
        concluiu_oficial = int(contagem.get("CONCLUÍDO", 0) + contagem.get("FORMADO", 0))
        cancelou_oficial = int(contagem.get("CANCELADO", 0))
        conferencia.append({
            "ano": ano,
            "alunos_oficial": int(contagem.sum()),
            "alunos_historico": len(de_ano),
            "concluiu_oficial": concluiu_oficial,
            "concluiu_regra": int(de_ano["rotulo"].eq(0).sum()),
            "evasao_oficial": cancelou_oficial / (cancelou_oficial + concluiu_oficial),
            "evasao_regra": float(de_ano["rotulo"].mean()),
            "so_cancelado": float(de_ano["situacao"].eq("CANCELADO").mean()),
            "sem_desfecho_oficial": float(1 - (cancelou_oficial + concluiu_oficial) / contagem.sum()),
            "sem_desfecho_regra": float(de_ano["rotulo"].isna().mean()),
        })

    resumo = {
        "ingressantes": len(todos),
        "desconhecido": int(todos["rotulo"].isna().sum()),
        "sem_atributos": len(sem_atributos),
        "evasao_sem_atributos": float(sem_atributos["rotulo"].mean()),
        "conferencia": conferencia,
        "faltas_abaixo_75": float((freq_por_falta < 0.75).mean()),
        "n_por_falta": len(freq_por_falta),
        "aprovados_acima_75": float((freq_aprovados >= 0.75).mean()),
        "n_aprovados": len(freq_aprovados),
        "sem_faltas": float(pd.concat(faltas_lancadas).eq(0).mean()),
    }
    return base, resumo


def aplicar_modelo(nome: str, dados: dict, X: np.ndarray, y: np.ndarray) -> tuple[dict, np.ndarray]:
    """Aplica um modelo salvo, sem re-treino: devolve a linha da tabela e as previsões."""
    score = ComiteFuzzyARTMAP.de_dict(dados["modelo"]).score_lote(X)
    previsto = (score >= 0.5).astype(int)
    return resumir(nome, [metricas(y, previsto, score)], f"versão {dados['metadados']['versao']}, sem re-treino"), previsto


def ler_modelo_em_producao() -> dict:
    """Só leitura de modelos_ia/atual; precisa da chave da conta de serviço."""
    from repositorio import conectar_firestore

    repositorio = conectar_firestore()
    dados = repositorio.carregar_modelo() if repositorio else None
    if not dados:
        raise SystemExit("Não foi possível ler o modelo em produção no Firestore.")
    return dados


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--producao", action="store_true", help="avalia também o modelo em produção (só leitura no Firestore)")
    producao = parser.parse_args().producao

    base, resumo = montar_base()
    # Sorteia a ordem: a 1ª rede do comitê treina na ordem dos dados, que viria por ingresso.
    base = base.sample(frac=1, random_state=SEMENTE).reset_index(drop=True)
    y = base["rotulo"].astype(int).to_numpy()
    dois = np.column_stack([base["frequencia"], base["nota"] / 10])

    com_renda = base["renda"].notna().to_numpy()
    y_renda = y[com_renda]
    tres = np.column_stack([base["frequencia"], base["nota"] / 10, base["renda"]])[com_renda]
    faixas = base.loc[com_renda, "renda"]
    print(f"{len(y)} alunos ({y.mean():.1%} evadiram); {com_renda.sum()} com renda ({y_renda.mean():.1%} evadiram).", flush=True)

    print("Avaliando 3 atributos...", flush=True)
    com_tres = avaliar(tres, y_renda, escalar=False)
    print("Avaliando o mesmo grupo sem a renda...", flush=True)
    sem_renda = avaliar(tres[:, :2], y_renda, escalar=False)

    modelo = json.loads(ARQUIVO_MODELO.read_text(encoding="utf-8"))
    repositorio, previsto_arquivo = aplicar_modelo("Comitê do repositório (treinado na base sintética)", modelo, tres, y_renda)
    com_tres.append(repositorio)
    nota_producao = ""
    if producao:
        dados = ler_modelo_em_producao()
        casos = dados["metadados"].get("casos_incrementais", 0)
        linha, previsto = aplicar_modelo(f"Comitê em produção (base sintética + {casos} caso(s) aprendido(s))", dados, tres, y_renda)
        com_tres.append(linha)
        mudou = previsto != previsto_arquivo
        nota_producao = (
            f" O comitê em produção, lido do Firestore em {datetime.now():%d/%m/%Y}, foi treinado em {dados['metadados']['treinado_em'][:10]} e "
            f"aprendeu {casos} caso(s) depois disso (última atualização em {dados['metadados']['atualizado_em'][:10]}). A previsão dele difere da do "
            f"comitê do repositório para {mudou.sum()} dos {len(y_renda)} alunos ({pct(mudou.mean())}): ele sinaliza {pct(previsto.mean())} dos alunos, "
            f"contra {pct(previsto_arquivo.mean())} do comitê do repositório."
        )

    print("Avaliando todos os alunos, com 2 atributos...", flush=True)
    todos_dois = avaliar(dois, y, escalar=False)

    conferencia = resumo["conferencia"]
    a_mais = [c["alunos_historico"] / c["alunos_oficial"] - 1 for c in conferencia]
    acima = [pct(c["evasao_regra"] - c["evasao_oficial"]).rstrip("%") for c in conferencia]
    linhas_conferencia = "\n".join(
        f"| {c['ano']} | {c['alunos_oficial']} | {c['alunos_historico']} | {c['concluiu_oficial']} | {c['concluiu_regra']} "
        f"| {pct(c['evasao_oficial'])} | {pct(c['evasao_regra'])} "
        f"| {pct(c['so_cancelado'])} | {pct(c['sem_desfecho_oficial'])} | {pct(c['sem_desfecho_regra'])} |"
        for c in conferencia
    )
    RELATORIO.parent.mkdir(exist_ok=True)
    RELATORIO.write_text(
        f"""# Validação do método com alunos reais da UFRN

Gerado por `validar_base_ufrn.py` em {datetime.now():%d/%m/%Y %H:%M}.

**Base:** UNIVERSIDADE FEDERAL DO RIO GRANDE DO NORTE. *Portal de Dados Abertos*, conjuntos Matrículas em
Componentes, Turmas, Componentes Curriculares, Situações de Discentes e Dados Sócio-Econômicos de Discentes
(licença aberta informada pelo portal). https://dados.ufrn.br. Os alunos são identificados por um código
mascarado, publicado pela própria UFRN. Nenhum dado individual foi gravado no repositório.

**Quem entra:** {resumo['ingressantes']} ingressantes de **graduação** de {ANOS_COORTE[0]} a {ANOS_COORTE[-1]}. Saíram
{resumo['desconhecido']} sem desfecho conhecido e {resumo['sem_atributos']} sem disciplina presencial com resultado no
1º período ({pct(resumo['evasao_sem_atributos'])} destes evadiram). Sobraram **{len(y)} alunos**, com {pct(y.mean())} de evasão.
Validação cruzada estratificada, 5 dobras, `random_state={SEMENTE}`.

> A base **não** é do mesmo contexto do sistema (educação básica): são alunos de graduação. Ela serve para avaliar
> o *método* com dados reais brasileiros e compará-lo com outros modelos, não para treinar o modelo usado na escola.

## 1. Atributos e rótulo

Os atributos vêm só do **1º período** do aluno; o desfecho vem anos depois, o que evita vazamento de informação.

- **Frequência:** 1 − (faltas / carga horária) nas disciplinas presenciais. Conferência com o limite de 75%:
  {pct(resumo['faltas_abaixo_75'])} das {resumo['n_por_falta']} reprovações por falta ficam abaixo dele e {pct(resumo['aprovados_acima_75'])} das
  {resumo['n_aprovados']} aprovações ficam acima.
- **Nota:** média das médias finais (0 a 10).
- **Renda:** valor declarado no questionário do período de ingresso, convertido nas faixas do sistema pelo
  salário mínimo do ano. O dicionário a descreve como "renda do discente", sem dizer se é familiar.
- **Evadiu / concluiu:** concluiu = última situação FORMADO ou CONCLUÍDO. Desconhecido = FORMANDO ou com matrícula
  desde {PERIODOS_RECENTES[0][0]}. Evadiu = os demais.

O histórico de situações quase nunca registra o cancelamento, então usar só `CANCELADO` esconderia a maior parte
da evasão. A regra acima foi conferida com os totais oficiais do arquivo Discentes (só contagens):

| Ingresso | Alunos (oficial) | Alunos (histórico) | Concluíram (oficial) | Concluíram (regra) | Evasão (oficial) | Evasão (regra) | Só `CANCELADO` | Sem desfecho (oficial) | Sem desfecho (regra) |
|---|---|---|---|---|---|---|---|---|---|
{linhas_conferencia}

Os concluintes quase coincidem, mas a evasão da regra fica {' / '.join(acima)} p.p. **acima** da oficial. O histórico tem de
{pct(min(a_mais), 0)} a {pct(max(a_mais), 0)} mais alunos que o arquivo oficial, e todo aluno que não se formou conta como evasão. Os dados públicos
não permitem saber quem são esses alunos a mais, porque os dois arquivos não têm um código em comum.

## 2. Os 3 atributos do TCC (frequência, nota e renda)

Só os **{com_renda.sum()} alunos** com renda declarada no ingresso ({pct(com_renda.mean())} da base), dos quais {pct(y_renda.mean())} evadiram
(entre os sem renda declarada: {pct(y[~com_renda].mean())}). Faixas: {pct(faixas.eq(0).mean())} baixa, {pct(faixas.eq(0.5).mean())} média e
{pct(faixas.eq(1).mean())} alta.

{tabela_markdown(com_tres)}

O comitê do repositório foi treinado só com a base sintética e não recebeu nenhum ajuste a estes dados.{nota_producao}

## 3. O mesmo grupo, sem a renda

{tabela_markdown(sem_renda)}

## 4. Todos os {len(y)} alunos, só com frequência e nota

{tabela_markdown(todos_dois)}

## Limitações

- **Graduação, não educação básica:** idade, regras de avaliação e motivos de evasão podem ser outros.
- **Evasão de curso:** a regra não separa desistência de troca de curso ou transferência, porque o código do aluno
  muda a cada vínculo. O sistema trata transferência como "fora do treino"; aqui ela conta como evasão.
- **Renda:** só quem respondeu ao questionário no ingresso, com valores autodeclarados e alguns erros de digitação
  (valores absurdos caem na faixa alta). O grupo com renda pode não representar todos os alunos.
- **Rótulo:** alguns alunos a mais do histórico (ver a seção 1) podem ter ficado na base, com rótulo de evasão indevido.
- **Faltas:** {pct(resumo['sem_faltas'])} dos registros têm zero faltas. Não dá para saber quantos são falta não lançada; se forem muitos,
  a frequência real é menor que a calculada.
- **Técnico fora:** o histórico de situações não registra as conclusões desse nível (2015: 13 contra 1.841 oficiais).
""",
        encoding="utf-8",
    )
    for titulo, linhas in (("3 atributos", com_tres), ("mesmo grupo sem renda", sem_renda), ("todos, 2 atributos", todos_dois)):
        print(f"--- {titulo} ---")
        for l in linhas:
            print(f"  {l['modelo']:<48} acc {pct(l['acuracia']):>6}  recall {pct(l['recall']):>6}  F1 {l['f1']:.3f}  AUC {l['auc'] if l['auc'] is None else round(l['auc'], 3)}")
    print(f"Relatório: {RELATORIO}")


if __name__ == "__main__":
    main()
