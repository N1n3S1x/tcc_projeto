# Sistema de Apoio à Decisão para Predição de Evasão Escolar

Trabalho de Conclusão de Curso: sistema escolar (aluno, professor, secretaria, coordenação e direção) que usa
um modelo **Fuzzy ARTMAP** para estimar o risco de evasão de cada aluno e mostrar à equipe pedagógica **quem
precisa de atenção e por quê**. A IA apoia a decisão; quem decide e age é a escola.

## Arquitetura

```mermaid
flowchart LR
    App["App Flutter (web)<br/>Firebase Hosting"] -- lê/grava dados escolares --> FS[("Cloud Firestore")]
    App -- "pede cálculo (token Firebase)" --> API["API de IA (FastAPI)<br/>Render — pasta ia/"]
    API -- "lê o aluno e grava risco,<br/>explicação e histórico (Admin SDK)" --> FS
```

| Camada | Tecnologia | Onde |
|---|---|---|
| Interface | Flutter (web) | `lib/` |
| Banco de dados | Cloud Firestore + regras de segurança | `firestore.rules`, `testes_regras/` |
| Modelo e API | Python, NumPy, FastAPI | `ia/` |
| Hospedagem | Firebase Hosting (app) e Render (API) | `firebase.json` |

### Como o risco é calculado

1. **Secretaria** matricula o aluno (a faixa de renda familiar é opcional).
2. **Professor** lança notas e faz a chamada. O app atualiza a média geral e os contadores de frequência e pede
   à API o recálculo do risco dos alunos afetados.
3. **API** lê o documento do aluno, converte os dados para a escala do modelo (`ia/preprocessamento.py` — único
   lugar onde isso acontece) e calcula o score com um comitê de 7 redes Fuzzy ARTMAP. Grava o nível de risco, os
   fatores de atenção, o perfil aprendido que justifica o resultado e uma entrada de histórico (auditoria).
4. **Direção/coordenação** veem a lista de alunos ordenada por risco, com o motivo de cada caso. Quando um aluno
   evade ou conclui, a situação registrada vira um desfecho conhecido e o modelo aprende o caso na hora
   (aprendizado incremental, uma propriedade do ARTMAP).
5. **Gestão** registra na ficha do aluno o que foi feito (contato com a família, encaminhamento...) e o resultado.
   A ficha também mostra o histórico de risco, as ocorrências e os dados pessoais.

Regras que evitam erros silenciosos:
- Falta de dados ou falha da API resultam em **"Não calculado"**, nunca em "baixo risco".
- Só desfechos conhecidos entram no treino: *Evadido* = 1, *Concluído* = 0. Aluno ativo e **transferido** ficam
  de fora (transferência não é evasão). Quem tem **intervenção registrada** também fica de fora, tenha concluído
  ou evadido (ver Limitações).
- Os campos de risco são gravados **somente pela API**; as regras do Firestore impedem que o app os altere.

## O modelo

- **Fuzzy ARTMAP** (Carpenter et al., 1992) implementado do zero em `ia/fuzzy_artmap.py`.
- **Comitê de 7 redes** treinadas em ordens diferentes: o score de risco é a fração de redes que preveem evasão
  (Baixo < 1/3 ≤ Médio < 2/3 ≤ Alto). Isso reduz a dependência da ordem de treino, típica do ARTMAP.
- **Explicação:** cada categoria do ARTMAP é um hiper-retângulo; o sistema mostra a faixa de frequência, média e
  renda do perfil aprendido que levou à decisão, além de fatores objetivos (ex.: frequência abaixo dos 75% da LDB).
- A primeira versão tinha **dois desvios** do algoritmo publicado (aprendizado antes da confirmação no map field e
  vigilância residual na predição). Ambos foram corrigidos; o efeito de cada um está em
  [`ia/resultados/avaliacao.md`](ia/resultados/avaliacao.md).

### Resultados (validação cruzada estratificada, 5 dobras)

| Base | Modelo | Acurácia | Recall (evadiu) |
|---|---|---|---|
| Sintética (1.500 alunos) | Fuzzy ARTMAP — versão anterior | 79,4% ± 5,0 | 72,7% |
| Sintética | **Comitê de 7 redes (produção)** | **86,7% ± 0,5** | **82,2%** |
| Sintética | Regressão logística | 88,0% | 83,6% |
| Sintética | *Teto teórico da base (erro de Bayes)* | *88,4%* | — |
| Pública, alunos reais — 3 atributos análogos | Comitê de 7 redes | 76,3% | **71,6%** |
| Pública — 3 atributos análogos | Regressão logística | 80,7% | 57,8% |
| Pública — 26 atributos | Comitê de 7 redes | 84,5% | 79,9% |
| Pública — 26 atributos | Regressão logística | 91,3% | 84,5% |

Relatórios completos e figuras: [`ia/resultados/`](ia/resultados/).

### Limitações (discutidas na monografia)

- A base de treino é **sintética**, gerada por regras (`ia/gerar_dados_ficticios.py`); a acurácia mede o quanto o
  modelo redescobre essas regras. Por isso o método também foi avaliado numa base pública com alunos reais
  (*Predict Students' Dropout and Academic Success*, UCI, CC BY 4.0, https://doi.org/10.24432/C5MC89), que é de
  ensino superior em Portugal e tem outras variáveis.
- A renda como variável pode reforçar desigualdades: ela é coletada em faixa, é opcional e aparece como
  "contexto", não como causa. O erro do modelo deve ser acompanhado por faixa de renda.
- Quando a escola intervém, o desfecho pode ter sido mudado pela intervenção, e o modelo estima o risco *sem* a
  ação da escola. Por isso alunos com intervenção registrada ficam fora do treino, qualquer que seja o desfecho:
  excluir só quem permaneceu deixaria no treino apenas os casos em que a intervenção não funcionou, e o modelo
  superestimaria o risco desse perfil. Isso só funciona se a escola registrar as intervenções no app.

## Estrutura

```
lib/                      app Flutter
  api/api_ia.dart         cliente da API de IA
  service/                modelos, acesso ao Firestore, regras de risco e perfis
  telas/                  telas por perfil (usuarioProfessor/frequencia_view.dart = chamada,
                          usuarioDiretoria/painel_risco_alunos.dart = painel de risco,
                          usuarioDiretoria/ficha_aluno.dart = ficha e intervenções,
                          usuarioDiretoria/calendario_view.dart = calendário,
                          usuarioScretaria/acessos_view.dart = contas de alunos e professores)
ia/                       modelo e API (ver ia/README.md)
firestore.rules           regras de segurança
testes_regras/            testes das regras no emulador do Firestore
test/                     testes do app
.github/workflows/        os três conjuntos de testes, a cada push
```

## Como rodar

**App:** `flutter pub get` e `flutter run -d chrome`. Para usar a API local:
`flutter run -d chrome --dart-define=API_IA_URL=http://127.0.0.1:8000`.

**API e modelo:** ver [`ia/README.md`](ia/README.md).

**Testes:**

```bash
flutter analyze && flutter test                          # app
cd ia && python -m unittest discover -s tests            # modelo e API
cd testes_regras && npm install && npm test              # regras do Firestore (precisa de Java)
```

O GitHub Actions roda os três a cada push (`.github/workflows/testes.yml`).

## Publicação

1. **API (Render):** o serviço publica a pasta `ia/` deste repositório. Configuração: Root Directory `ia`;
   Build `pip install -r requirements.txt`; Start `uvicorn api:app --host 0.0.0.0 --port $PORT`; variáveis
   `FIREBASE_CREDENTIALS_JSON` (JSON da conta de serviço) e `PYTHON_VERSION=3.13.4` (o Render só lê
   `.python-version` na raiz do repositório). Opcionais: `ORIGENS_PERMITIDAS` (CORS) e
   `EXIGIR_AUTENTICACAO=false` (só para testes locais). Um push que altera arquivos de `ia/` gera deploy da
   API; mudanças só no app não geram. Para não publicar uma versão com teste falhando, use em Settings a opção
   Auto-Deploy **After CI Checks Pass**.
2. **Perfis:** `cd ia && python criar_usuarios_teste.py --sincronizar-perfis` grava o perfil de cada usuário como
   *custom claim* (os usuários precisam sair e entrar de novo). Para as contas de teste e alunos de
   demonstração: `python criar_usuarios_teste.py --alunos-demo 40`.
3. **Regras e índices:** rode os testes das regras e depois `firebase deploy --only firestore` (publica
   `firestore.rules` e `firestore.indexes.json`; os índices levam alguns minutos para ficar prontos, e até lá o
   painel avisa que o índice está sendo criado). Atenção: `firebase deploy` sem `--only` publica tudo.
4. **App:** `flutter build web` e `firebase deploy --only hosting`. Android: `flutter build apk` (Android 6.0+,
   API 23, exigência dos plugins do Firebase). Windows: `flutter build windows`. Os cartões de teste do login só
   aparecem em `flutter run`: as versões geradas com `flutter build` não os têm.
5. **Dados pessoais (uma vez, depois dos passos 1 a 4):** `cd ia && python migrar_dados_privados.py` mostra o que
   mudaria; com `--aplicar`, move CPF, renda e contatos para `alunos/{id}/privado/dados`.
6. **Uma vez, depois da migração:** no painel da diretoria, clique em **Recalcular riscos**. Isso grava o
   resultado, o campo de busca e o resumo por turma dos alunos cadastrados antes desta versão e tira a renda dos
   textos de fatores e perfil, que os professores leem.

## Escalabilidade

Nenhuma tela baixa a coleção inteira de alunos, então o tempo de resposta não depende do tamanho da escola:

- **Painel de risco:** 50 alunos por vez, ordenados por risco no próprio Firestore (índices em
  `firestore.indexes.json`), e só as linhas visíveis são montadas. Tabela no desktop/web, cartões no celular.
  Medido com 3.000 alunos: abre em 0,1 s (antes, 7,7 s) e cada passo de rolagem leva 33 ms (antes, 268 ms).
- **Indicadores:** contagens com `count()` (cerca de 1 leitura por 1.000 alunos) e um resumo por turma
  calculado pela API. A média por agregação não existe no Firestore do Windows desktop, por isso é feita no
  servidor.
- **API:** grava o risco só quando o resultado muda e registra no histórico só as mudanças de nível, em lotes.
  O recálculo da escola inteira roda em segundo plano, com progresso no painel. No emulador, 3.000 alunos levam
  3,9 s na primeira vez e 2,0 s depois, sem nenhuma gravação; uma turma de 40 leva 0,28 s.
- **Limites conhecidos:** o modelo e o estado das tarefas ficam na memória de uma instância da API (o plano
  gratuito do Render tem uma só); o sistema atende uma escola (não há campo de escola para uma rede inteira).

## Segurança e LGPD

- Todo acesso exige login; cada perfil acessa só o que precisa (regras testadas em `testes_regras/`).
- Ninguém altera o próprio perfil de acesso; perfis de equipe são definidos pela direção ou pelo Admin SDK.
- Contas de aluno e professor são criadas pela secretaria ou pela direção, por meio da API. Quem cria
  a conta escolhe: gerar um link para a pessoa definir a própria senha ou digitar uma senha inicial provisória, que o
  app obriga a trocar no primeiro login. Só contas novas aceitam senha inicial, e o link só é gerado para contas de
  aluno e professor.
- Dados de crianças e adolescentes (LGPD, art. 14): a renda é pedida em faixa e é opcional, e a tela do aluno
  não exibe o rótulo de risco (evita estigmatizar). CPF, nascimento, responsável, renda e contatos ficam em
  `alunos/{id}/privado/dados`, que só a gestão e o próprio aluno leem; os professores leem só o documento
  principal, e as regras impedem que esses dados voltem para ele.
- O risco é apoio à decisão, com histórico de cada predição (quem pediu, dados de entrada e versão do modelo),
  o que permite a revisão humana de decisões automatizadas (LGPD, art. 20).
- O login vale só enquanto o app está aberto (`lib/service/sessao.dart`): na web fica guardado só na aba e, no
  Windows e no Android, a sessão anterior é apagada na abertura seguinte.
- Os cartões de "Preenchimento rápido (Teste)" do login só existem em `flutter run`. As contas de teste
  (`criar_usuarios_teste.py`) continuam valendo no Firebase e devem ser removidas antes de usar dados reais.
