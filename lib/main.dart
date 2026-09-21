// Cole o caminho correto para sua tela de login aqui
// ignore_for_file: avoid_print

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sistema_tcc_final/telas/Test/tela_criar_usuarios.dart';
import 'package:sistema_tcc_final/telas/Test/tela_teste_firebase.dart';

import 'firebase_options.dart';
import 'telas/tela_login.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO:[1] Envolver a inicialização do app em um runZonedGuarded para
  // capturar erros de forma mais robusta e detalhada, especialmente durante
  // a inicialização do Firebase.

  // Usaremos um try-catch para capturar qualquer erro na inicialização
  runZonedGuarded<Future<void>>(
    () async {
      print("--- DEBUG: Ponto de Controle 1 -> main() iniciado.");

      // Inicialização padrão do Flutter e Firebase
      WidgetsFlutterBinding.ensureInitialized();
      print("--- DEBUG: Ponto de Controle 2 -> Bindings inicializados.");

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      print("✅ SUCESSO: Firebase foi inicializado corretamente!");

      runApp(const MyApp());
      print("--- DEBUG: Ponto de Controle 3 -> runApp() executado.");
    },
    (error, stack) {
      // Se qualquer erro acontecer durante a inicialização, ele será capturado aqui
      print("\n\n❌❌❌ ERRO FATAL NA INICIALIZAÇÃO ❌❌❌");
      print("O ERRO FOI: $error");
      print("\nRASTRO DO ERRO (STACK TRACE):");
      print(stack);
      print("❌❌❌ FIM DO RELATÓRIO DE ERRO ❌❌❌\n\n");
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      //  TODO:[2] Delegates de localização para definir a linguagem do app de
      //  acordo com a localização do dispositivo
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: <Locale>[Locale('pt', 'BR'), Locale('en', 'US')],

      //  TODO:[3] Titulo Sistema TCC
      title: 'Sistema TCC',
      home:
          TelaLogin(), // TODO:[4] Tela de login como tela inicial do app (Caso queira testar a tela de testes do Firebase, altere para TelaTesteFirebase())
    );
  }
}
