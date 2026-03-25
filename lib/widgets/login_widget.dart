import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

class LoginField extends StatelessWidget {
  final String hintText;
  final bool isPasswordField;
  const LoginField({
    super.key,
    required this.hintText,
    this.isPasswordField = false,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400, minWidth: 300),
      child: TextFormField(
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.all(27),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: EstilosApp.cinzaMedio,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: EstilosApp.corTerciaria,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          hintText: hintText,
        ),
        obscureText: isPasswordField,
      ),
    );
  }
}
