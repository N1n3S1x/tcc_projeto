import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/sessao.dart';

class _UsuarioFalso extends Fake implements User {
  _UsuarioFalso({this.erroAoTrocar, this.senhaCorreta});

  final Object? erroAoTrocar;
  final String? senhaCorreta; // para reautenticar (tela "Meu perfil")
  final List<String> senhas = [];
  final List<String> reautenticacoes = [];

  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    final senha = (credential as EmailAuthCredential).password!;
    reautenticacoes.add(senha);
    if (senha != senhaCorreta) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    return _CredencialFalsa();
  }

  @override
  String? get email => 'rui@escola.test';

  final List<String> emailsPedidos = []; // verifyBeforeUpdateEmail

  @override
  Future<void> verifyBeforeUpdateEmail(
    String newEmail, [
    ActionCodeSettings? actionCodeSettings,
  ]) async {
    emailsPedidos.add(newEmail);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    senhas.add(newPassword);
    if (erroAoTrocar != null) throw erroAoTrocar!;
  }
}

class _CredencialFalsa extends Fake implements UserCredential {}

class _AuthFalso extends Fake implements FirebaseAuth {
  _AuthFalso({
    this.logado = false,
    this.estado,
    this.usuario,
    this.erroAoEntrar,
  });

  bool logado;
  final _UsuarioFalso? usuario;
  final Object? erroAoEntrar;
  final Stream<User?>? estado;
  final List<String> chamadas = [];
  Object? erroAoSair;

  @override
  User? get currentUser => logado ? (usuario ?? _UsuarioFalso()) : null;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    chamadas.add('entrar:$email:$password');
    if (erroAoEntrar != null) throw erroAoEntrar!;
    return _CredencialFalsa();
  }

  Object? erroAoRecuperar;

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    chamadas.add('recuperar:$email');
    if (erroAoRecuperar != null) throw erroAoRecuperar!;
  }

  @override
  Stream<User?> authStateChanges() =>
      estado ?? Stream.value(logado ? _UsuarioFalso() : null);

  @override
  Future<void> signOut() async {
    chamadas.add('signOut');
    if (erroAoSair != null) throw erroAoSair!;
    logado = false;
  }

  @override
  Future<void> setPersistence(Persistence persistence) async {
    chamadas.add('setPersistence:${persistence.name}');
  }
}

void main() {
  group('Windows e Android', () {
    test('quem fechou sem sair precisa entrar de novo', () async {
      final auth = _AuthFalso(logado: true);
      await limitarLoginAoAppAberto(auth, web: false);
      expect(auth.currentUser, isNull);
      expect(auth.chamadas, ['signOut']);
    });

    test('sem login salvo não faz nada', () async {
      final auth = _AuthFalso();
      await limitarLoginAoAppAberto(auth, web: false);
      expect(auth.chamadas, isEmpty);
    });

    test('espera o login salvo carregar antes de sair', () async {
      final carregado = StreamController<User?>();
      addTearDown(carregado.close);
      final auth = _AuthFalso(estado: carregado.stream);
      var terminou = false;
      final abertura = limitarLoginAoAppAberto(
        auth,
        web: false,
      ).then((_) => terminou = true);

      await Future<void>.delayed(Duration.zero);
      expect(terminou, isFalse);
      expect(auth.chamadas, isEmpty);

      auth.logado = true; // o login salvo terminou de carregar
      carregado.add(_UsuarioFalso());
      await abertura;
      expect(auth.chamadas, ['signOut']);
    });

    testWidgets('se o carregamento não responder, o app abre mesmo assim', (
      tester,
    ) async {
      final nunca = StreamController<User?>();
      addTearDown(nunca.close);
      var abriu = false;
      unawaited(
        limitarLoginAoAppAberto(
          _AuthFalso(estado: nunca.stream),
          web: false,
        ).then((_) => abriu = true),
      );
      await tester.pump(const Duration(seconds: 6));
      expect(abriu, isTrue);
    });

    test('falha ao sair não impede o app de abrir', () async {
      final auth = _AuthFalso(logado: true)..erroAoSair = Exception('sem rede');
      await expectLater(limitarLoginAoAppAberto(auth, web: false), completes);
    });
  });

  group('troca da senha provisória', () {
    test('troca e entra com a senha nova, renovando a sessão', () async {
      final usuario = _UsuarioFalso();
      final auth = _AuthFalso(logado: true, usuario: usuario);
      await aplicarNovaSenha(auth, 'senha-nova');
      expect(usuario.senhas, ['senha-nova']);
      expect(auth.chamadas, ['entrar:rui@escola.test:senha-nova']);
    });

    test(
      'erro interno do Windows: vale o que o login com a senha nova disser',
      () async {
        final erro = FirebaseAuthException(code: 'unknown-error');
        final trocou = _AuthFalso(
          logado: true,
          usuario: _UsuarioFalso(erroAoTrocar: erro),
        );
        await expectLater(aplicarNovaSenha(trocou, 'senha-nova'), completes);

        final naoTrocou = _AuthFalso(
          logado: true,
          usuario: _UsuarioFalso(erroAoTrocar: erro),
          erroAoEntrar: FirebaseAuthException(code: 'wrong-password'),
        );
        await expectLater(
          aplicarNovaSenha(naoTrocou, 'senha-nova'),
          throwsA(isA<FirebaseAuthException>()),
        );
      },
    );

    test('outros erros aparecem para o usuário, sem tentar entrar', () async {
      final auth = _AuthFalso(
        logado: true,
        usuario: _UsuarioFalso(
          erroAoTrocar: FirebaseAuthException(code: 'weak-password'),
        ),
      );
      await expectLater(
        aplicarNovaSenha(auth, 'senha-nova'),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => e.code,
            'code',
            'weak-password',
          ),
        ),
      );
      expect(auth.chamadas, isEmpty);
    });
  });

  test('web: o login fica só na aba e nada é apagado na abertura', () async {
    final auth = _AuthFalso(logado: true);
    await limitarLoginAoAppAberto(auth, web: true);
    expect(auth.chamadas, ['setPersistence:SESSION']);
  });

  group('troca de senha em "Meu perfil"', () {
    test('confere a senha atual e depois troca', () async {
      final usuario = _UsuarioFalso(senhaCorreta: 'antiga1');
      final auth = _AuthFalso(logado: true, usuario: usuario);
      await trocarSenhaComSenhaAtual(
        auth,
        senhaAtual: 'antiga1',
        novaSenha: 'nova123',
      );
      expect(usuario.reautenticacoes, ['antiga1']);
      expect(usuario.senhas, ['nova123']);
      expect(auth.chamadas, ['entrar:rui@escola.test:nova123']);
    });

    test('senha atual errada não troca nada', () async {
      final usuario = _UsuarioFalso(senhaCorreta: 'antiga1');
      final auth = _AuthFalso(logado: true, usuario: usuario);
      await expectLater(
        trocarSenhaComSenhaAtual(
          auth,
          senhaAtual: 'errada',
          novaSenha: 'nova123',
        ),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => mensagemErroSenhaAtual(e.code),
            'mensagem',
            'A senha atual está incorreta.',
          ),
        ),
      );
      expect(usuario.senhas, isEmpty);
      expect(auth.chamadas, isEmpty);
    });

    test('mensagens dos outros erros', () {
      expect(mensagemErroSenhaAtual('wrong-password'), contains('incorreta'));
      expect(mensagemErroSenhaAtual('too-many-requests'), contains('Aguarde'));
      expect(mensagemErroSenhaAtual('qualquer'), contains('Tente novamente'));
    });
  });

  group('esqueci minha senha', () {
    test('pede o link ao Firebase com o e-mail sem espaços', () async {
      final auth = _AuthFalso();
      await enviarLinkRecuperacao(auth, '  ana@familia.com ');
      expect(auth.chamadas, ['recuperar:ana@familia.com']);
    });

    test(
      'e-mail sem conta responde igual (não revela quem tem conta)',
      () async {
        final auth = _AuthFalso()
          ..erroAoRecuperar = FirebaseAuthException(code: 'user-not-found');
        await enviarLinkRecuperacao(auth, 'ninguem@familia.com'); // não lança
      },
    );

    test('outros erros chegam à tela com mensagem própria', () async {
      final auth = _AuthFalso()
        ..erroAoRecuperar = FirebaseAuthException(code: 'too-many-requests');
      await expectLater(
        enviarLinkRecuperacao(auth, 'ana@familia.com'),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => mensagemErroRecuperacao(e.code),
            'mensagem',
            contains('Aguarde'),
          ),
        ),
      );
      expect(
        mensagemErroRecuperacao('invalid-email'),
        contains('e-mail válido'),
      );
    });
  });

  group('troca de e-mail do aluno', () {
    test('confere a senha atual e manda o link para o e-mail novo', () async {
      final usuario = _UsuarioFalso(senhaCorreta: 'senha1');
      final auth = _AuthFalso(logado: true, usuario: usuario);
      await trocarEmailComSenhaAtual(
        auth,
        senhaAtual: 'senha1',
        novoEmail: ' Joao.Novo@Familia.com ',
      );
      expect(usuario.reautenticacoes, ['senha1']);
      expect(usuario.emailsPedidos, ['joao.novo@familia.com']);
    });

    test('senha atual errada não manda link nenhum', () async {
      final usuario = _UsuarioFalso(senhaCorreta: 'senha1');
      final auth = _AuthFalso(logado: true, usuario: usuario);
      await expectLater(
        trocarEmailComSenhaAtual(
          auth,
          senhaAtual: 'errada',
          novoEmail: 'joao.novo@familia.com',
        ),
        throwsA(isA<FirebaseAuthException>()),
      );
      expect(usuario.emailsPedidos, isEmpty);
      expect(
        mensagemErroTrocaEmail('invalid-credential'),
        'A senha atual está incorreta.',
      );
      expect(
        mensagemErroTrocaEmail('email-already-in-use'),
        contains('outra conta'),
      );
    });
  });
}
