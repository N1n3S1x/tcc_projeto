import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

class SocialButtons extends StatelessWidget {
  final String? iconName;
  final String label;
  final VoidCallback onPressed;
  final double horizontalPadding;

  const SocialButtons({
    super.key,
    required this.iconName,
    required this.label,
    required this.onPressed,
    this.horizontalPadding = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      iconAlignment: IconAlignment.start,
      icon: SvgPicture.asset(
        'assets/svgs/$iconName.svg',
        width: 20,
        height: 20,
      ),

      label: Text(
        label,
        style: const TextStyle(fontSize: 16, color: EstilosApp.corSecundaria),
      ),
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 30.0,
        ),
        backgroundColor: EstilosApp.white,
        side: const BorderSide(color: EstilosApp.corSecundaria, width: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
