# Modelo e API de IA

| Arquivo | O que faz |
|---|---|
| `fuzzy_artmap.py` | Fuzzy ARTMAP (rede única) e comitê de redes, com serialização em JSON |
| `preprocessamento.py` | Normalização e regras de negócio (faixas de renda, rótulos de desfecho, perfis) |
| `servico_risco.py` | Calcula o risco de um aluno, explica o resultado e aprende novos casos |
| `aplicacao.py` / `api.py` | API FastAPI (autenticação, perfis, rotas) e ponto de entrada do Render |
| `repositorio.py` | Acesso ao Firestore pelo Admin SDK |
| `contas.py` | Contas de acesso no Firebase Authentication |
| `migrar_dados_privados.py` | Move CPF, renda e contatos dos alunos para `alunos/{id}/privado/dados` (só grava com `--aplicar`) |
| `gerar_dados_ficticios.py` | Gera a base sintética `dados/dados_alunos_tcc.csv` e calcula o teto teórico |
| `treinar_modelo.py` | Avalia os modelos, gera `resultados/` e o modelo publicado `modelo/modelo_fuzzy_artmap.json` |
| `validar_base_publica.py` | Avalia o método numa base pública com alunos reais (UCI) |
| `vies_renda_sementes.py` | Erro por faixa de renda nas 5 sementes e efeito do limiar de alerta (`resultados/vies_renda_sementes.md`) |
| `validar_base_ufrn.py` | Avalia o método com alunos reais brasileiros (dados abertos da UFRN), com frequência, nota e renda |
| `criar_usuarios_teste.py` | Contas de teste, alunos de demonstração, remoção dos alunos de turmas que não existem mais e sincronização de perfis (custom claims) |

## Comandos (dentro desta pasta)

```bash
pip install -r requirements-dev.txt     # requirements.txt tem só o necessário para a API
python treinar_modelo.py                # avaliação + figuras + modelo de produção
python validar_base_publica.py          # baixa a base da UCI na 1ª execução
python validar_base_ufrn.py             # baixa cerca de 1 GB da UFRN na 1ª execução (fica em dados/publicos/, fora do git); --producao avalia também o modelo no ar (só leitura)
python -m unittest discover -s tests    # testes
uvicorn api:app --reload                # API local; documentação em http://127.0.0.1:8000/docs
```

A API procura a chave da conta de serviço em `FIREBASE_CREDENTIALS_JSON` ou em `chave_firebase.json` (esta pasta,
fora do git). Para testar sem login: `EXIGIR_AUTENTICACAO=false uvicorn api:app --reload`.

## Rotas

| Rota | Quem pode | O que faz |
|---|---|---|
| `GET /` | todos | status (o app usa para "acordar" o Render) |
| `POST /prever-evasao` | equipe | simulação com valores informados (não grava) |
| `POST /alunos/{id}/risco` | equipe | calcula e grava o risco de um aluno |
| `POST /alunos/risco/recalcular` | equipe | recalcula uma lista de alunos ou uma turma (após chamada e notas) |
| `POST /alunos/risco/recalcular-todos` | gestão | recalcula a escola inteira em segundo plano |
| `GET /alunos/risco/recalcular-todos` | gestão | progresso do recálculo geral |
| `POST /alunos/{id}/desfecho` | gestão | situação mudou: aprende o desfecho e atualiza o risco |
| `GET /modelo` | gestão | versão, métricas e estado do re-treino |
| `POST /modelo/retreinar` | direção | re-treino completo; só publica se recall e F1 ≥ 70% |
| `POST /contas/aluno/{id}` | direção, secretaria | dá acesso a um aluno matriculado (UID da conta = id do documento) e devolve o link de senha |
| `POST /contas/professor` | direção, secretaria | cria a conta e o cadastro do professor e devolve o link de senha |
| `POST /contas/professor/{uid}` | direção, secretaria | dá acesso a um professor que já está na lista, sem mexer nas turmas (UID da conta = id do documento) |
| `POST /contas/{uid}/link-senha` | direção, secretaria | novo link, só para contas de aluno e professor |

Todas as rotas que calculam risco gravam só o que mudou, em lotes, registram no histórico só as mudanças de
nível e atualizam `estatisticas_turmas` (alunos ativos e média de cada turma, usados pela visão geral do app).
A API lê dos alunos apenas os campos de que precisa: da subcoleção `privado` só a renda (CPF e contatos ficam de
fora). A renda não entra nos textos gravados no documento do aluno, que os professores leem, e a resposta de
`POST /alunos/{id}/risco` para professor não traz a entrada do cálculo.

A API não guarda senhas. Quem dá o acesso escolhe entre gerar um link, para a pessoa definir a própria senha, e digitar
uma senha inicial (só na criação da conta), que é repassada ao Firebase e fica marcada como provisória: o app obriga a
troca no primeiro login. E-mail já cadastrado é recusado em vez de reaproveitado: qualquer pessoa pode
criar uma conta no Firebase com o e-mail de outra, e ela herdaria o perfil de professor.

O modelo publicado fica no Firestore (`modelos_ia/atual`, com backup em `modelos_ia/anterior`), porque o disco do
Render é apagado a cada reinício.
