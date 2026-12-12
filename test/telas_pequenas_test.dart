// Telas de celular em vários tamanhos e com letra aumentada (acessibilidade).
// O teste falha se qualquer coisa estourar a tela ("RenderFlex overflowed").
//
// Tamanhos: 320 (celular pequeno), 360, 393 e 443 pontos de largura (um
// celular de 1220 px tem de 393 a 443, conforme a densidade), com letra de
// 100% até 200%, o máximo dos Androids novos.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/acessos_view.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/secretariaServices.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/tela_secretaria.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/barra_superior.dart';
import 'acessos_view_test.dart';
import 'painel_risco_test.dart' as pr;
import 'visao_geral_test.dart' as vg;
import 'package:sistema_tcc_final/telas/usuarioAluno/tela_aluno.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/painel_risco_alunos.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/tela_diretoria.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/listas_celular.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart'
    show Presenca;

/// Secretaria sem Firebase: 25 matrículas com nomes longos.
class _Sec extends Fake implements SecretariaServices {
  @override
  Stream<List<Map<String, dynamic>>> matriculasRecentes(int limite) =>
      Stream.value([
        for (var i = 0; i < 25; i++)
          {
            'nomeAluno': 'Maria Eduarda dos Santos Oliveira Cavalcanti $i',
            'turma': '3ª Série A',
            'nomeResponsavel': 'Francisco de Assis Pereira da Conceição',
            'status': i == 3 ? 'Aguardando documentos' : 'Confirmada',
          },
      ]);
  @override
  Future<bool> matricularAluno({
    required String nomeAluno,
    required String cpf,
    String? email,
    required String dataNascimento,
    required String turma,
    required String nomeResponsavel,
    required String telefoneResponsavel,
    FaixaRenda? faixaRenda,
  }) async => true;
}

const _tamanhos = [
  ('320x568 1.0', Size(320, 568), 1.0),
  ('360x640 1.3', Size(360, 640), 1.3),
  ('393x873 1.0', Size(393, 873), 1.0),
  ('443x986 1.3', Size(443, 986), 1.3),
  ('360x640 1.5', Size(360, 640), 1.5),
  ('412x915 2.0', Size(412, 915), 2.0),
];

Future<void> montar(WidgetTester t, Size s, double letra, Widget w) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    MaterialApp(
      theme: EstilosApp.temaDoApp(),
      home: Scaffold(body: w),
    ),
  );
  await t.pumpAndSettle();
}

/// Depois de montar e interagir: nada estourou.
void semEstouro(WidgetTester t) => expect(t.takeException(), isNull);

Aluno aluno(String id, String nome, {bool acesso = false}) => Aluno(
  idAuth: id,
  matricula: 2026000123,
  nomeCompleto: nome,
  email: '',
  turma: '3ª Série A',
  temAcesso: acesso,
);

void main() {
  for (final (n, s, l) in _tamanhos) {
    testWidgets('barra superior ($n)', (t) async {
      await montar(
        t,
        s,
        l,
        Column(
          children: [
            for (final titulo in [
              'Gerenciamento de Professores',
              'Gestão de Matrículas',
              'Visão Geral do Sistema',
            ])
              BarraSuperior(
                titulo: titulo,
                desktop: false,
                aoTocarMenu: () {},
                cargo: 'Direção',
                inicialPadrao: 'D',
                nome: 'Ana',
              ),
          ],
        ),
      );
      semEstouro(t);
    });
    testWidgets('secretaria: matrícula com erros e lista ($n)', (t) async {
      await montar(
        t,
        s,
        l,
        TelaSecretaria(activeSection: 'matriculas', servico: _Sec()),
      );
      await t.scrollUntilVisible(
        find.text('Confirmar Matrícula'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.text('Confirmar Matrícula'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.textContaining('Carregar mais'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      semEstouro(t);
    });
    testWidgets('secretaria: acesso dos alunos e janela ($n)', (t) async {
      await montar(
        t,
        s,
        l,
        AcessoAlunosView(
          fonte: FonteAcessos([
            aluno('a1', 'Maria Eduarda dos Santos Oliveira Cavalcanti'),
            aluno('a2', 'Bia Lima', acesso: true),
          ]),
          contas: ContasFalsas(),
        ),
      );
      await t.tap(find.text('Criar acesso').first);
      await t.pumpAndSettle();
      semEstouro(t);
    });
    testWidgets('secretaria: professores e formulário ($n)', (t) async {
      await montar(
        t,
        s,
        l,
        ProfessoresView(
          fonte: FonteProfessoresMemoria([
            Professor(
              idAuth: 'p1',
              nome: 'Francisco de Assis Pereira da Conceição',
              email: 'francisco.assis.pereira@escolaestadual.edu.br',
              matricula: 1,
              turmas: [
                '1ª Série A',
                '1ª Série B',
                '2ª Série A',
                '3ª Série A',
                '3ª Série B',
              ],
              disciplinas: ['Matemática', 'Biologia', 'Educação Física'],
              temAcesso: false,
            ),
            Professor(
              idAuth: 'p2',
              nome: 'Ana Dias',
              email: 'ana@escola.test',
              matricula: 2,
              turmas: ['3ª Série A'],
              disciplinas: ['Artes'],
              temAcesso: true,
            ),
          ]),
          contas: ContasFalsas(),
        ),
      );
      await t.tap(find.text('Novo professor'));
      await t.pumpAndSettle();
      semEstouro(t);
    });
  }

  for (final (n, s, l) in _tamanhos) {
    testWidgets('direção: painel de risco ($n)', (t) async {
      await montar(
        t,
        s,
        l,
        PainelRiscoAlunos(
          fonte: pr.FonteMemoria(pr.gerarAlunos(30)),
          usarApi: false,
        ),
      );
      semEstouro(t);
    });
    testWidgets('direção: visão geral ($n)', (t) async {
      await montar(
        t,
        s,
        l,
        TelaDiretoria(
          activeSection: 'visao-geral',
          bancoDados: vg.BancoFalso(),
        ),
      );
      await t.drag(find.byType(Scrollable).first, const Offset(0, -1500));
      await t.pumpAndSettle();
      semEstouro(t);
    });
    testWidgets('aluno: boletim ($n)', (t) async {
      SubjectGrade d(String nome, List<double> notas, {bool enc = false}) =>
          SubjectGrade(
            nome,
            notas,
            mediaDasNotasLancadas(notas),
            SituacaoDisciplina.de(notas),
            encerrada: enc,
          );
      await montar(
        t,
        s,
        l,
        SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: GradeTableWidget(
            subjects: [
              d('Língua Portuguesa e Literatura Brasileira', [
                8.5,
                7.5,
                8.0,
                9.0,
              ]),
              d('Matemática', [6.0, 6.5, 6.0, 7.0]),
              d('Educação Física', [4.5, 5.0, 4.0, 4.5]),
              d('Arte', [7.0, 0, 0, 0], enc: true),
            ],
          ),
        ),
      );
      semEstouro(t);
    });
    testWidgets('professor: lançar notas ($n)', (t) async {
      final c = {
        'a1': TextEditingController(text: '12'),
        'a2': TextEditingController(),
      };
      await montar(
        t,
        s,
        l,
        SingleChildScrollView(
          child: ListaNotasCelular(
            alunos: const [
              {
                'uid': 'a1',
                'nome': 'Maria Eduarda dos Santos Oliveira Cavalcanti',
                'matricula': 2026000123,
                'notas': [0.0],
              },
              {
                'uid': 'a2',
                'nome': 'Bia',
                'matricula': 1,
                'notas': [7.0],
              },
            ],
            controladores: c,
          ),
        ),
      );
      semEstouro(t);
    });
    testWidgets('professor: chamada ($n)', (t) async {
      await montar(
        t,
        s,
        l,
        SingleChildScrollView(
          child: ListaChamadaCelular(
            alunos: [
              Aluno(
                idAuth: 'a1',
                matricula: 2026000123,
                nomeCompleto: 'Maria Eduarda dos Santos Oliveira Cavalcanti',
                email: '',
                turma: '3ª Série A',
                frequencia: 68,
                aulasRegistradas: 125,
              ),
            ],
            presencas: const {'a1': Presenca.presente},
            aoMarcar: (_, _) {},
          ),
        ),
      );
      semEstouro(t);
    });
  }
}
