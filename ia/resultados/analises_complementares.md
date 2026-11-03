# Análises complementares (parecer do orientador)

Gerado por `analises_complementares.py` em 21/10/2026 10:34. Modelo publicado: `20261013-1836-e0dbfb`. Mesmas dobras e sementes de `avaliacao.md`.

## 1. Base sintética e dobras

**1500 alunos**, semente 42 (`gerar_dados_ficticios.py`). Evadiram **623 (41,5%)**; não evadiram 877. Cada aluno é sorteado em um perfil; frequência e nota vêm de uma distribuição uniforme na faixa do perfil (2 casas decimais), a renda é sorteada entre as opções do perfil e o desfecho é sorteado com a probabilidade do perfil.

| Perfil | Peso | Frequência | Nota média | Faixas de renda | P(evadir) |
|---|---|---|---|---|---|
| excelente | 40% | 75% a 100% | 7,0 a 10,0 | média, alta | 0% |
| vulneravel | 30% | 30% a 70% | 2,0 a 6,0 | baixa, média | 100% |
| mediano | 20% | 65% a 85% | 5,0 a 7,5 | baixa, média, alta | 30% |
| anomalia | 10% | 80% a 100% | 1,0 a 4,0 | baixa | 50% |

Como parte dos desfechos é sorteada, nenhum modelo passa de **88,4%** de acurácia nesta base (erro de Bayes).

| Faixa de renda | Alunos | Evadiram | % evadiu |
|---|---|---|---|
| baixa | 472 | 320 | 67,8% |
| média | 624 | 275 | 44,1% |
| alta | 404 | 28 | 6,9% |

**Dobras** (validação cruzada estratificada, 5 dobras, `random_state=42`): dobra 1: 300 alunos (125 evadiram); dobra 2: 300 alunos (125 evadiram); dobra 3: 300 alunos (125 evadiram); dobra 4: 300 alunos (124 evadiram); dobra 5: 300 alunos (124 evadiram). Em cada rodada, 4 dobras (1.200 alunos) treinam e 1 dobra (300) testa.

**Lacuna do gerador:** alunos com frequência ≥ 85% e nota ≥ 8,0 por faixa de renda — baixa: 0, média: 119, alta: 128. O perfil "excelente" só sorteia renda média ou alta, então a base não tem nenhum aluno de renda baixa com bom desempenho.

## 2. Métricas completas do comitê de 7 redes

Classe positiva: **evadiu**. Problema **binário**: cada rede prevê evadiu/não evadiu; o comitê prevê "evade" quando pelo menos 4 das 7 redes votam assim (score ≥ 0,5). O score de risco é a fração de votos e só define a faixa exibida: Baixo < 0,33 ≤ Médio < 0,67 ≤ Alto. As métricas são da classe positiva (não há média macro/micro).

| Métrica | Média ± desvio entre 5 sementes | Média ± desvio entre 25 dobras | Por dobra (semente 42) |
|---|---|---|---|
| Acurácia | 86,7% ± 0,5 | 86,7% ± 2,0 | 84,7% · 88,7% · 87,3% · 89,0% · 89,0% |
| Precisão | 85,3% ± 1,2 | 85,4% ± 3,3 | 82,1% · 88,9% · 89,2% · 85,8% · 91,0% |
| Recall (evadiu) | 82,2% ± 0,7 | 82,3% ± 3,2 | 80,8% · 83,2% · 79,2% · 87,9% · 81,5% |
| Especificidade | 89,9% ± 1,0 | 89,9% ± 2,6 | 87,4% · 92,6% · 93,1% · 89,8% · 94,3% |
| F1 | 83,7% ± 0,6 | 83,7% ± 2,4 | 81,5% · 86,0% · 83,9% · 86,9% · 86,0% |

Matriz de confusão (semente 42): VP = 514, FN = 109, FP = 75, VN = 802. As sementes mudam só a ordem em que cada rede vê os alunos de treino; as dobras são as mesmas.

**Faixa de risco × desfecho real** (semente 42, previsões fora da dobra):

| Faixa | Votos para "evade" | Alunos | Evadiram | % evadiu |
|---|---|---|---|---|
| Baixo | 0 a 2 | 817 | 82 | 10,0% |
| Médio | 3 ou 4 | 157 | 55 | 35,0% |
| Alto | 5 a 7 | 526 | 486 | 92,4% |

## 3. Ablação das variáveis

Comitê de 7 redes retreinado sem cada variável (mesmas dobras; média de 5 sementes). A queda de acurácia ao retirar uma variável mede o quanto o modelo depende dela.

| Configuração | Acurácia | Δ vs. completo | Recall | Especificidade | F1 |
|---|---|---|---|---|---|
| Completo (frequência, nota, renda) | 86,7% ± 0,5 | — | 82,2% | 89,9% | 0,837 |
| Sem frequência | 83,1% ± 0,7 | -3,6 p.p. | 80,9% | 84,7% | 0,799 |
| Sem nota média | 84,7% ± 0,6 | -2,0 p.p. | 79,6% | 88,4% | 0,812 |
| Sem faixa de renda | 86,0% ± 0,4 | -0,7 p.p. | 82,8% | 88,3% | 0,831 |
| Só frequência | 84,5% ± 0,7 | -2,2 p.p. | 75,2% | 91,1% | 0,801 |
| Só nota média | 82,8% ± 0,6 | -3,9 p.p. | 80,5% | 84,5% | 0,796 |
| Só faixa de renda | 66,1% ± 0,8 | -20,6 p.p. | 53,7% | 75,0% | 0,568 |

## 4. Erro por faixa de renda (viés)

Previsões fora da dobra do comitê (semente 42), separadas pela faixa de renda do aluno.

| Renda | Alunos | % evadiu (real) | Acurácia | Recall | Taxa de falso positivo | Precisão | % marcado Alto |
|---|---|---|---|---|---|---|---|
| baixa | 472 | 67,8% | 77,5% | 80,0% | 27,6% | 85,9% | 54,9% |
| média | 624 | 44,1% | 92,9% | 90,5% | 5,2% | 93,3% | 40,4% |
| alta | 404 | 6,9% | 91,6% | 32,1% | 4,0% | 37,5% | 3,7% |

**Efeito isolado da renda:** os mesmos alunos de teste pontuados de novo trocando só a faixa de renda (frequência e nota iguais). "Bons alunos" = frequência ≥ 85% e nota ≥ 8,0.

| Renda atribuída | % previsto "evade" (todos) | % previsto "evade" (bons alunos) | Score médio (bons alunos) |
|---|---|---|---|
| baixa | 43,6% | 10,1% | 0,28 |
| média | 43,0% | 0,0% | 0,00 |
| alta | 31,9% | 0,0% | 0,00 |

**Exemplos da Tabela da seção 6.3, calculados pelo modelo publicado:**

| Aluno | Frequência | Nota | Renda | Score | Faixa |
|---|---|---|---|---|---|
| A | 95% | 8,5 | alta | 0,00 | Baixo |
| B | 88% | 4,2 | média | 0,00 | Baixo |
| C | 60% | 5,0 | baixa | 1,00 | Alto |
| D | 98% | 9,0 | baixa | 0,57 | Médio |
| D com renda média | 98% | 9,0 | média | 0,00 | Baixo |
| D com renda alta | 98% | 9,0 | alta | 0,00 | Baixo |

Leitura: com frequência e nota iguais, a renda baixa aumenta o risco de alunos de bom desempenho porque o gerador nunca criou esse perfil (seção 1). O viés vem da base, não do algoritmo, e precisa constar nas limitações e na discussão ética.

## 5. Regras simples (sem aprendizado)

Aplicadas à base inteira (não há treino, então não há vazamento).

| Regra | Acurácia | Precisão | Recall | Especificidade | F1 |
|---|---|---|---|---|---|
| Frequência < 75% (sugerida no parecer) | 85,7% | 83,3% | 82,2% | 88,3% | 0,827 |
| Frequência < 75% ou nota < 5,0 (LDB + recuperação) | 85,1% | 76,1% | 93,6% | 79,1% | 0,839 |
| Frequência < 70% ou nota < 4,5 (de avaliacao.md) | 87,2% | 81,2% | 90,0% | 85,2% | 0,854 |

## 6. Latência

| O que foi medido | Mediana (ms) | Percentil 95 (ms) |
|---|---|---|
| Cálculo do risco de 1 aluno (modelo em memória, com explicação) | 0,44 | 0,45 |
| Requisição `POST /prever-evasao` na API local (sem rede e sem banco) | 2,90 | 3,14 |
| `GET /` no Render — 1ª requisição (pode incluir o serviço "acordando") | 212 | — |
| `GET /` no Render — 10 requisições seguintes | 186 | 238 |

Treino completo do comitê (7 redes, 1500 alunos): 0,3 s.

O tempo percebido no app inclui ainda a rede até o Render e a leitura e gravação no Firestore. No plano gratuito, o Render desliga o serviço sem uso e a primeira requisição demora mais.
