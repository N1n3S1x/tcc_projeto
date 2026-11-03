import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/acessos_view.dart';

import 'painel_risco_test.dart';

class ContasFalsas implements ServicoContas {
  final List<String> pedidos = [];
  bool falhar = false;

  @override
  String? get ultimoErro =>
      falhar ? 'Já existe uma conta com este e-mail.' : null;

  AcessoGerado? _resposta(String uid, String email) => falhar
      ? null
      : AcessoGerado(uid: uid, email: email, link: 'https://exemplo.test/$uid');

  @override
  Future<AcessoGerado?> criarAcessoAluno(String alunoId, String email) async {
    pedidos.add('aluno:$alunoId:$email');
    return _resposta(alunoId, email);
  }

  @override
  Future<AcessoGerado?> criarProfessor({
    required String nome,
    required String email,
    required String telefone,
    required List<String> turmas,
    required List<String> disciplinas,
  }) async {
    pedidos.add(
      'professor:$nome:$email:${turmas.join('|')}:${disciplinas.join('|')}',
    );
    return _resposta('p-novo', email);
  }

  @override
  Future<AcessoGerado?> novoLink(String uid) async {
    pedidos.add('link:$uid');
    return _resposta(uid, 'conta@escola.test');
  }
}

/// A conta criada vira `temAcesso` no aluno, como a API faz.
class FonteAcessos extends FonteMemoria {
  FonteAcessos(super.alunos);

  final List<FiltroAlunos> filtros = [];

  @override
  Future<PaginaAlunos> buscarPagina(FiltroAlunos f, {Object? depoisDe}) {
    filtros.add(f);
    return super.buscarPagina(f, depoisDe: depoisDe);
  }
}

class FonteProfessoresMemoria implements FonteProfessores {
  final List<Professor> professores = [
    Professor(
      idAuth: 'p1',
      nome: 'Maria Lima',
      email: 'maria@escola.test',
      matricula: 1,
      turmas: ['9º Ano A'],
      disciplinas: ['Matemática', 'Artes'],
    ),
  ];
  String? atualizado;

  @override
  Future<List<Professor>> listarProfessores() async => professores;

  @override
  Future<void> atualizarProfessor(
    String uid, {
    required List<String> turmas,
    required List<String> disciplinas,
  }) async {
    atualizado = '$uid:${turmas.join('|')}:${disciplinas.join('|')}';
  }
}

Aluno _aluno(String id, String nome, {bool temAcesso = false}) => Aluno(
  idAuth: id,
  matricula: 100,
  nomeCompleto: nome,
  email: '',
  turma: '9º Ano A',
  temAcesso: temAcesso,
);

Future<void> _montar(WidgetTester tester, Widget tela, Size tamanho) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: tela)));
  await tester.pumpAndSettle();
}

void main() {
  test('validação do e-mail', () {
    expect(emailValido('ana@familia.com.br'), isTrue);
    expect(emailValido(' ana@familia.com '), isTrue);
    for (final invalido in [
      '',
      'ana',
      'ana@familia',
      '@familia.com',
      'a b@c.d',
    ]) {
      expect(emailValido(invalido), isFalse, reason: invalido);
    }
  });

  group('acesso dos alunos', () {
    for (final (nome, tamanho) in [
      ('desktop', const Size(1440, 900)),
      ('celular', const Size(390, 844)),
    ]) {
      testWidgets('lista sem estourar a tela no $nome', (tester) async {
        final fonte = FonteAcessos([
          _aluno('a1', 'Ana Souza'),
          _aluno('a2', 'Bia Lima', temAcesso: true),
        ]);
        await _montar(
          tester,
          AcessoAlunosView(fonte: fonte, contas: ContasFalsas()),
          tamanho,
        );
        expect(find.text('Criar acesso'), findsOneWidget);
        expect(find.text('Novo link'), findsOneWidget);
        expect(find.text('Sem acesso'), findsOneWidget);
        expect(find.text('Com acesso'), findsOneWidget);
        expect(fonte.filtros.single.ordemAlfabetica, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('cria o acesso e mostra o link', (tester) async {
      final fonte = FonteAcessos([_aluno('a1', 'Ana Souza')]);
      final contas = ContasFalsas();
      await _montar(
        tester,
        AcessoAlunosView(fonte: fonte, contas: contas),
        const Size(1440, 900),
      );

      await tester.tap(find.text('Criar acesso'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'sem-arroba');
      await tester.tap(find.text('Criar acesso').last);
      await tester.pumpAndSettle();
      expect(find.text('Informe um e-mail válido'), findsOneWidget);
      expect(contas.pedidos, isEmpty);

      await tester.enterText(find.byType(TextFormField), 'ana@familia.test');
      await tester.tap(find.text('Criar acesso').last);
      await tester.pumpAndSettle();
      expect(contas.pedidos.single, 'aluno:a1:ana@familia.test');
      expect(find.text('https://exemplo.test/a1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('e-mail sugerido vem dos dados privados', (tester) async {
      final fonte = FonteAcessos([_aluno('a1', 'Ana Souza')]);
      fonte.privados['a1'] = const DadosPrivados(email: 'ana@familia.test');
      await _montar(
        tester,
        AcessoAlunosView(fonte: fonte, contas: ContasFalsas()),
        const Size(1440, 900),
      );
      await tester.tap(find.text('Criar acesso'));
      await tester.pumpAndSettle();
      expect(find.text('ana@familia.test'), findsOneWidget);
    });

    testWidgets('novo link e erro da API', (tester) async {
      final contas = ContasFalsas();
      final fonte = FonteAcessos([_aluno('a2', 'Bia Lima', temAcesso: true)]);
      await _montar(
        tester,
        AcessoAlunosView(fonte: fonte, contas: contas),
        const Size(1440, 900),
      );
      await tester.tap(find.text('Novo link'));
      await tester.pumpAndSettle();
      expect(contas.pedidos.single, 'link:a2');
      expect(find.text('https://exemplo.test/a2'), findsOneWidget);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      contas.falhar = true;
      await tester.tap(find.text('Novo link'));
      await tester.pumpAndSettle();
      expect(find.text('Já existe uma conta com este e-mail.'), findsOneWidget);
    });

    testWidgets('busca vai para a consulta', (tester) async {
      final fonte = FonteAcessos([
        _aluno('a1', 'Ana Souza'),
        _aluno('a2', 'Bia Lima'),
      ]);
      await _montar(
        tester,
        AcessoAlunosView(fonte: fonte, contas: ContasFalsas()),
        const Size(1440, 900),
      );
      await tester.enterText(find.byType(TextField), 'bia');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(fonte.filtros.last.busca, 'bia');
      expect(find.text('Bia Lima'), findsOneWidget);
      expect(find.text('Ana Souza'), findsNothing);
    });
  });

  group('professores', () {
    for (final (nome, tamanho) in [
      ('desktop', const Size(1440, 900)),
      ('celular', const Size(390, 844)),
    ]) {
      testWidgets('lista e formulário sem estourar a tela no $nome', (
        tester,
      ) async {
        await _montar(
          tester,
          ProfessoresView(
            fonte: FonteProfessoresMemoria(),
            contas: ContasFalsas(),
          ),
          tamanho,
        );
        expect(find.text('Maria Lima'), findsOneWidget);
        expect(find.textContaining('Matemática, Artes'), findsOneWidget);
        await tester.tap(find.text('Novo professor'));
        await tester.pumpAndSettle();
        expect(find.text('Criar conta'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('cria a conta com turmas e disciplinas', (tester) async {
      final contas = ContasFalsas();
      await _montar(
        tester,
        ProfessoresView(fonte: FonteProfessoresMemoria(), contas: contas),
        const Size(1440, 900),
      );
      await tester.tap(find.text('Novo professor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Criar conta'));
      await tester.pumpAndSettle();
      expect(find.text('Informe o nome do professor'), findsOneWidget);
      expect(contas.pedidos, isEmpty);

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'Rita Reis');
      await tester.enterText(campos.at(1), 'rita@escola.test');
      await tester.tap(find.text('9º Ano B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Geografia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Criar conta'));
      await tester.pumpAndSettle();

      expect(
        contas.pedidos.single,
        'professor:Rita Reis:rita@escola.test:9º Ano B:Geografia',
      );
      expect(find.text('https://exemplo.test/p-novo'), findsOneWidget);
    });

    testWidgets('edita turmas sem perder disciplina fora da lista da escola', (
      tester,
    ) async {
      final fonte = FonteProfessoresMemoria();
      await _montar(
        tester,
        ProfessoresView(fonte: fonte, contas: ContasFalsas()),
        const Size(1440, 900),
      );
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      expect(find.text('Criar conta'), findsNothing);
      expect(find.widgetWithText(FilterChip, 'Artes'), findsOneWidget);
      await tester.tap(find.text('8º Ano A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(fonte.atualizado, 'p1:9º Ano A|8º Ano A:Matemática|Artes');
    });
  });
}
