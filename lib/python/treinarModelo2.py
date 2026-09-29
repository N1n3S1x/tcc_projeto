import pandas as pd
import numpy as np
import pickle



# ==============================================================================
# COLE AQUI AS SUAS CLASSES FUZZYART E FUZZYARTMAP (As mesmas da API)
# ==============================================================================
# class FuzzyART: ...
# class FuzzyARTMAP: ...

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

print("🔄 A ler a base de dados 'dados_alunos_tcc.csv'...")
try:
    df = pd.read_csv('dados_alunos_tcc.csv')
    
    # Prepara as entradas (X) e a saída esperada (y)
    X = df[['frequencia', 'nota_media', 'renda']].values
    y = df['evasao'].values

    print(f"📊 Base carregada: {len(X)} alunos encontrados.")
    
    # Inicia o modelo
    modelo_final = FuzzyARTMAP(rho_a_base=0.65) # Pode ajustar o Rho se quiser
    
    print("🧠 A treinar a rede neural Fuzzy ARTMAP (Isso pode demorar alguns segundos)...")
    for i in range(len(X)):
        # O SEGREDO ESTÁ AQUI: Transformamos o número solto num Array 1D
        gabarito_y = np.array([y[i]]) 
        
        modelo_final.treinar_supervisionado(X[i], gabarito_y)
        
    print("💾 Treino concluído! A guardar o conhecimento no ficheiro .pkl...")
    with open('modelo_fuzzy_artmap.pkl', 'wb') as arquivo:
        
        pickle.dump(modelo_final, arquivo)
        
    print("✅ SUCESSO! O modelo definitivo foi gerado. Reinicie a sua API!")

except FileNotFoundError:
    print("❌ ERRO: O ficheiro 'dados_alunos_tcc.csv' não está nesta pasta.")