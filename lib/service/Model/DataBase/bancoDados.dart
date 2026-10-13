import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart';
import 'package:sistema_tcc_final/service/perfis.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';

// ============================================================================
// SERVIÇO DE BANCO DE DADOS
// ============================================================================
// O risco de evasão NÃO é calculado nem gravado aqui: o app pede o cálculo à
// API de IA (lib/api/api_ia.dart), que lê o aluno e grava o resultado.
class BancoDados {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String colecaoGeral = 'DBSistemaTCC';
  static const String colecaoAlunos = 'alunos';
  static const String colecaoProfessores = 'professores';
  static const String colecaoFuncionarios = 'funcionarios';
  static const String subColecaoDisciplinas = 'disciplinas';
  static const String colecaoOcorrencias = 'ocorrencias';
  static const String colecaoMatriculas = 'matriculas';

  // =========================================================================
  // SISTEMA DE CACHE EM MEMÓRIA
  // =========================================================================
  List<Aluno>? _cacheAlunos;
  DateTime? _ultimaAtualizacaoAlunos;

  List<Professor>? _cacheProfessores;
  DateTime? _ultimaAtualizacaoProfessores;

  final Duration _tempoValidadeCache = const Duration(minutes: 15);

  void limparCache() {
    _cacheAlunos = null;
    _cacheProfessores = null;
  }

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
      _cacheAlunos = null;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar aluno: $e");
    }
  }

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

  /// Uma única consulta: o documento do aluno já traz média, frequência e risco.
  Future<List<Aluno>> listarAlunos({bool forcarAtualizacao = false}) async {
    if (!forcarAtualizacao &&
        _cacheAlunos != null &&
        _ultimaAtualizacaoAlunos != null &&
        DateTime.now().difference(_ultimaAtualizacaoAlunos!) <
            _tempoValidadeCache) {
      return _cacheAlunos!;
    }

    try {
      final snapshot = await _db.collection(colecaoAlunos).get();
      final lista = snapshot.docs
          .map((doc) => Aluno.fromMap(doc.data(), doc.id))
          .toList();
      _cacheAlunos = lista;
      _ultimaAtualizacaoAlunos = DateTime.now();
      return lista;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao listar alunos: $e");
      return _cacheAlunos ?? [];
    }
  }

  /// Muda a situação de matrícula. O rótulo para a IA só existe quando o
  /// desfecho é conhecido (Evadido = 1, Concluído = 0); transferência não é evasão.
  Future<void> atualizarSituacaoAluno(String alunoId, String status) async {
    await _db.collection(colecaoAlunos).doc(alunoId).update({
      'statusMatricula': status,
      'evadiu_historico': StatusMatricula.rotuloParaIA(status),
      'situacaoAtualizadaEm': FieldValue.serverTimestamp(),
    });
    limparCache();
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

  Future<Map<String, dynamic>?> buscarFuncionarioCompleto(
    String uidAuth,
  ) async {
    try {
      DocumentSnapshot docGeral = await _db
          .collection(colecaoGeral)
          .doc(uidAuth)
          .get();
      if (!docGeral.exists) return null;

      var dadosGeral = docGeral.data() as Map<String, dynamic>;
      String perfil = (dadosGeral['perfil']?.toString() ?? '').toLowerCase();

      String colecaoAlvo = colecaoFuncionarios;
      if (perfil.contains('professor')) {
        colecaoAlvo = colecaoProfessores;
      }

      DocumentSnapshot docEspecifico = await _db
          .collection(colecaoAlvo)
          .doc(uidAuth)
          .get();

      if (docEspecifico.exists) {
        var dadosEspecificos = docEspecifico.data() as Map<String, dynamic>;

        return {
          ...dadosGeral,
          ...dadosEspecificos,
          'idAuth': uidAuth,
          'telefone':
              dadosEspecificos['telefone']?.toString() ?? 'Não informado',
          'perfil':
              dadosEspecificos['perfil']?.toString() ??
              dadosGeral['perfil']?.toString() ??
              'Funcionário',
        };
      }

      return dadosGeral;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar funcionário completo: $e");
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> listarTodosFuncionariosCompletos() async {
    try {
      QuerySnapshot snapshotGeral = await _db.collection(colecaoGeral).get();
      List<Map<String, dynamic>> listaCompleta = [];

      for (var doc in snapshotGeral.docs) {
        var dados = doc.data() as Map<String, dynamic>;
        if (perfilCanonico(dados['perfil']) != perfilAluno) {
          var detalheCompleto = await buscarFuncionarioCompleto(doc.id);
          if (detalheCompleto != null) {
            listaCompleta.add(detalheCompleto);
          }
        }
      }
      return listaCompleta;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao listar funcionários completos: $e");
      return [];
    }
  }

  /// Uma única consulta: o documento do professor já tem nome, e-mail e disciplinas.
  Future<List<Professor>> listarProfessores({
    bool forcarAtualizacao = false,
  }) async {
    if (!forcarAtualizacao &&
        _cacheProfessores != null &&
        _ultimaAtualizacaoProfessores != null &&
        DateTime.now().difference(_ultimaAtualizacaoProfessores!) <
            _tempoValidadeCache) {
      return _cacheProfessores!;
    }

    try {
      final snapshot = await _db.collection(colecaoProfessores).get();
      final lista = snapshot.docs
          .map((doc) => Professor.fromMap(doc.data(), doc.id))
          .toList();
      _cacheProfessores = lista;
      _ultimaAtualizacaoProfessores = DateTime.now();
      return lista;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao listar professores: $e");
      return _cacheProfessores ?? [];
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
    limparCache();
    return media;
  }

  // =========================================================================
  // INDICADORES DO PAINEL (calculados na hora, sem contadores no cliente)
  // =========================================================================
  Future<int> contarOcorrencias() async {
    try {
      final agregado = await _db.collection(colecaoOcorrencias).count().get();
      return agregado.count ?? 0;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao contar ocorrências: $e");
      return 0;
    }
  }

  Map<String, double> calcularDesempenhoPorTurma(List<Aluno> alunos) {
    Map<String, List<double>> mediasPorTurma = {};

    for (var aluno in alunos.where((a) => a.estaAtivo)) {
      final media = aluno.mediaGeral;
      if (media == null) continue;
      final turma = aluno.turma.isNotEmpty ? aluno.turma : 'Sem Turma';
      mediasPorTurma.putIfAbsent(turma, () => []).add(media);
    }

    Map<String, double> desempenhoFinal = {};
    mediasPorTurma.forEach((turma, medias) {
      double somaMedias = medias.reduce((a, b) => a + b);
      desempenhoFinal[turma] = somaMedias / medias.length;
    });

    return desempenhoFinal;
  }

  /// Matrículas registradas pela secretaria em cada mês do ano.
  Future<List<int>> buscarEvolucaoMatriculas(String ano) async {
    final meses = List<int>.filled(12, 0);
    try {
      final inicio = DateTime(int.parse(ano));
      final fim = DateTime(int.parse(ano) + 1);
      final snapshot = await _db
          .collection(colecaoMatriculas)
          .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
          .where('data', isLessThan: Timestamp.fromDate(fim))
          .get();
      for (final doc in snapshot.docs) {
        final data = doc.data()['data'];
        if (data is Timestamp) meses[data.toDate().month - 1]++;
      }
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar evolução de matrículas: $e");
    }
    return meses;
  }
}
