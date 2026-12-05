import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// BARRA SUPERIOR (Professor, Secretaria e Direção)
// ============================================================================
// O título ocupa o espaço que sobra entre o menu e o avatar e ganha "…" quando
// não cabe: antes ele ficava solto numa Row e estourava a tela do celular.

class BarraSuperior extends StatelessWidget {
  final String titulo;

  /// Computador: o menu recolhe a barra lateral e o nome aparece ao lado do
  /// avatar. Celular: o menu abre a gaveta e só o avatar fica.
  final bool desktop;

  final VoidCallback aoTocarMenu;

  /// Nome de quem está logado (a inicial vai no avatar).
  final String? nome;

  /// "Professor", "Administração", "Direção".
  final String cargo;

  /// Letra do avatar quando não há nome.
  final String inicialPadrao;

  final VoidCallback? aoTocarAvatar;
  final String? dicaAvatar;

  const BarraSuperior({
    super.key,
    required this.titulo,
    required this.desktop,
    required this.aoTocarMenu,
    required this.cargo,
    required this.inicialPadrao,
    this.nome,
    this.aoTocarAvatar,
    this.dicaAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final inicial = (nome?.trim().isNotEmpty ?? false)
        ? nome!.trim()[0].toUpperCase()
        : inicialPadrao;
    Widget avatar = CircleAvatar(
      radius: desktop ? 20 : 18,
      backgroundColor: EstilosApp.primary,
      child: Text(
        inicial,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    if (aoTocarAvatar != null) {
      avatar = Tooltip(
        message: dicaAvatar ?? '',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: aoTocarAvatar,
          child: avatar,
        ),
      );
    }

    return Container(
      // Altura mínima, não fixa: com letra grande a barra cresce
      constraints: BoxConstraints(minHeight: desktop ? 70 : 60),
      padding: EdgeInsets.symmetric(horizontal: desktop ? 24 : 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: EstilosApp.border)),
      ),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: Ink(
              decoration: const ShapeDecoration(
                color: EstilosApp.superficieSuave,
                shape: CircleBorder(),
              ),
              child: IconButton(
                tooltip: desktop ? "Recolher ou abrir o menu" : "Abrir o menu",
                icon: const Icon(Icons.menu, color: EstilosApp.primary),
                onPressed: aoTocarMenu,
              ),
            ),
          ),
          SizedBox(width: desktop ? 16 : 8),
          Expanded(
            child: Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: desktop ? 20 : 17,
                fontWeight: FontWeight.bold,
                color: EstilosApp.tituloCartao,
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (desktop) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    nome?.trim().isNotEmpty == true ? nome!.trim() : cargo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: EstilosApp.textDark,
                    ),
                  ),
                  Text(
                    cargo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: EstilosApp.textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
          ],
          Padding(
            padding: EdgeInsets.only(right: desktop ? 0 : 4),
            child: avatar,
          ),
        ],
      ),
    );
  }
}
