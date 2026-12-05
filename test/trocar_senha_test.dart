import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/telas/tela_trocar_senha.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

const _provisoria = 'provisoria1';

class _Situacao {
  final List<String> salvas = [];
  Object? erro;
  bool saiu = false;

  Future<void> salvar(String senha) async {
    if (erro != null) throw erro!;
    salvas.add(senha);
  }

  Future<void> sair(BuildContext _) async => saiu = true;
}

Future<void> _abrir(
  WidgetTester tester,
  _Situacao situacao, {
  Size tamanho = const Size(1440, 900),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: TelaTrocarSenha(
        senhaProvisoria: _provisoria,
        telaSeguinte: const Text('Tela do perfil'),
        salvar: situacao.salvar,
        sair: situacao.sair,
      ),
    ),
  );
}

Future<void> _preencher(
  WidgetTester tester,
  String nova,
  String confirma,
) async {
  final campos = find.byType(TextFormField);
  await tester.enterText(campos.at(0), nova);
  await tester.enterText(campos.at(1), confirma);
  await tester.tap(find.text('Salvar e entrar'));
  await tester.pumpAndSettle();
}

void main() {
  test('só quem está marcado precisa trocar a senha', () {
    expect(
      precisaTrocarSenha({'perfil': 'professor', 'trocarSenha': true}),
      isTrue,
    );
    expect(
      precisaTrocarSenha({'perfil': 'professor', 'trocarSenha': false}),
      isFalse,
    );
    expect(precisaTrocarSenha({'perfil': 'professor'}), isFalse);
  });

  test('erro do Firebase vira mensagem para o usuário', () {
    expect(mensagemErroTrocaSenha('weak-password'), contains('6 caracteres'));
    expect(mensagemErroTrocaSenha('requires-recent-login'), contains('Saia'));
    expect(mensagemErroTrocaSenha('qualquer'), contains('Não foi possível'));
  });

  for (final (nome, tamanho) in [
    ('desktop', const Size(1440, 900)),
    ('celular', const Size(390, 844)),
  ]) {
    testWidgets('cabe na tela no $nome', (tester) async {
      await _abrir(tester, _Situacao(), tamanho: tamanho);
      expect(find.text('Crie sua senha'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'não aceita senha curta, igual à provisória ou diferente da confirmação',
    (tester) async {
      final situacao = _Situacao();
      await _abrir(tester, situacao);

      await _preencher(tester, '12345', '12345');
      expect(find.text('Use ao menos 6 caracteres'), findsOneWidget);

      await _preencher(tester, _provisoria, _provisoria);
      expect(
        find.text('Use uma senha diferente da provisória'),
        findsOneWidget,
      );

      await _preencher(tester, 'minha-senha', 'outra-senha');
      expect(find.text('As senhas não são iguais'), findsOneWidget);

      expect(situacao.salvas, isEmpty);
      expect(find.text('Tela do perfil'), findsNothing);
    },
  );

  testWidgets('senha válida é salva e leva à tela do perfil', (tester) async {
    final situacao = _Situacao();
    await _abrir(tester, situacao);
    await _preencher(tester, 'minha-senha', 'minha-senha');
    expect(situacao.salvas, ['minha-senha']);
    expect(find.text('Tela do perfil'), findsOneWidget);
  });

  testWidgets('falha ao salvar avisa e não deixa passar', (tester) async {
    final situacao = _Situacao()
      ..erro = FirebaseAuthException(code: 'network-request-failed');
    await _abrir(tester, situacao);
    await _preencher(tester, 'minha-senha', 'minha-senha');
    expect(find.textContaining('internet'), findsOneWidget);
    expect(find.text('Tela do perfil'), findsNothing);
    expect(find.text('Salvar e entrar'), findsOneWidget);
  });

  testWidgets('dá para sair sem trocar a senha', (tester) async {
    final situacao = _Situacao();
    await _abrir(tester, situacao);
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(situacao.saiu, isTrue);
    expect(situacao.salvas, isEmpty);
  });
}
