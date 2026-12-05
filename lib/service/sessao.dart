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

/// "Esqueci minha senha", no login: o Firebase manda ao e-mail um link para
/// criar uma senha nova. Se não houver conta com esse e-mail, a resposta é a
/// mesma de quando há, para a tela não revelar quem tem conta na escola.
Future<void> enviarLinkRecuperacao(FirebaseAuth auth, String email) async {
  try {
    await auth.sendPasswordResetEmail(email: email.trim());
  } on FirebaseAuthException catch (erro) {
    if (erro.code != 'user-not-found') rethrow;
  }
}

String mensagemErroRecuperacao(String codigo) => switch (codigo) {
  'invalid-email' => 'Informe um e-mail válido.',
  'too-many-requests' =>
    'Muitas tentativas seguidas. Aguarde alguns minutos e tente de novo.',
  'network-request-failed' =>
    'Sem conexão com a internet. Verifique a rede e tente de novo.',
  _ => 'Não foi possível enviar o link. Tente novamente.',
};

/// Troca de e-mail feita pela própria pessoa ("Meu perfil" do aluno). O
/// Firebase manda um link ao e-mail NOVO e só troca depois do clique: assim
/// ninguém passa a conta para um e-mail que não é seu. Até lá, o login continua
/// com o e-mail atual.
Future<void> trocarEmailComSenhaAtual(
  FirebaseAuth auth, {
  required String senhaAtual,
  required String novoEmail,
}) async {
  final usuario = auth.currentUser!;
  await usuario.reauthenticateWithCredential(
    EmailAuthProvider.credential(email: usuario.email!, password: senhaAtual),
  );
  await usuario.verifyBeforeUpdateEmail(novoEmail.trim().toLowerCase());
}

String mensagemErroTrocaEmail(String codigo) => switch (codigo) {
  'wrong-password' ||
  'invalid-credential' ||
  'INVALID_LOGIN_CREDENTIALS' => 'A senha atual está incorreta.',
  'email-already-in-use' => 'Este e-mail já é usado por outra conta.',
  'invalid-email' || 'invalid-new-email' => 'Informe um e-mail válido.',
  'too-many-requests' =>
    'Muitas tentativas seguidas. Aguarde alguns minutos e tente de novo.',
  'network-request-failed' =>
    'Sem conexão com a internet. Verifique a rede e tente de novo.',
  _ => 'Não foi possível enviar o link de confirmação. Tente novamente.',
};

/// Depois que a troca de e-mail é confirmada pelo link, o login passa a usar o
/// e-mail novo. Na entrada, copia-o para o cadastro de acesso e, no caso do
/// aluno, para os dados que a secretaria vê. Uma falha aqui não impede o login.
Future<void> sincronizarEmailDaConta({
  required FirebaseFirestore banco,
  required String uid,
  required String? emailDaConta,
  required Map<String, dynamic> cadastro,
  required bool ehAluno,
}) async {
  final email = emailDaConta?.trim().toLowerCase();
  if (email == null || email.isEmpty || cadastro['email'] == email) return;
  try {
    await banco.collection('DBSistemaTCC').doc(uid).update({'email': email});
    if (ehAluno) {
      await banco
          .collection('alunos')
          .doc(uid)
          .collection('privado')
          .doc('dados')
          .update({'email': email});
    }
  } catch (erro) {
    if (kDebugMode) {
      print('Não foi possível atualizar o e-mail do cadastro: $erro');
    }
  }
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
