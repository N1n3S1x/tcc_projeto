// Cole o caminho correto para sua tela de login aqui
// ignore_for_file: avoid_print

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/area_segura.dart';

import 'firebase_options.dart';
import 'telas/tela_login.dart';

// O 'async' foi removido daqui, pois a função principal do runZonedGuarded já lida com o assincronismo interno.
void main() {
  // Usaremos um runZonedGuarded para capturar erros de forma mais robusta e detalhada
  runZonedGuarded<Future<void>>(
    () async {
      print("--- DEBUG: Ponto de Controle 1 -> main() iniciado.");

      // A inicialização padrão do Flutter DEVE estar APENAS aqui dentro!
      WidgetsFlutterBinding.ensureInitialized();
      print("--- DEBUG: Ponto de Controle 2 -> Bindings inicializados.");

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      print("✅ SUCESSO: Firebase foi inicializado corretamente!");

      await limitarLoginAoAppAberto(FirebaseAuth.instance);

      // A API de IA no Render hiberna sem uso e leva ~40 s para acordar:
      // dispara o "acordar" já na abertura, sem esperar a resposta.
      unawaited(ApiIA.acordar());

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
      debugShowCheckedModeBanner: false,
      //  TODO:[2] Delegates de localização para definir a linguagem do app de
      //  acordo com a localização do dispositivo
      localizationsDelegates: GlobalMaterialLocalizations.delegates,

      // Adicionado 'const' para otimização de memória
      supportedLocales: const <Locale>[Locale('pt', 'BR'), Locale('en', 'US')],

      // Nome na lista de apps abertos e na aba do navegador
      title: 'SADE-IA',
      theme: EstilosApp.temaDoApp(),
      // Celular: as telas não ficam sob o relógio, a câmera e a barra de navegação
      builder: (context, tela) => AreaSeguraDoApp(child: tela!),
      home: const TelaLogin(), // Adicionado 'const' para melhorar a performance
    );
  }
}
