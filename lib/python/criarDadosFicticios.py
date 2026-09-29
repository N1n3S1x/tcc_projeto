#Gerar DADOS

import numpy as np
import pandas as pd
import random

# Fixando a semente para que os dados sejam os mesmos toda vez que rodar
np.random.seed(42)
random.seed(42)

qtd_alunos = 1500
dados = []

for _ in range(qtd_alunos):
    # Sorteamos um "perfil" de aluno para gerar dados lógicos
    perfil = random.choices(
        ['excelente', 'vulneravel', 'mediano', 'anomalia'],
        weights=[0.4, 0.3, 0.2, 0.1] # 40% excelentes, 30% vulneráveis, etc.
    )[0]

    if perfil == 'excelente':
        frequencia = round(np.random.uniform(0.75, 1.0), 2)
        nota = round(np.random.uniform(0.70, 1.0), 2)
        renda = random.choice([0.5, 1.0]) # Renda Média ou Alta
        evasao = 0.0 # Não evadiu

    elif perfil == 'vulneravel':
        frequencia = round(np.random.uniform(0.30, 0.70), 2)
        nota = round(np.random.uniform(0.20, 0.60), 2)
        renda = random.choice([0.0, 0.5]) # Baixa ou Média renda
        evasao = 1.0 # Evadiu

    elif perfil == 'mediano':
        frequencia = round(np.random.uniform(0.65, 0.85), 2)
        nota = round(np.random.uniform(0.50, 0.75), 2)
        renda = random.choice([0.0, 0.5, 1.0])
        # Alunos medianos ficam na corda bamba. Chance de 30% de evadir.
        evasao = np.random.choice([0.0, 1.0], p=[0.7, 0.3])

    else: # Anomalia (Para forçar o aprendizado da IA)
        # Ex: Frequencia excelente, mas nota péssima e baixa renda
        frequencia = round(np.random.uniform(0.80, 1.0), 2)
        nota = round(np.random.uniform(0.10, 0.40), 2)
        renda = 0.0
        evasao = np.random.choice([0.0, 1.0], p=[0.5, 0.5])

    dados.append([frequencia, nota, renda, evasao])

# Transformando em Tabela e salvando em CSV
df_alunos = pd.DataFrame(dados, columns=['frequencia', 'nota_media', 'renda', 'evasao'])
df_alunos.to_csv('dados_alunos_tcc.csv', index=False)

print(f"Base com {qtd_alunos} alunos gerada com sucesso: 'dados_alunos_tcc.csv'")
print("\nResumo da Base de Dados:")
print(df_alunos['evasao'].value_counts().rename(index={0.0: 'Não Evadiu', 1.0: 'Evadiu'}))