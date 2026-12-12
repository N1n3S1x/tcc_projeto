import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/telas/recuperar_senha.dart';
import 'package:sistema_tcc_final/telas/usuarioAluno/perfil_aluno_view.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

const _desktop = Size(1280, 900);
const _celular = Size(360, 640);

Future<void> _mostrar(
  WidgetTester tester,
  Widget tela, {
  Size tamanho = _desktop,
  bool rolar = true,
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(
        body: rolar
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: tela,
              )
            : tela,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _campo(String rotulo) => find.widgetWithText(TextFormField, rotulo);

Finder _botao(String texto) => find.ancestor(
  of: find.text(texto),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

// ---------------------------------------------------------------------------
// Esqueci minha senha
// ---------------------------------------------------------------------------
class _Envio {
  final List<String> emails = [];
  Object? erro;

  Future<void> call(String email) async {
    if (erro != null) throw erro!;
    emails.add(email);
  }
}

// ---------------------------------------------------------------------------
// Meu perfil do aluno
// ---------------------------------------------------------------------------
class _AcoesFalsas implements AcoesPerfilAluno {
  final List<String> feitas = [];
  String senhaCorreta = 'senha1';

  @override
  Future<void> trocarEmail({
    required String senhaAtual,
    required String novoEmail,
  }) async {
    if (senhaAtual != senhaCorreta) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    feitas.add('email:$novoEmail');
  }

  @override
  Future<void> trocarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    if (senhaAtual != senhaCorreta) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    feitas.add('senha:$novaSenha');
  }
}

PerfilAlunoView _perfil(_AcoesFalsas acoes) => PerfilAlunoView(
  nome: 'João Aluno',
  matricula: '2026001',
  turma: '3ª Série A',
  emailAtual: 'joao@aluno.com',
  acoes: acoes,
);

void main() {
  group('esqueci minha senha', () {
    testWidgets('traz o e-mail do login e manda o link', (tester) async {
      final envio = _Envio();
      await _mostrar(
        tester,
        DialogoRecuperarSenha(
          emailInicial: ' ana@familia.com ',
          enviar: envio.call,
        ),
        rolar: false,
      );
      expect(find.text('ana@familia.com'), findsOneWidget);
      await tester.tap(_botao('Enviar link'));
      await tester.pumpAndSettle();
      expect(envio.emails, ['ana@familia.com']);
      // A mesma resposta havendo ou não conta: a tela não revela quem tem conta
      expect(find.text('Confira o seu e-mail'), findsOneWidget);
      expect(find.textContaining('Se houver uma conta com'), findsOneWidget);
      expect(find.text('Voltar ao login'), findsOneWidget);
    });

    testWidgets('e-mail inválido não é enviado', (tester) async {
      final envio = _Envio();
      await _mostrar(
        tester,
        DialogoRecuperarSenha(enviar: envio.call),
        rolar: false,
      );
      await tester.enterText(find.byType(TextFormField), 'ana@familia');
      await tester.tap(_botao('Enviar link'));
      await tester.pumpAndSettle();
      expect(find.text('Informe um e-mail válido'), findsOneWidget);
      expect(envio.emails, isEmpty);
    });

    testWidgets('erro do Firebase aparece e dá para tentar de novo', (
      tester,
    ) async {
      final envio = _Envio()
        ..erro = FirebaseAuthException(code: 'network-request-failed');
      await _mostrar(
        tester,
        DialogoRecuperarSenha(
          emailInicial: 'ana@familia.com',
          enviar: envio.call,
        ),
        rolar: false,
      );
      await tester.tap(_botao('Enviar link'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sem conexão'), findsOneWidget);

      envio.erro = null;
      await tester.tap(_botao('Enviar link'));
      await tester.pumpAndSettle();
      expect(find.text('Confira o seu e-mail'), findsOneWidget);
    });
  });

  group('meu perfil do aluno', () {
    for (final (nome, tamanho) in [
      ('desktop', _desktop),
      ('celular', _celular),
    ]) {
      testWidgets('mostra os dados e cabe na tela no $nome', (tester) async {
        await _mostrar(tester, _perfil(_AcoesFalsas()), tamanho: tamanho);
        expect(find.text('João Aluno'), findsOneWidget);
        expect(find.text('2026001'), findsOneWidget);
        expect(find.text('joao@aluno.com'), findsOneWidget);
        expect(find.text('Trocar senha'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('troca de e-mail: valida, confere a senha e avisa do link', (
      tester,
    ) async {
      final acoes = _AcoesFalsas();
      await _mostrar(tester, _perfil(acoes));
      final enviar = _botao('Enviar link de confirmação');

      await tester.enterText(_campo('Novo e-mail'), 'JOAO@aluno.com');
      await tester.tap(enviar);
      await tester.pumpAndSettle();
      expect(find.text('Este já é o seu e-mail'), findsOneWidget);
      expect(find.text('Digite a senha atual'), findsOneWidget);

      await tester.enterText(_campo('Novo e-mail'), ' Joao.Novo@Familia.com ');
      await tester.enterText(
        find
            .descendant(
              of: find.ancestor(
                of: find.text('E-mail de acesso'),
                matching: find.byType(Column),
              ),
              matching: _campo('Senha atual'),
            )
            .first,
        'errada',
      );
      await tester.tap(enviar);
      await tester.pumpAndSettle();
      expect(find.text('A senha atual está incorreta.'), findsOneWidget);
      expect(acoes.feitas, isEmpty);

      await tester.enterText(_campo('Novo e-mail'), 'joao.novo@familia.com');
      await tester.enterText(_campo('Senha atual').first, 'senha1');
      await tester.tap(enviar);
      await tester.pumpAndSettle();
      expect(acoes.feitas, ['email:joao.novo@familia.com']);
      expect(
        find.textContaining('Enviamos um link para joao.novo@familia.com'),
        findsOneWidget,
      );
      // O e-mail atual continua o mesmo até o clique no link
      expect(find.text('joao@aluno.com'), findsOneWidget);
    });

    testWidgets('troca de senha usa a mesma conta', (tester) async {
      final acoes = _AcoesFalsas();
      await _mostrar(tester, _perfil(acoes));
      final senhaAtual = _campo('Senha atual').last;
      await tester.enterText(senhaAtual, 'senha1');
      await tester.enterText(_campo('Nova senha'), 'nova123');
      await tester.enterText(_campo('Confirme a nova senha'), 'nova123');
      await tester.ensureVisible(_botao('Trocar senha'));
      await tester.tap(_botao('Trocar senha'));
      await tester.pumpAndSettle();
      expect(acoes.feitas, ['senha:nova123']);
    });
  });
}
