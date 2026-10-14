import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/service/perfis.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';

/// Alunos ativos e média geral de uma turma (documento calculado pela API).
class ResumoTurma {
  final String turma;
  final int alunosAtivos;
  final int alunosComNota;
  final double? media;

  const ResumoTurma({
    required this.turma,
    required this.alunosAtivos,
    required this.alunosComNota,
    this.media,
  });
}

/// Tudo o que a visão geral da diretoria mostra, sem baixar os alunos.
class IndicadoresPainel {
  final ContagemRisco risco;
  final int professores;
  final int ocorrencias;
  final List<ResumoTurma> turmas;
  final List<int> matriculasPorMes;

  const IndicadoresPainel({
    required this.risco,
    required this.professores,
    required this.ocorrencias,
    required this.turmas,
    required this.matriculasPorMes,
  });

  Map<String, double> get mediaPorTurma => {
    for (final t in turmas)
      if (t.media != null) t.turma: t.media!,
  };

  /// Média ponderada pelo número de alunos com nota em cada turma.
  double? get mediaGeral {
    final comNota = turmas.where((t) => t.media != null && t.alunosComNota > 0);
    final alunos = comNota.fold<int>(0, (s, t) => s + t.alunosComNota);
    if (alunos == 0) return null;
    return comNota.fold<double>(0, (s, t) => s + t.media! * t.alunosComNota) /
        alunos;
  }
}

// ============================================================================
// SERVIÇO DE BANCO DE DADOS
// ============================================================================
// O risco de evasão NÃO é calculado nem gravado aqui: o app pede o cálculo à
// API de IA (lib/api/api_ia.dart), que lê o aluno e grava o resultado.
//
// Escala: nenhuma tela baixa a coleção inteira de alunos. Listas são paginadas
// no servidor e os indicadores usam `count()` (disponível em web, Android e
// Windows) ou o resumo por turma que a API mantém.
class BancoDados implements FonteAlunos {
  // late: só acessa o Firebase no primeiro uso (permite testar as telas)
  late final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String colecaoGeral = 'DBSistemaTCC';
  static const String colecaoAlunos = 'alunos';
  static const String colecaoProfessores = 'professores';
  static const String colecaoFuncionarios = 'funcionarios';
  static const String subColecaoDisciplinas = 'disciplinas';
  static const String colecaoOcorrencias = 'ocorrencias';
  static const String colecaoMatriculas = 'matriculas';
  static const String colecaoResumoTurmas = 'estatisticas_turmas';

  // =========================================================================
  // GESTÃO DE USUÁRIO GLOBAL
  // =========================================================================
  Future<void> salvarUsuarioGlobal({
    required String uid,
    required String? email,
    required String? perfil,
    required String? nome,
  }) async {
    try {
      await _db.collection(colecaoGeral).doc(uid).set({
        'nome': nome ?? 'Sem Nome',
        'email': email ?? '',
        // Sempre a forma canônica: o login e as regras do Firestore dependem dela
        'perfil': perfilCanonico(perfil) ?? perfil ?? 'Indefinido',
        'criadoEm': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) print("Erro ao salvar usuário global: $e");
      throw Exception("Falha ao salvar dados do usuário.");
    }
  }

  // =========================================================================
  // GESTÃO DE ALUNOS
  // =========================================================================
  Future<void> salvarAluno(String uidAuth, Aluno aluno) async {
    try {
      // merge + sem nulos: nunca apaga desfecho, risco ou contadores já gravados
      final dados = aluno.toMap()..removeWhere((_, valor) => valor == null);
      dados['nomeBusca'] = normalizarBusca(aluno.getNomeCompleto);
      await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .set(dados, SetOptions(merge: true));

      await salvarUsuarioGlobal(
        uid: uidAuth,
        email: aluno.email,
        perfil: perfilAluno,
        nome: aluno.getNomeCompleto,
      );

      if (kDebugMode) print("✅ Aluno ${aluno.getNomeCompleto} sincronizado!");
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar aluno: $e");
    }
  }

  @override
  Future<Aluno?> buscarAluno(String uidAuth) async {
    try {
      final doc = await _db.collection(colecaoAlunos).doc(uidAuth).get();
      if (!doc.exists) return null;
      return Aluno.fromMap(doc.data()!, doc.id);
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar aluno: $e");
      return null;
    }
  }

  /// Muda a situação de matrícula. O rótulo para a IA só existe quando o
  /// desfecho é conhecido (Evadido = 1, Concluído = 0); transferência não é evasão.
  @override
  Future<void> atualizarSituacaoAluno(String alunoId, String status) async {
    await _db.collection(colecaoAlunos).doc(alunoId).update({
      'statusMatricula': status,
      'evadiu_historico': StatusMatricula.rotuloParaIA(status),
      'situacaoAtualizadaEm': FieldValue.serverTimestamp(),
    });
  }

  // =========================================================================
  // CONSULTAS PAGINADAS (painel de risco)
  // =========================================================================
  Query<Map<String, dynamic>> _alunosFiltrados(FiltroAlunos filtro) {
    Query<Map<String, dynamic>> consulta = _db.collection(colecaoAlunos);
    if (filtro.somenteAtivos) {
      consulta = consulta.where(
        'statusMatricula',
        isEqualTo: StatusMatricula.ativo,
      );
    }
    if (filtro.turma != null) {
      consulta = consulta.where('turma', isEqualTo: filtro.turma);
    }
    return consulta;
  }

  /// 50 alunos por vez, já ordenados por risco no servidor (índices em
  /// firestore.indexes.json). Com busca: prefixo do nome ou matrícula exata.
  @override
  Future<PaginaAlunos> buscarPagina(
    FiltroAlunos filtro, {
    Object? depoisDe,
  }) async {
    const limite = FonteAlunos.tamanhoPagina;
    final termo = normalizarBusca(filtro.busca);
    Query<Map<String, dynamic>> consulta;

    if (RegExp(r'^\d+$').hasMatch(termo)) {
      // Matrícula: número (cadastros novos) ou texto (cadastros antigos)
      final snap = await _db
          .collection(colecaoAlunos)
          .where('matricula', whereIn: [int.parse(termo), termo])
          .limit(limite)
          .get();
      return PaginaAlunos(
        alunos: snap.docs.map((d) => Aluno.fromMap(d.data(), d.id)).toList(),
      );
    } else if (termo.isNotEmpty) {
      consulta = _db.collection(colecaoAlunos);
      if (filtro.somenteAtivos) {
        consulta = consulta.where(
          'statusMatricula',
          isEqualTo: StatusMatricula.ativo,
        );
      }
      consulta = consulta
          .where('nomeBusca', isGreaterThanOrEqualTo: termo)
          .where('nomeBusca', isLessThan: '$termo')
          .orderBy('nomeBusca');
    } else {
      consulta = _alunosFiltrados(filtro);
      if (filtro.nivel != null) {
        consulta = consulta.where(
          'classificacaoRisco',
          isEqualTo: filtro.nivel!.rotulo,
        );
      }
      consulta = consulta.orderBy('riscoEvasao', descending: true);
    }

    if (depoisDe is DocumentSnapshot) {
      consulta = consulta.startAfterDocument(depoisDe);
    }
    final snap = await consulta.limit(limite).get();
    return PaginaAlunos(
      alunos: snap.docs.map((d) => Aluno.fromMap(d.data(), d.id)).toList(),
      cursor: snap.docs.isEmpty ? null : snap.docs.last,
      temMais: snap.docs.length == limite,
    );
  }

  Future<int> _contar(Query<Map<String, dynamic>> consulta) async =>
      (await consulta.count().get()).count ?? 0;

  /// Contagens no servidor: custo de ~1 leitura por 1.000 alunos contados.
  @override
  Future<ContagemRisco> contarPorNivel(FiltroAlunos filtro) async {
    final base = _alunosFiltrados(filtro);
    // Mesmo filtro de turma, sem o de situação: mostra quem está sem situação
    final todos = _alunosFiltrados(filtro.copiar(somenteAtivos: false));
    final resultados = await Future.wait([
      _contar(base),
      for (final nivel in NivelRisco.values)
        _contar(base.where('classificacaoRisco', isEqualTo: nivel.rotulo)),
      if (filtro.somenteAtivos) ...[
        _contar(todos),
        _contar(todos.where('statusMatricula', whereIn: StatusMatricula.todos)),
      ],
    ]);
    final n = NivelRisco.values.length;
    return ContagemRisco(
      total: resultados.first,
      porNivel: {
        for (var i = 0; i < n; i++) NivelRisco.values[i]: resultados[i + 1],
      },
      semSituacao: filtro.somenteAtivos
          ? resultados[n + 1] - resultados[n + 2]
          : 0,
    );
  }

  /// Turmas da configuração da escola + as que aparecem no resumo da API.
  @override
  Future<List<String>> listarTurmas() async {
    final turmas = {...turmasDaEscola};
    try {
      turmas.addAll((await buscarResumoTurmas()).map((r) => r.turma));
    } catch (_) {
      // Sem resumo ainda: usa só a configuração
    }
    return turmas.toList()..sort();
  }

  // =========================================================================
  // GESTÃO DE PROFESSORES E FUNCIONÁRIOS
  // =========================================================================
  Future<void> salvarProfessor(String uidAuth, Professor professor) async {
    try {
      await _db.collection(colecaoProfessores).doc(uidAuth).set({
        'nome': professor.nome ?? 'Sem Nome',
        'email': professor.email ?? '',
        'telefone': professor.telefone ?? '',
        'matricula': professor.matricula,
        'disciplinas': professor.disciplinas,
      }, SetOptions(merge: true)); // merge: não apaga as turmas já vinculadas

      await salvarUsuarioGlobal(
        uid: uidAuth,
        email: professor.email,
        perfil: perfilProfessor,
        nome: professor.nome,
      );

      if (kDebugMode) print("✅ Professor ${professor.nome} sincronizado!");
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar professor: $e");
    }
  }

  Future<void> salvarFuncionario(
    String uidAuth,
    Funcionario funcionario,
  ) async {
    try {
      await _db.collection(colecaoFuncionarios).doc(uidAuth).set({
        'nome': funcionario.nome ?? 'Sem Nome',
        'email': funcionario.email ?? '',
        'telefone': funcionario.telefone ?? '',
        'matricula': funcionario.matricula,
        'perfil': funcionario.perfil ?? 'Funcionário', // rótulo de exibição
      }, SetOptions(merge: true));

      // O perfil de acesso é o canônico ('direcao'), não o rótulo ('Diretor'):
      // antes o rótulo sobrescrevia o perfil e o login deixava de reconhecê-lo.
      await salvarUsuarioGlobal(
        uid: uidAuth,
        email: funcionario.email,
        perfil: perfilCanonico(funcionario.perfil) ?? funcionario.perfil,
        nome: funcionario.nome,
      );

      if (kDebugMode) print("✅ Funcionário ${funcionario.nome} sincronizado!");
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar funcionário: $e");
    }
  }

  /// Equipe da escola: duas consultas (professores e funcionários), sem ler os
  /// perfis de todos os usuários nem fazer uma leitura extra por pessoa.
  Future<List<Map<String, dynamic>>> listarTodosFuncionariosCompletos() async {
    try {
      final resultados = await Future.wait([
        _db.collection(colecaoProfessores).get(),
        _db.collection(colecaoFuncionarios).get(),
      ]);
      Map<String, dynamic> pessoa(
        QueryDocumentSnapshot<Map<String, dynamic>> doc,
        String perfilPadrao,
      ) {
        final dados = doc.data();
        return {
          ...dados,
          'idAuth': doc.id,
          'nome': dados['nome']?.toString() ?? 'Sem Nome',
          'email': dados['email']?.toString() ?? '',
          'telefone': dados['telefone']?.toString() ?? 'Não informado',
          'perfil': dados['perfil']?.toString() ?? perfilPadrao,
        };
      }

      return [
        ...resultados[0].docs.map((d) => pessoa(d, 'Professor')),
        ...resultados[1].docs.map((d) => pessoa(d, 'Funcionário')),
      ]..sort((a, b) => '${a['nome']}'.compareTo('${b['nome']}'));
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao listar a equipe: $e");
      return [];
    }
  }

  // =========================================================================
  // GESTÃO DE DISCIPLINAS E NOTAS
  // =========================================================================
  Future<void> atualizarDisciplina(
    String uidAuth,
    String nomeDisciplina,
    List<double> novasNotas,
  ) async {
    try {
      QuerySnapshot querySnapshot = await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .collection(subColecaoDisciplinas)
          .where('nome', isEqualTo: nomeDisciplina)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        DocumentReference docRef = querySnapshot.docs.first.reference;
        await docRef.update({'notas': novasNotas});
      }

      await recalcularMediaGeral(uidAuth);
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao atualizar disciplina: $e");
    }
  }

  Future<void> adicionarDisciplina(
    String uidAuth,
    String nomeDisciplina,
  ) async {
    try {
      await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .collection(subColecaoDisciplinas)
          .doc(nomeDisciplina)
          .set({
            'nome': nomeDisciplina,
            'notas': [0.0, 0.0, 0.0, 0.0],
          });
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao adicionar disciplina: $e");
    }
  }

  /// Recalcula `notaMediaGeral` a partir das notas lançadas em todas as
  /// disciplinas (0,0 = bimestre ainda sem nota, não entra na média).
  Future<double?> recalcularMediaGeral(String alunoId) async {
    final aluno = _db.collection(colecaoAlunos).doc(alunoId);
    final disciplinas = await aluno.collection(subColecaoDisciplinas).get();
    final notas = <double>[
      for (final doc in disciplinas.docs)
        ...((doc.data()['notas'] as List?) ?? const []).whereType<num>().map(
          (n) => n.toDouble(),
        ),
    ];
    final media = mediaDasNotasLancadas(notas);
    await aluno.update({
      'notaMediaGeral': media == null
          ? FieldValue.delete()
          : double.parse(media.toStringAsFixed(2)),
      'notaAtualizadaEm': FieldValue.serverTimestamp(),
    });
    return media;
  }

  // =========================================================================
  // INDICADORES DO PAINEL (contagens no servidor, sem baixar documentos)
  // =========================================================================
  Future<int> contarOcorrencias() =>
      _contar(_db.collection(colecaoOcorrencias));

  Future<int> contarProfessores() =>
      _contar(_db.collection(colecaoProfessores));

  /// Resumo por turma gravado pela API (a média por agregação não existe no
  /// Firestore do Windows desktop, por isso é calculada no servidor).
  Future<List<ResumoTurma>> buscarResumoTurmas() async {
    final snap = await _db.collection(colecaoResumoTurmas).get();
    return snap.docs.map((doc) {
      final d = doc.data();
      return ResumoTurma(
        turma: '${d['turma'] ?? doc.id}',
        alunosAtivos: (d['alunosAtivos'] as num?)?.toInt() ?? 0,
        alunosComNota: (d['alunosComNota'] as num?)?.toInt() ?? 0,
        media: (d['media'] as num?)?.toDouble(),
      );
    }).toList()..sort((a, b) => a.turma.compareTo(b.turma));
  }

  /// Matrículas registradas pela secretaria em cada mês (12 contagens).
  Future<List<int>> contarMatriculasPorMes(int ano) => Future.wait([
    for (var mes = 1; mes <= 12; mes++)
      _contar(
        _db
            .collection(colecaoMatriculas)
            .where(
              'data',
              isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime(ano, mes)),
            )
            .where(
              'data',
              isLessThan: Timestamp.fromDate(DateTime(ano, mes + 1)),
            ),
      ),
  ]);

  Future<IndicadoresPainel> carregarIndicadoresPainel(int ano) async {
    final resultados = await Future.wait<Object>([
      contarPorNivel(const FiltroAlunos()),
      contarProfessores(),
      contarOcorrencias(),
      buscarResumoTurmas(),
      contarMatriculasPorMes(ano),
    ]);
    return IndicadoresPainel(
      risco: resultados[0] as ContagemRisco,
      professores: resultados[1] as int,
      ocorrencias: resultados[2] as int,
      turmas: resultados[3] as List<ResumoTurma>,
      matriculasPorMes: resultados[4] as List<int>,
    );
  }
}
