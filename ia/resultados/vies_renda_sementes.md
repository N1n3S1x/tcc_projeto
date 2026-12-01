# Erro por faixa de renda nas cinco sementes e limiar de alerta

Gerado por `vies_renda_sementes.py` em 01/12/2026 13:54. Base sintética de 1500 alunos, validação cruzada estratificada de 5 dobras (`random_state=42`), sementes [42, 43, 44, 45, 46]. Previsões fora da dobra. Taxa de falso positivo = alunos que não evadiram e receberam alerta ÷ alunos que não evadiram, dentro de cada faixa.

## 1. Erro por faixa de renda em cada semente (alerta com 4 de 7 votos)

| Semente | Falso positivo (baixa) | Falso positivo (média) | Falso positivo (alta) | Recall (baixa) | Recall (média) | Recall (alta) |
|---|---|---|---|---|---|---|
| 42 | 27,6% | 5,2% | 4,0% | 80,0% | 90,5% | 32,1% |
| 43 | 33,6% | 5,2% | 5,9% | 79,4% | 90,2% | 25,0% |
| 44 | 32,9% | 5,7% | 6,4% | 80,0% | 92,4% | 28,6% |
| 45 | 31,6% | 5,2% | 4,8% | 77,8% | 91,3% | 21,4% |
| 46 | 37,5% | 7,2% | 4,5% | 79,7% | 91,6% | 28,6% |
| **Média** | **32,6%** | **5,7%** | **5,1%** | **79,4%** | **91,2%** | **27,1%** |

A semente 42 (a da Tabela 10 e de `analises_complementares.md`) é a de menor taxa de falso positivo na renda baixa (27,6%); nas outras sementes ela vai de 31,6% a 37,5%.

## 2. Limiar de alerta, modelo sem a renda e regressão logística (média das execuções)

| Opção | Acurácia | Recall | Falso positivo (baixa) | Falso positivo (média) | Falso positivo (alta) |
|---|---|---|---|---|---|
| Comitê, alerta com 4 de 7 votos (atual) | 86,7% | 82,2% | 32,6% | 5,7% | 5,1% |
| Comitê, alerta com 5 de 7 votos (faixa Alto do painel) | 87,5% | 77,5% | 18,0% | 3,0% | 2,4% |
| Comitê, alerta com 6 de 7 votos | 87,9% | 74,1% | 7,4% | 1,4% | 1,0% |
| Comitê sem a renda, 4 de 7 votos | 86,0% | 82,8% | 40,9% | 6,5% | 4,7% |
| Comitê sem a renda, 5 de 7 votos | 87,1% | 77,4% | 22,0% | 3,3% | 2,2% |
| Regressão logística (probabilidade ≥ 0,5) | 88,0% | 83,6% | 44,1% | 2,9% | 0,3% |

Leitura: tirar a renda ou trocar de modelo não reduz o falso positivo na renda baixa; subir o limiar reduz, ao custo de recall. O painel já pinta de vermelho (Alto) só quem tem de 5 a 7 votos. O limiar de 4 votos é o usado nas métricas do trabalho; os outros foram calculados depois de conhecer os resultados e servem para discutir a troca entre recall e falsos positivos, não para escolher o limiar com estes mesmos dados.
