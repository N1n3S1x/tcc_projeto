import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

class BotaoSair extends StatelessWidget {
  final VoidCallback pressionado;

  const BotaoSair({super.key, required this.pressionado});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          pressionado(); // Chama a função onPressed se ela for fornecida
          // Aqui você coloca sua lógica real de logout, ex: Navigator.pop()
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Realizando Logout...')));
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
          backgroundColor: EstilosApp.primaryRed,
          foregroundColor: Colors
              .white, // Garante que o ripple effect fique legal no vermelho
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
