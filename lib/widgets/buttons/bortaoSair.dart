import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Ajuste os caminhos de importação de acordo com o seu projeto
import '../../utils/estilos_app.dart';
import '../navegador_telas.dart';
import '../../telas/tela_login.dart';

class BotaoSair1 extends StatelessWidget {
  const BotaoSair1({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () async {
          try {
            // 1. Encerra a sessão no Firebase Auth com segurança
            await FirebaseAuth.instance.signOut();

            // 2. Limpa a pilha de navegação e volta para a tela de Login
            if (context.mounted) {
              NavegadorTelas().navegarSemRetorno(context, const TelaLogin());
            }
          } catch (e) {
            // Em caso de falha na desconexão
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Erro ao sair do sistema.')),
              );
            }
          }
        },
        icon: const Icon(Icons.exit_to_app, color: Colors.white, size: 20),
        label: const Text(
          'Sair',
          style: TextStyle(
            fontSize: 16,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: EstilosApp.primaryRed ?? Colors.red,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}
