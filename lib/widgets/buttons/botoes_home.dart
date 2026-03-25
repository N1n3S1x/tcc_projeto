import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

class BototesHome extends StatelessWidget {
  final String? iconName;
  final String texto;
  final VoidCallback onPressed;
  final double horizontalPadding;
  const BototesHome({
    super.key,
    this.iconName,
    required this.texto,
    required this.onPressed,
    this.horizontalPadding = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: 30.0, vertical: 30.0),

        backgroundColor: EstilosApp.white,
        side: const BorderSide(color: EstilosApp.corSecundaria, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        foregroundColor: EstilosApp.corSecundaria, // Text color
        elevation: 5, // Add elevation for a raised effect
        shadowColor: EstilosApp.cinzaMedio, // Shadow color
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.home, color: Colors.blue, size: 25),
          SizedBox(height: 4),
          Text(texto, style: TextStyle(color: Colors.blue)),
        ],
      ),
    );

    // TextButton.icon(
    //   onPressed: onPressed,
    //   iconAlignment: IconAlignment.start,
    //   icon: const Icon(
    //     Icons.home, // Use a default icon if iconName is null
    //     size: 500,
    //     color: EstilosApp.corSecundaria,
    //   ),
    //   label: Text(
    //     label,
    //     style: const TextStyle(fontSize: 16, color: EstilosApp.corSecundaria),
    //   ),
    //   style: TextButton.styleFrom(
    //     padding: EdgeInsets.symmetric(
    //       horizontal: horizontalPadding,
    //       vertical: 30.0,
    //     ),
    //     backgroundColor: EstilosApp.white,
    //     side: const BorderSide(color: EstilosApp.corSecundaria, width: 2),
    //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    //     textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
    //     foregroundColor: EstilosApp.corSecundaria, // Text color
    //     elevation: 5, // Add elevation for a raised effect
    //     shadowColor: EstilosApp.cinzaMedio, // Shadow color
    //   ),
    // );
  }
}
