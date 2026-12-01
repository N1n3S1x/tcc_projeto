# Desvio entre dobras e teste t corrigido (Tabela 6)

Gerado por `comparacao_estatistica.py` em 01/12/2026 14:29. Base sintética de 1500 alunos, validação cruzada estratificada de 5 dobras (`random_state=42`): 1200 alunos de treino e 300 de teste por dobra.

**Desvio entre dobras:** desvio-padrão da acurácia nas dobras de teste (populacional, como em `treinar_modelo.py`). Rede única: 9 ordens x 5 dobras; comitê: 5 sementes x 5 dobras; demais: 5 dobras.

**Teste t corrigido** (Nadeau; Bengio, 2003): diferença pareada por dobra entre o comitê e o modelo (média das execuções em cada dobra), t = média / raiz((1/5 + 300/1200) x variância), 4 graus de liberdade, p bicaudal. Diferença positiva = o comitê foi melhor.

Comitê de 7 redes: acurácia 86,7% (desvio entre dobras 2,0 p.p.), recall 82,3%.

## Acurácia

| Modelo | Execuções | Acurácia | Desvio entre dobras (p.p.) | Comitê − modelo (p.p.) | t | p |
|---|---|---|---|---|---|---|
| Chutar que ninguém evade | 1 | 58,5% | 0,2 | 28,3 | 22,20 | < 0,001 |
| Regressão logística | 1 | 88,0% | 1,9 | -1,3 | -2,13 | 0,100 |
| Árvore de decisão (profundidade 3) | 1 | 88,5% | 1,1 | -1,8 | -1,37 | 0,242 |
| Random forest | 1 | 87,5% | 1,6 | -0,8 | -2,66 | 0,056 |
| Regra: frequência < 75% | 1 | 85,7% | 1,1 | 1,0 | 0,88 | 0,427 |
| Regra: frequência < 70% ou nota < 4,5 | 1 | 87,2% | 2,7 | -0,5 | -0,54 | 0,620 |
| ARTMAP-Fuzzy, versão original (1 rede) | 9 | 79,4% | 12,4 | 7,3 | 2,65 | 0,057 |
| ARTMAP-Fuzzy corrigida (1 rede) | 9 | 85,4% | 2,1 | 1,4 | 3,06 | 0,038 |
| **Comitê de 7 redes (sistema)** | 5 | 86,7% | 2,0 | — | — | — |

## Recall (classe evadiu)

Recall médio das dobras: pode diferir em 0,1 p.p. do recall da Tabela 6, que é calculado sobre todas as previsões fora da dobra de uma vez.

| Modelo | Recall | Comitê − modelo (p.p.) | t | p |
|---|---|---|---|---|
| Chutar que ninguém evade | 0,0% | 82,3 | 39,99 | < 0,001 |
| Regressão logística | 83,6% | -1,4 | -0,69 | 0,527 |
| Árvore de decisão (profundidade 3) | 75,9% | 6,3 | 10,87 | < 0,001 |
| Random forest | 81,1% | 1,2 | 1,35 | 0,248 |
| Regra: frequência < 75% | 82,2% | 0,1 | 0,05 | 0,965 |
| Regra: frequência < 70% ou nota < 4,5 | 90,1% | -7,8 | -3,19 | 0,033 |
| ARTMAP-Fuzzy, versão original (1 rede) | 72,7% | 9,6 | 1,90 | 0,130 |
| ARTMAP-Fuzzy corrigida (1 rede) | 83,5% | -1,2 | -1,16 | 0,309 |

Com apenas 5 dobras (4 graus de liberdade) o teste tem pouco poder: p ≥ 0,05 significa que a diferença não pode ser distinguida da variação entre dobras, não que os modelos sejam iguais.
