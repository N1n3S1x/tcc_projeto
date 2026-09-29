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