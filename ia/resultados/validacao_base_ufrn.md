# Validação do método com alunos reais da UFRN

Gerado por `validar_base_ufrn.py` em 03/11/2026 17:57.

**Base:** UNIVERSIDADE FEDERAL DO RIO GRANDE DO NORTE. *Portal de Dados Abertos*, conjuntos Matrículas em
Componentes, Turmas, Componentes Curriculares, Situações de Discentes e Dados Sócio-Econômicos de Discentes
(licença aberta informada pelo portal). https://dados.ufrn.br. Os alunos são identificados por um código
mascarado, publicado pela própria UFRN. Nenhum dado individual foi gravado no repositório.

**Quem entra:** 28346 ingressantes de **graduação** de 2015 a 2017. Saíram
542 sem desfecho conhecido e 5464 sem disciplina presencial com resultado no
1º período (86,4% destes evadiram). Sobraram **22340 alunos**, com 50,5% de evasão.
Validação cruzada estratificada, 5 dobras, `random_state=42`.

> A base **não** é do mesmo contexto do sistema (educação básica): são alunos de graduação. Ela serve para avaliar
> o *método* com dados reais brasileiros e compará-lo com outros modelos, não para treinar o modelo usado na escola.

## 1. Atributos e rótulo

Os atributos vêm só do **1º período** do aluno; o desfecho vem anos depois, o que evita vazamento de informação.

- **Frequência:** 1 − (faltas / carga horária) nas disciplinas presenciais. Conferência com o limite de 75%:
  99,9% das 48592 reprovações por falta ficam abaixo dele e 95,4% das
  1010998 aprovações ficam acima.
- **Nota:** média das médias finais (0 a 10).
- **Renda:** valor declarado no questionário do período de ingresso, convertido nas faixas do sistema pelo
  salário mínimo do ano. O dicionário a descreve como "renda do discente", sem dizer se é familiar.
- **Evadiu / concluiu:** concluiu = última situação FORMADO ou CONCLUÍDO. Desconhecido = FORMANDO ou com matrícula
  desde 2024. Evadiu = os demais.

O histórico de situações quase nunca registra o cancelamento, então usar só `CANCELADO` esconderia a maior parte
da evasão. A regra acima foi conferida com os totais oficiais do arquivo Discentes (só contagens):

| Ingresso | Alunos (oficial) | Alunos (histórico) | Concluíram (oficial) | Concluíram (regra) | Evasão (oficial) | Evasão (regra) | Só `CANCELADO` | Sem desfecho (oficial) | Sem desfecho (regra) |
|---|---|---|---|---|---|---|---|---|---|
| 2015 | 7668 | 8275 | 3623 | 3616 | 52,3% | 56,0% | 4,1% | 1,0% | 0,7% |
| 2016 | 8234 | 9232 | 3828 | 3846 | 53,0% | 57,7% | 2,0% | 1,2% | 1,5% |
| 2017 | 9540 | 10839 | 4297 | 4350 | 54,1% | 58,6% | 1,5% | 1,9% | 3,1% |

Os concluintes quase coincidem, mas a evasão da regra fica 3,7 / 4,7 / 4,5 p.p. **acima** da oficial. O histórico tem de
8% a 14% mais alunos que o arquivo oficial, e todo aluno que não se formou conta como evasão. Os dados públicos
não permitem saber quem são esses alunos a mais, porque os dois arquivos não têm um código em comum.

## 2. Os 3 atributos do TCC (frequência, nota e renda)

Só os **5035 alunos** com renda declarada no ingresso (22,5% da base), dos quais 45,3% evadiram
(entre os sem renda declarada: 52,0%). Faixas: 50,5% baixa, 31,1% média e
18,3% alta.

| Modelo | Acurácia | Precisão | Recall (evadiu) | F1 | AUC | Observação |
|---|---|---|---|---|---|---|
| Chutar a classe mais comum | 54,7% | 0,0% | 0,0% | 0,000 | — |  |
| Regressão logística | 72,8% | 77,1% | 56,7% | 0,653 | 0,770 |  |
| Árvore de decisão (prof. 3) | 73,0% | 77,8% | 56,6% | 0,655 | 0,767 |  |
| Random Forest | 71,0% | 72,8% | 57,3% | 0,641 | 0,761 |  |
| **Comitê de 7 redes Fuzzy ARTMAP** | 64,9% | 61,5% | 60,2% | 0,608 | 0,692 | hiperparâmetros do TCC |
| **Comitê do repositório (treinado na base sintética)** | 62,9% | 67,1% | 35,5% | 0,464 | 0,646 | versão 20261013-1836-e0dbfb, sem re-treino |
| **Comitê em produção (base sintética + 1 caso(s) aprendido(s))** | 65,7% | 80,1% | 32,3% | 0,460 | 0,657 | versão 20261014-0420-f4f726, sem re-treino |

O comitê do repositório foi treinado só com a base sintética e não recebeu nenhum ajuste a estes dados. O comitê em produção, lido do Firestore em 03/11/2026, foi treinado em 2026-10-13 e aprendeu 1 caso(s) depois disso (última atualização em 2026-10-14). A previsão dele difere da do comitê do repositório para 292 dos 5035 alunos (5,8%): ele sinaliza 18,2% dos alunos, contra 24,0% do comitê do repositório.

## 3. O mesmo grupo, sem a renda

| Modelo | Acurácia | Precisão | Recall (evadiu) | F1 | AUC | Observação |
|---|---|---|---|---|---|---|
| Chutar a classe mais comum | 54,7% | 0,0% | 0,0% | 0,000 | — |  |
| Regressão logística | 72,9% | 77,1% | 56,9% | 0,655 | 0,769 |  |
| Árvore de decisão (prof. 3) | 73,0% | 77,8% | 56,6% | 0,655 | 0,767 |  |
| Random Forest | 71,7% | 73,6% | 58,6% | 0,653 | 0,758 |  |
| **Comitê de 7 redes Fuzzy ARTMAP** | 65,0% | 61,3% | 61,9% | 0,616 | 0,705 | hiperparâmetros do TCC |

## 4. Todos os 22340 alunos, só com frequência e nota

| Modelo | Acurácia | Precisão | Recall (evadiu) | F1 | AUC | Observação |
|---|---|---|---|---|---|---|
| Chutar a classe mais comum | 50,5% | 50,5% | 100,0% | 0,671 | — |  |
| Regressão logística | 71,8% | 77,8% | 61,6% | 0,688 | 0,779 |  |
| Árvore de decisão (prof. 3) | 71,2% | 85,4% | 51,7% | 0,644 | 0,772 |  |
| Random Forest | 70,4% | 74,1% | 63,6% | 0,684 | 0,774 |  |
| **Comitê de 7 redes Fuzzy ARTMAP** | 66,1% | 66,8% | 65,2% | 0,660 | 0,720 | hiperparâmetros do TCC |

## Limitações

- **Graduação, não educação básica:** idade, regras de avaliação e motivos de evasão podem ser outros.
- **Evasão de curso:** a regra não separa desistência de troca de curso ou transferência, porque o código do aluno
  muda a cada vínculo. O sistema trata transferência como "fora do treino"; aqui ela conta como evasão.
- **Renda:** só quem respondeu ao questionário no ingresso, com valores autodeclarados e alguns erros de digitação
  (valores absurdos caem na faixa alta). O grupo com renda pode não representar todos os alunos.
- **Rótulo:** alguns alunos a mais do histórico (ver a seção 1) podem ter ficado na base, com rótulo de evasão indevido.
- **Faltas:** 50,4% dos registros têm zero faltas. Não dá para saber quantos são falta não lançada; se forem muitos,
  a frequência real é menor que a calculada.
- **Técnico fora:** o histórico de situações não registra as conclusões desse nível (2015: 13 contra 1.841 oficiais).
