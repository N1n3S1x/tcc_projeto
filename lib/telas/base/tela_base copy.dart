// ignore_for_file: file_names

import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

import '../../widgets/navegador_telas.dart';
import '../tela_home.dart';
// import '../../utils/estilos_app.dart'; // Mantido comentado para referência

class Tela_Base extends StatefulWidget {
  final String? appBarTitle;
  final Widget corpo;

  const Tela_Base({super.key, required this.corpo, required this.appBarTitle});

  @override
  State<Tela_Base> createState() => _Tela_BaseState();
}

class _Tela_BaseState extends State<Tela_Base> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EstilosApp.corFundoApp,

      // --- APP BAR ---
      appBar: AppBar(
        title: Text(
          widget.appBarTitle!,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: EstilosApp.corPrimariaEscura,
        foregroundColor: Colors.white, // Deixa os ícones e texto brancos
        elevation: 0, // Tirar a sombra para um visual mais "flat" e moderno
        centerTitle: true,
      ),

      // --- DRAWER (MENU LATERAL) ---
      drawer: Drawer(
        backgroundColor:
            EstilosApp.corPrimariaEscura, // Fundo escuro como na imagem
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            // Cabeçalho do Drawer estendido e moderno
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                top: 60,
                bottom: 30,
                left: 20,
                right: 20,
              ),
              decoration: BoxDecoration(
                color: const Color(
                  0xFF2D2D6A,
                ), // Um tom um pouco mais claro que o fundo
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withAlpha(25), // 0.1 * 255 = 26
                    width: 1,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar circular com fallback para Letra
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: EstilosApp.corDestaque,
                          shape: BoxShape.circle,
                          image: const DecorationImage(
                            // Se a imagem falhar ou não existir, o fundo roxo prevalece
                            image: AssetImage(
                              'assets/images/meu_personagem.jpg',
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                        // Fallback caso não tenha foto (exibe a inicial)
                        alignment: Alignment.center,
                        child: const Text(
                          'U',
                          style: TextStyle(
                            fontSize: 24,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 15),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nome do Usuário',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'usuario@escola.com',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // --- ITENS DO MENU ---
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  _construirItemMenu(
                    icone: Icons.home_outlined,
                    titulo: 'Início',
                    onTap: () {
                      Navigator.pop(context); // Fecha o drawer primeiro
                      NavegadorTelas().navegarParaTela(
                        context,
                        const TelaHome(),
                      );
                    },
                  ),
                  _construirItemMenu(
                    icone: Icons.person_outline,
                    titulo: 'Perfil',
                    onTap: () => Navigator.pop(context),
                  ),
                  _construirItemMenu(
                    icone: Icons.settings_outlined,
                    titulo: 'Configurações',
                    onTap: () => Navigator.pop(context),
                  ),
                  _construirItemMenu(
                    icone: Icons.info_outline,
                    titulo: 'Sobre',
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // --- BOTÃO SAIR (Rodapé do Drawer) ---
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                tileColor: EstilosApp.corSair.withAlpha(
                  25,
                ), // Fundo avermelhado bem suave
                leading: Icon(Icons.exit_to_app, color: EstilosApp.corSair),
                title: Text(
                  'Sair do Sistema',
                  style: TextStyle(
                    color: EstilosApp.corSair,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  NavegadorTelas().navegarParaTela(context, const TelaLogin());
                  // Lógica de logout aqui
                },
              ),
            ),
          ],
        ),
      ),

      // --- CORPO DA TELA ---
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(
          24.0,
        ), // Aumentei um pouco o padding para respirar melhor
        child: widget.corpo,
      ),

      // --- BOTÃO FLUTUANTE (FAB) ---
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ação principal acionada!')),
          );
        },
        backgroundColor: EstilosApp.corDestaque, // Roxo vibrante
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ), // Mais arredondado, visual moderno
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  // Método auxiliar para criar itens de menu limpos e consistentes
  Widget _construirItemMenu({
    required IconData icone,
    required String titulo,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Icon(icone, color: Colors.white70, size: 24),
      title: Text(
        titulo,
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
      hoverColor: Colors.white.withAlpha(25),
      onTap: onTap,
    );
  }
}
