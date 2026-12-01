// O login vale só enquanto o app está aberto: quem fecha sem clicar em "Sair"
// precisa entrar de novo na próxima vez.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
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

/// A API marca `trocarSenha` em DBSistemaTCC quando a conta nasce com uma senha
/// provisória digitada pela secretaria.
bool precisaTrocarSenha(Map<String, dynamic> dadosDoUsuario) =>
    dadosDoUsuario['trocarSenha'] == true;

/// Troca a senha da conta logada. Entrar com a senha nova confirma que ela valeu e
/// renova a sessão: se a senha não tiver mudado, o login falha e o erro aparece.
Future<void> aplicarNovaSenha(FirebaseAuth auth, String novaSenha) async {
  final usuario = auth.currentUser!;
  final email = usuario.email!;
  try {
    await usuario.updatePassword(novaSenha);
  } on FirebaseAuthException catch (erro) {
    // No Windows a senha muda e, mesmo assim, o plugin pode devolver este erro
    if (erro.code != 'unknown-error') rethrow;
  }
  await auth.signInWithEmailAndPassword(email: email, password: novaSenha);
}

/// Troca feita pela própria pessoa (tela "Meu perfil"): o Firebase só aceita
/// mudar a senha de um login recente, então a senha atual é conferida antes.
/// Senha atual errada sai como FirebaseAuthException ('wrong-password' ou
/// 'invalid-credential', conforme a plataforma).
Future<void> trocarSenhaComSenhaAtual(
  FirebaseAuth auth, {
  required String senhaAtual,
  required String novaSenha,
}) async {
  final usuario = auth.currentUser!;
  await usuario.reauthenticateWithCredential(
    EmailAuthProvider.credential(email: usuario.email!, password: senhaAtual),
  );
  await aplicarNovaSenha(auth, novaSenha);
}

/// Mensagem da troca de senha feita na tela "Meu perfil".
String mensagemErroSenhaAtual(String codigo) => switch (codigo) {
  'wrong-password' ||
  'invalid-credential' ||
  'INVALID_LOGIN_CREDENTIALS' => 'A senha atual está incorreta.',
  'too-many-requests' =>
    'Muitas tentativas seguidas. Aguarde alguns minutos e tente de novo.',
  'weak-password' => 'Escolha uma senha mais forte, com ao menos 6 caracteres.',
  'network-request-failed' =>
    'Sem conexão com a internet. Verifique a rede e tente de novo.',
  _ => 'Não foi possível trocar a senha. Tente novamente.',
};

/// A marca só sai depois da troca: se a segunda etapa falhar, o pior caso é pedir
/// a troca de novo.
Future<void> trocarSenhaProvisoria(
  String novaSenha, {
  FirebaseAuth? auth,
  FirebaseFirestore? banco,
}) async {
  final conta = auth ?? FirebaseAuth.instance;
  await aplicarNovaSenha(conta, novaSenha);
  await (banco ?? FirebaseFirestore.instance)
      .collection('DBSistemaTCC')
      .doc(conta.currentUser!.uid)
      .update({'trocarSenha': false});
}
