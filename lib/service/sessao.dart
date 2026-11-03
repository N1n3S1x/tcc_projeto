// O login vale só enquanto o app está aberto: quem fecha sem clicar em "Sair"
// precisa entrar de novo na próxima vez.

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Chamada na abertura do app, antes da primeira tela.
///
/// Nada garante que um código rode na hora de fechar (tarefa encerrada, queda de
/// energia, app deslizado no Android). Por isso, no Windows e no Android a sessão
/// anterior é apagada ao abrir de novo. Na web o próprio navegador cuida disso: o
/// login fica só nesta aba e some quando ela é fechada.
///
/// Uma falha aqui não impede o app de abrir: a tela inicial é sempre a de login.
Future<void> limitarLoginAoAppAberto(
  FirebaseAuth auth, {
  bool web = kIsWeb,
}) async {
  try {
    if (web) {
      await auth.setPersistence(Persistence.SESSION);
      return;
    }
    // O login salvo carrega em segundo plano: espera, para não sair antes de ele
    // existir e deixá-lo salvo para a próxima abertura.
    await auth.authStateChanges().first.timeout(
      const Duration(seconds: 5),
      onTimeout: () => null,
    );
    if (auth.currentUser != null) await auth.signOut();
  } catch (erro) {
    if (kDebugMode) print('Não foi possível limpar a sessão anterior: $erro');
  }
}
