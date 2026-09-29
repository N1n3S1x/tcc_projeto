import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from sklearn.model_selection import train_test_split
from sklearn.metrics import confusion_matrix, classification_report, accuracy_score


class FuzzyART:
    def __init__(self, rho=0.85, alpha=0.001, beta=1.0):
        """
        Inicializa os parâmetros da rede Fuzzy ART.
        :param rho: Parâmetro de vigilância (0 a 1). Controla a similaridade necessária.
        :param alpha: Parâmetro de escolha (> 0). Evita divisão por zero.
        :param beta: Taxa de aprendizagem (0 a 1). 1.0 é o aprendizado rápido (fast learning).
        """
        self.rho = rho
        self.alpha = alpha
        self.beta = beta
        self.W = [] # Matriz para armazenar os pesos das categorias (nós F2)
        self.num_categorias = 0

    def _fuzzy_and(self, x, y):
        """Implementa o operador lógico Fuzzy AND (Mínimo)."""
        return np.minimum(x, y)

    def treinar_padrao(self, a):
        """
        Treina a rede com um único padrão de entrada.
        :param a: Vetor de entrada (deve estar normalizado entre 0 e 1).
        """
        # 1. Código Complemento (Camada F0)
        # Cria o vetor I juntando o vetor original 'a' e o seu complemento '1 - a'
        I = np.concatenate((a, 1.0 - a))

        # Se a rede não tem categorias (primeira execução), cria a primeira
        if self.num_categorias == 0:
            self.W.append(I)
            self.num_categorias += 1
            return 0 # Retorna o índice da categoria vencedora (0)

        # 2. Função de Escolha (Camada F1 -> F2)
        T = []
        for j in range(self.num_categorias):
            # Calcula a norma L1 do Fuzzy AND entre a entrada I e o peso Wj
            numerador = np.sum(self._fuzzy_and(I, self.W[j]))
            denominador = self.alpha + np.sum(self.W[j])
            ativacao = numerador / denominador
            T.append(ativacao)

        # Ordena os índices das categorias pela maior ativação (do maior para o menor)
        categorias_ordenadas = np.argsort(T)[::-1]

        # 3. Teste de Vigilância (Busca pela ressonância)
        for j in categorias_ordenadas:
            match = np.sum(self._fuzzy_and(I, self.W[j])) / np.sum(I)

            if match >= self.rho:
                # Ocorreu ressonância! A categoria 'j' é a vencedora.
                # 4. Aprendizagem (Atualização dos pesos)
                novo_peso = self.beta * self._fuzzy_and(I, self.W[j]) + (1 - self.beta) * self.W[j]
                self.W[j] = novo_peso
                return j # Retorna o índice da categoria ajustada

        # Se nenhuma categoria passou no teste de vigilância, cria uma nova
        self.W.append(I)
        self.num_categorias += 1
        return self.num_categorias - 1 # Retorna o índice da nova categoria criada
    
    # --- CONTINUAÇÃO DO CÓDIGO (Script de Teste) ---

# 1. Definindo o conjunto de dados fictícios (Alunos)
# Formato: [Frequência, Desempenho, Fator Socioeconômico]
dados_alunos = np.array([
    [0.90, 0.85, 0.80],  # Aluno 0: Ótima presença, notas altas, boa estrutura (Baixo Risco)
    [0.85, 0.90, 0.70],  # Aluno 1: Perfil muito parecido com o Aluno 0
    [0.30, 0.40, 0.20],  # Aluno 2: Muitas faltas, notas baixas, vulnerável (Alto Risco)
    [0.40, 0.35, 0.30],  # Aluno 3: Perfil muito parecido com o Aluno 2
    [0.80, 0.50, 0.40]   # Aluno 4: Frequência boa, mas notas médias e vulnerabilidade (Risco Médio/Atenção)
])

# 2. Instanciando a rede Fuzzy ART
# Vamos usar uma vigilância (rho) de 0.7. Isso exige 70% de similaridade para agrupar na mesma categoria.
rede_art = FuzzyART(rho=0.85, alpha=0.001, beta=1.0)

# 3. Treinando a rede e exibindo os resultados
print("--- INICIANDO O TREINAMENTO FUZZY ART ---")
for i, aluno in enumerate(dados_alunos):
    # Envia os dados do aluno para a rede processar
    categoria_vencedora = rede_art.treinar_padrao(aluno)

    print(f"Aluno {i} processado. Atributos: {aluno}")
    print(f"-> Classificado no Grupo: {categoria_vencedora}\n")

print(f"Total de categorias (perfis) criadas pela rede: {rede_art.num_categorias}")

# ------ Nova classe com Tradução do escopo ------------ ( Definitiva)

class FuzzyARTMAP:
    def __init__(self, rho_a_base=0.5, rho_b=1.0, alpha=0.001, beta=1.0, epsilon=0.001):
        """
        Inicializa o ARTMAP-Fuzzy com duas redes Fuzzy ART.
        """
        self.rho_a_base = rho_a_base
        self.art_a = FuzzyART(rho=rho_a_base, alpha=alpha, beta=beta)
        self.art_b = FuzzyART(rho=rho_b, alpha=alpha, beta=beta)
        self.map_field = {}
        self.epsilon = epsilon

        # NOVO: Dicionário para guardar o rótulo real (gabarito) associado a cada categoria do ARTb
        self.rotulos_b = {}

    def treinar_supervisionado(self, entrada_a, gabarito_b):
        """
        Treina a rede associando os dados do aluno ao gabarito real.
        """
        self.art_a.rho = self.rho_a_base

        # 1. O gabarito passa pelo ARTb
        categoria_k = self.art_b.treinar_padrao(gabarito_b)

        # NOVO: Salva a tradução exata (Ex: Categoria 0 do ARTb significa gabarito 1)
        self.rotulos_b[categoria_k] = int(gabarito_b[0])

        match_tracking_ativo = True

        # 2. O Loop do Match-Tracking
        while match_tracking_ativo:
            categoria_j = self.art_a.treinar_padrao(entrada_a)

            if categoria_j not in self.map_field:
                self.map_field[categoria_j] = categoria_k
                match_tracking_ativo = False

            elif self.map_field[categoria_j] == categoria_k:
                match_tracking_ativo = False

            else:
                # ERRO DE PREDIÇÃO! Ativando o Match-Tracking
                I = np.concatenate((entrada_a, 1.0 - entrada_a))
                ativacao_atual = np.sum(np.minimum(I, self.art_a.W[categoria_j])) / np.sum(I)

                self.art_a.rho = ativacao_atual + self.epsilon

        return categoria_j, categoria_k

    def prever(self, entrada_a):
        """
        Faz a predição de um aluno retornando o rótulo real (0 ou 1).
        """
        # 1. Código complemento
        I = np.concatenate((entrada_a, 1.0 - entrada_a))

        # 2. Ativação (Escolha)
        T = []
        for j in range(self.art_a.num_categorias):
            numerador = np.sum(np.minimum(I, self.art_a.W[j]))
            denominador = self.art_a.alpha + np.sum(self.art_a.W[j])
            T.append(numerador / denominador)

        if len(T) == 0:
            return 0

        categorias_ordenadas = np.argsort(T)[::-1]

        # 3. Vigilância
        for j in categorias_ordenadas:
            match = np.sum(np.minimum(I, self.art_a.W[j])) / np.sum(I)
            if match >= self.art_a.rho:
                # Encontrou o grupo J. Pega o grupo K associado.
                categoria_k = self.map_field.get(j, -1)

                # NOVO: Devolve a tradução real (o 0 ou 1 do CSV)
                return self.rotulos_b.get(categoria_k, 0)

        return 0
    
# --- SCRIPT DE TESTE ARTMAP-FUZZY ---
    #Treinamento 1
# 1. Dados e Gabaritos (Rótulos)
dados_alunos = np.array([
    [0.90, 0.85, 0.80],  # Aluno 0 (Excelente)
    [0.85, 0.90, 0.70],  # Aluno 1 (Ótimo)
    [0.30, 0.40, 0.20],  # Aluno 2 (Vulnerável)
    [0.40, 0.35, 0.30],  # Aluno 3 (Vulnerável)
    [0.80, 0.50, 0.40]   # Aluno 4 (Meio termo)
])

# [0.0] = Não Evadiu | [1.0] = Evadiu
gabaritos = np.array([
    [0.0], # Aluno 0 -> Não Evadiu
    [0.0], # Aluno 1 -> Não Evadiu
    [1.0], # Aluno 2 -> Evadiu
    [1.0], # Aluno 3 -> Evadiu
    [1.0]  # Aluno 4 -> Evadiu (Vamos forçar que o aluno 4 evadiu)
])

# 2. Instanciando o ARTMAP
# Começamos com um rho inicial bem baixo (0.5), forçando a rede a tentar agrupar,
# e deixamos o Match-Tracking fazer o trabalho duro de corrigir.
rede_artmap = FuzzyARTMAP(rho_a_base=0.6)

print("--- INICIANDO TREINAMENTO ARTMAP-FUZZY ---")
for i in range(len(dados_alunos)):
    print(f"\nTreinando Aluno {i}...")
    cat_a, cat_b = rede_artmap.treinar_supervisionado(dados_alunos[i], gabaritos[i])

    status = "Evadiu" if cat_b == 1 else "Não Evadiu"
    print(f"Resultado final: Aluno alocado no Grupo {cat_a} -> Previsão Associada: {status}")

print(f"\nTotal de perfis (grupos) criados pelo ARTa: {rede_artmap.art_a.num_categorias}")


# 5 Folds

# ==========================================
# SCRIPT DE TREINAMENTO: VALIDAÇÃO CRUZADA (5 FOLDS) E GRÁFICOS
# ==========================================
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
from sklearn.model_selection import StratifiedKFold
from sklearn.metrics import confusion_matrix, classification_report, accuracy_score

# 1. Lê o CSV
df = pd.read_csv(r'C:\dev\sistema_tcc_1\lib\python\dados_alunos_tcc.csv') # dados_alunos_tcc.csv

# Separa as características (X) do gabarito (y)
X = df[['frequencia', 'nota_media', 'renda']].values
y = df[['evasao']].values

# Os rótulos reais em formato de lista simples
y_real = [int(g[0]) for g in y]

# 2. Configurando a Validação Cruzada com 6 Folds
# O StratifiedKFold garante que a proporção de evadidos/não evadidos seja igual em todos os folds
kf = StratifiedKFold(n_splits=5, shuffle=True, random_state=42) #======

fold_atual = 1
acc_teste_folds = []
todas_predicoes = []
todos_gabaritos = []

print("--- INICIANDO VALIDAÇÃO CRUZADA (5 FOLDS) ARTMAP-FUZZY ---")

for train_index, test_index in kf.split(X, y_real):
    print(f"\nProcessando Fold {fold_atual}/5")

    # Separando os dados para a rodada atual
    X_treino, X_teste = X[train_index], X[test_index]
    y_treino, y_teste = y[train_index], y[test_index]

    y_treino_real = [int(g[0]) for g in y_treino]
    y_teste_real = [int(g[0]) for g in y_teste]

    # IMPORTANTE: A rede deve ser instanciada do zero a cada novo fold
    rede_artmap = FuzzyARTMAP(rho_a_base=0.65)

    # Fase de Treinamento
    for i in range(len(X_treino)):
        rede_artmap.treinar_supervisionado(X_treino[i], y_treino[i])

    # Avaliação no Teste (Prova cega deste fold)
    pred_teste = [rede_artmap.prever(aluno) for aluno in X_teste]
    acc_teste = accuracy_score(y_teste_real, pred_teste)
    acc_teste_folds.append(acc_teste)

    # Armazenando os resultados para o relatório global
    todas_predicoes.extend(pred_teste)
    todos_gabaritos.extend(y_teste_real)

    print(f"Acurácia da prova cega do Fold {fold_atual}: {acc_teste * 100:.1f}%")
    fold_atual += 1

print("\n==========================================")
print(f"ACURÁCIA MÉDIA FINAL (5 Folds): {np.mean(acc_teste_folds) * 100:.1f}%")
print("==========================================")
# ==========================================
# 3. GERAÇÃO DOS GRÁFICOS PARA A DEFESA
# ==========================================
# ==========================================
# GRÁFICO: ESTABILIDADE DOS FOLDS (Detector de Overfitting)
# ==========================================
plt.figure(figsize=(8, 4))
folds = [f'Fold {i+1}' for i in range(len(acc_teste_folds))]
plt.bar(folds, acc_teste_folds, color='#1f77b4', alpha=0.8)

# Adiciona linha da média
plt.axhline(y=np.mean(acc_teste_folds), color='r', linestyle='--', label=f'Média: {np.mean(acc_teste_folds):.2f}')

plt.title('Estabilidade da Acurácia por Fold (Validação Cruzada)', fontsize=14, weight='bold')
plt.ylabel('Acurácia')
plt.ylim(0, 1.05)
plt.legend()
plt.grid(axis='y', linestyle='--', alpha=0.6)
plt.tight_layout()
plt.show()


# Matriz de Confusão Global (Soma de todos os alunos testados nos 5 folds)
matriz = confusion_matrix(todos_gabaritos, todas_predicoes)

plt.figure(figsize=(6, 5))
sns.heatmap(matriz, annot=True, fmt='d', cmap='Reds',
            xticklabels=['Não Evadiu', 'Evadiu'],
            yticklabels=['Não Evadiu', 'Evadiu'],
            annot_kws={"size": 15, "weight": "bold"},
            cbar=False)

plt.title('Matriz de Confusão Global (5 Folds)', fontsize=14, weight='bold', pad=15)
plt.xlabel('Predição da IA', fontsize=12, labelpad=10)
plt.ylabel('Realidade (Gabarito)', fontsize=12, labelpad=10)
plt.tight_layout()
plt.show()

# Relatório de Texto Final no Terminal
print("\n--- RELATÓRIO FINAL DE DESEMPENHO GLOBAL ---")
print(classification_report(todos_gabaritos, todas_predicoes, target_names=['Não Evadiu', 'Evadiu']))



import pickle


# 1. Instancia o modelo definitivo
modelo_final_artmap = FuzzyARTMAP(rho_a_base=0.65)

print("\n--- INICIANDO TREINAMENTO FINAL PARA PRODUÇÃO ---")
# 2. Treina o modelo com 100% dos dados (como a validação cruzada já provou que funciona, agora usamos tudo)
for i in range(len(X)):
    modelo_final_artmap.treinar_supervisionado(X[i], y[i])

# 3. Exporta e salva o modelo no disco
nome_arquivo = 'modelo_fuzzy_artmap.pkl'
with open(nome_arquivo, 'wb') as arquivo:
    pickle.dump(modelo_final_artmap, arquivo)

print(f"✅ Sucesso! A inteligência artificial foi salva no arquivo '{nome_arquivo}'.")