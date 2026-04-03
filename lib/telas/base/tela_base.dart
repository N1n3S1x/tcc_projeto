import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

import '../../widgets/navegador_telas.dart';
import '../tela_home.dart';

class TelaBase extends StatelessWidget {
  // 1. appBarTitle agora é não-nulo, pois é required.
  final String appBarTitle;
  final Widget corpo;
  // 2. FAB opcional para que nem toda tela seja obrigada a ter o botão "+"
  final Widget? floatingActionButton;

  const TelaBase({
    super.key,
    required this.corpo,
    required this.appBarTitle,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EstilosApp.corFundoApp,

      // --- APP BAR ---
      appBar: AppBar(
        title: Text(
          appBarTitle, // Sem necessidade do "!" aqui
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: EstilosApp.corPrimariaEscura,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),

      // --- DRAWER (MENU LATERAL) ---
      drawer: Drawer(
        backgroundColor: EstilosApp.corPrimariaEscura,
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
                color: const Color(0xFF2D2D6A),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withAlpha(25),
                    width: 1,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: const BoxDecoration(
                          color: Colors.purple, // Fallback color
                          shape: BoxShape.circle,
                          image: DecorationImage(
                            image: AssetImage(
                              'assets/images/meu_personagem.jpg',
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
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
                      Navigator.pop(context);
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
                tileColor: Colors.redAccent.withAlpha(25),
                leading: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                title: const Text(
                  'Sair do Sistema',
                  style: TextStyle(
                    color: Colors.redAccent,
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

      // 3. Corpo limpo. O SingleChildScrollView e o Padding devem ir
      // na tela que for utilizar o widget.corpo, caso ela precise.
      body: corpo,

      // 4. Recebe o FAB dinâmico (se a tela não passar nada, fica nulo e não aparece)
      floatingActionButton: floatingActionButton,
    );
  }

  // Método auxiliar movido para dentro do StatelessWidget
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
