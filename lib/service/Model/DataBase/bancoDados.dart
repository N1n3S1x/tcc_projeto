import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart';

// ============================================================================
// SERVIÇO DE BANCO DE DADOS (Tratamento Rigoroso de String?)
// ============================================================================
class BancoDados {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String colecaoGeral = 'DBSistemaTCC';
  static const String colecaoAlunos = 'alunos';
  static const String colecaoProfessores = 'professores';
  static const String colecaoFuncionarios = 'funcionarios';
  static const String subColecaoDisciplinas = 'disciplinas';

  // =========================================================================
  // SISTEMA DE CACHE EM MEMÓRIA (Otimização de Performance e Custos)
  // =========================================================================
  List<Aluno>? _cacheAlunos;
  DateTime? _ultimaAtualizacaoAlunos;

  List<Professor>? _cacheProfessores;
  DateTime? _ultimaAtualizacaoProfessores;

  // Define o tempo que os dados ficam salvos sem precisar ir à internet (Ex: 5 minutos)
  final Duration _tempoValidadeCache = const Duration(minutes: 5);

  // Limpa os caches (Útil para forçar atualização ou botão "Atualizar")
  void limparCache() {
    _cacheAlunos = null;
    _cacheProfessores = null;
  }

  // Salva os dados básicos do usuário na Coleção Geral (Garante que nada seja nulo)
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
        'perfil': perfil ?? 'Indefinido',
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
      // 1. Salva os dados acadêmicos com tratamento de nulos
      await _db.collection(colecaoAlunos).doc(uidAuth).set({
        'nome': aluno.getNomeCompleto,
        'email': aluno.email ?? '',
        'telefone': aluno.getTelefone ?? '', // Tratamento do String?
        'matricula': aluno.getMatricula,
        'notas': aluno.getNotas,
        'faltas': aluno.getFaltas,
        'frequencia': aluno.getFrequencia,
        'renda': aluno.getRenda,
        'riscoEvasao': aluno.getRiscoEvasao,
        'turma': aluno.getTurma ?? 'Sem Turma', // Tratamento do String?
      });

      // 2. Garante o registro na coleção geral
      await salvarUsuarioGlobal(
        uid: uidAuth,
        email: aluno.email,
        perfil: 'aluno',
        nome: aluno.getNomeCompleto,
      );

      if (kDebugMode) print("✅ Aluno ${aluno.getNomeCompleto} sincronizado!");

      _cacheAlunos =
          null; // Invalida o cache para forçar a atualização na próxima tela
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao salvar aluno: $e");
    }
  }

  Future<Aluno?> buscarAluno(String uidAuth) async {
    try {
      DocumentSnapshot docGeral = await _db
          .collection(colecaoGeral)
          .doc(uidAuth)
          .get();
      DocumentSnapshot docAluno = await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .get();

      if (!docAluno.exists) return null;

      var dadosAluno = docAluno.data() as Map<String, dynamic>;
      var dadosGeral = docGeral.exists
          ? docGeral.data() as Map<String, dynamic>
          : {};

      // =======================================================
      // BUSCA AS NOTAS DIRETAMENTE DA SUBCOLEÇÃO "disciplinas"
      // =======================================================
      List<double> todasAsNotas = [];
      try {
        QuerySnapshot disciplinasSnapshot = await _db
            .collection(colecaoAlunos)
            .doc(uidAuth)
            .collection(subColecaoDisciplinas)
            .get();

        for (var docDisc in disciplinasSnapshot.docs) {
          var discData = docDisc.data() as Map<String, dynamic>;
          if (discData['notas'] != null) {
            List<double> notasDisc = List<double>.from(discData['notas']);
            todasAsNotas.addAll(
              notasDisc,
            ); // Junta todas as notas de todas as matérias
          }
        }
      } catch (e) {
        if (kDebugMode)
          print(
            "⚠️ Erro ao buscar subcoleção de disciplinas para o aluno $uidAuth: $e",
          );
      }
      // =======================================================

      double? riscoConvertido;
      var riscoRaw = dadosAluno['riscoEvasao'];

      if (riscoRaw != null) {
        if (riscoRaw is num) {
          riscoConvertido = riscoRaw.toDouble();
        } else {
          String riscoStr = riscoRaw.toString().trim().toLowerCase();
          if (riscoStr.contains('baixo')) {
            riscoConvertido = 0.0;
          } else if (riscoStr.contains('alto')) {
            riscoConvertido = 1.0;
          } else {
            riscoConvertido = 0.5;
          }
        }
      }

      return Aluno(
        idAuth: uidAuth,
        matricula: dadosAluno['matricula'] != null
            ? int.tryParse(dadosAluno['matricula'].toString()) ?? 0
            : 0,
        nomeCompleto:
            (dadosGeral['nome'] ?? dadosAluno['nome'] ?? 'Nome não cadastrado')
                .toString(),
        email: (dadosGeral['email'] ?? dadosAluno['email'] ?? '').toString(),
        telefone: dadosAluno['telefone']?.toString() ?? '',
        frequencia: (dadosAluno['frequencia'] ?? 0.0).toDouble(),

        // Atribui a lista consolidada puxada da subcoleção de disciplinas!
        notas: todasAsNotas,

        faltas: dadosAluno['faltas'] != null
            ? int.tryParse(dadosAluno['faltas'].toString()) ?? 0
            : 0,
        renda: (dadosAluno['renda'] ?? 0.0).toDouble(),
        riscoEvasao: riscoConvertido,
        turma: dadosAluno['turma']?.toString() ?? 'Sem Turma',
      );
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar aluno unificado: $e");
      return null;
    }
  }

  Future<List<Aluno>> listarAlunos({bool forcarAtualizacao = false}) async {
    // 1. VERIFICA O CACHE: Se não for forçado, se houver cache e se não estiver vencido
    if (!forcarAtualizacao &&
        _cacheAlunos != null &&
        _ultimaAtualizacaoAlunos != null) {
      if (DateTime.now().difference(_ultimaAtualizacaoAlunos!) <
          _tempoValidadeCache) {
        if (kDebugMode)
          print(
            "⚡ Retornando ${_cacheAlunos!.length} Alunos da MEMÓRIA CACHE (Super Rápido!)",
          );
        return _cacheAlunos!;
      }
    }

    // 2. SE O CACHE ESTIVER VAZIO OU VENCIDO, BUSCA NO FIREBASE
    try {
      if (kDebugMode)
        print("🌐 Buscando Alunos no FIREBASE (Consumindo requisição)...");
      QuerySnapshot snapshotAlunos = await _db.collection(colecaoAlunos).get();
      List<Aluno> listaCompleta = [];

      for (var doc in snapshotAlunos.docs) {
        Aluno? aluno = await buscarAluno(doc.id);
        if (aluno != null) listaCompleta.add(aluno);
      }

      // 3. SALVA O RESULTADO NO CACHE PARA A PRÓXIMA VEZ
      _cacheAlunos = listaCompleta;
      _ultimaAtualizacaoAlunos = DateTime.now();

      return listaCompleta;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao listar alunos: $e");
      return _cacheAlunos ??
          []; // Se der erro de internet, tenta devolver o cache antigo como emergência
    }
  }

  // =========================================================================
  // GESTÃO DE PROFESSORES E FUNCIONÁRIOS
  // =========================================================================

  Future<void> salvarProfessor(String uidAuth, Professor professor) async {
    try {
      await _db.collection(colecaoProfessores).doc(uidAuth).set({
        'nome': professor.nome ?? 'Sem Nome',
        'email': professor.email ?? '',
        'telefone': professor.telefone ?? '', // Tratamento do String?
        'matricula': professor.matricula,
        'disciplinas': professor.disciplinas,
      });

      await salvarUsuarioGlobal(
        uid: uidAuth,
        email: professor.email,
        perfil: 'professor',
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
        'telefone': funcionario.telefone ?? '', // Tratamento do String?
        'matricula': funcionario.matricula,
        'perfil': funcionario.perfil ?? 'Funcionário', // Tratamento do String?
      });

      await salvarUsuarioGlobal(
        uid: uidAuth,
        email: funcionario.email,
        perfil: funcionario.perfil ?? 'funcionario', // Tratamento do String?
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
      // Força conversão segura para evitar erro caso perfil seja null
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

        // Aplica o fallback seguro antes de retornar os dados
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
        String perfil = (dados['perfil']?.toString() ?? '').toLowerCase();

        if (perfil != 'aluno') {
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

  Future<List<Professor>> listarProfessores({
    bool forcarAtualizacao = false,
  }) async {
    if (!forcarAtualizacao &&
        _cacheProfessores != null &&
        _ultimaAtualizacaoProfessores != null) {
      if (DateTime.now().difference(_ultimaAtualizacaoProfessores!) <
          _tempoValidadeCache) {
        return _cacheProfessores!;
      }
    }

    try {
      QuerySnapshot snapshot = await _db.collection(colecaoProfessores).get();
      List<Professor> listaProfessores = [];

      for (var doc in snapshot.docs) {
        var funcCompleto = await buscarFuncionarioCompleto(doc.id);
        if (funcCompleto != null) {
          listaProfessores.add(
            Professor(
              idAuth: doc.id,
              nome: (funcCompleto['nome'] ?? 'Sem Nome').toString(),
              email: (funcCompleto['email'] ?? '').toString(),
              telefone: funcCompleto['telefone']?.toString() ?? '',
              matricula: funcCompleto['matricula'] ?? 0,
              disciplinas: funcCompleto['disciplinas'] != null
                  ? List<String>.from(funcCompleto['disciplinas'])
                  : [],
            ),
          );
        }
      }

      _cacheProfessores = listaProfessores;
      _ultimaAtualizacaoProfessores = DateTime.now();

      return listaProfessores;
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao listar professores: $e");
      return _cacheProfessores ?? [];
    }
  }

  // =========================================================================
  // GESTÃO DE DISCIPLINAS
  // =========================================================================

  Future<List<Map<String, dynamic>>> buscarDisciplinas(String uidAuth) async {
    try {
      QuerySnapshot querySnapshot = await _db
          .collection(colecaoAlunos)
          .doc(uidAuth)
          .collection(subColecaoDisciplinas)
          .get();

      return querySnapshot.docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        return {
          'nome': data['nome']?.toString() ?? 'Disciplina sem nome',
          'notas': List<double>.from(data['notas'] ?? [0.0, 0.0, 0.0, 0.0]),
        };
      }).toList();
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar disciplinas: $e");
      return [];
    }
  }

  // (Os métodos atualizarDisciplina e adicionarDisciplina não manipulam String?, então permanecem seguros)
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

  // =========================================================================
  // DADOS PARA OS GRÁFICOS (DASHBOARD)
  // =========================================================================

  // 1. Calcula a média geral de cada turma com base nas notas dos alunos atuais
  // Agora ele exige a lista pronta, poupando consultas ao Firebase!
  Map<String, double> calcularDesempenhoPorTurma(List<Aluno> alunos) {
    Map<String, List<double>> mediasPorTurma = {};

    for (var aluno in alunos) {
      String turma = (aluno.turma != null && aluno.turma!.isNotEmpty)
          ? aluno.turma!
          : 'Sem Turma';

      List<double> notas = aluno.getNotas;

      if (notas.isNotEmpty) {
        double somaNotas = notas.reduce((a, b) => a + b);
        double mediaAluno = somaNotas / notas.length;

        if (!mediasPorTurma.containsKey(turma)) {
          mediasPorTurma[turma] = [];
        }
        mediasPorTurma[turma]!.add(mediaAluno);
      }
    }

    Map<String, double> desempenhoFinal = {};
    mediasPorTurma.forEach((turma, medias) {
      double somaMedias = medias.reduce((a, b) => a + b);
      desempenhoFinal[turma] = somaMedias / medias.length;
    });

    return desempenhoFinal;
  }

  // 2. Busca o histórico de matrículas (Ex: Documento 'matriculas_2026' na coleção 'estatisticas')
  Future<List<int>> buscarEvolucaoMatriculas(String ano) async {
    try {
      DocumentSnapshot doc = await _db
          .collection('estatisticas')
          .doc('matriculas_$ano')
          .get();

      if (doc.exists) {
        var dados = doc.data() as Map<String, dynamic>;
        // Espera-se uma lista de números inteiros no campo 'valores_mensais'
        if (dados['valores_mensais'] != null) {
          return List<int>.from(dados['valores_mensais']);
        }
      }

      // Se não existir, retorna dados zerados ou um padrão para não quebrar o gráfico
      return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao buscar evolução de matrículas: $e");
      return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    }
  }

  // Método auxiliar: Usado para atualizar o gráfico de matrículas no banco
  Future<void> atualizarMatriculaMensal(
    String ano,
    int mesIndex,
    int quantidade,
  ) async {
    try {
      List<int> dadosAtuais = await buscarEvolucaoMatriculas(ano);
      dadosAtuais[mesIndex] =
          quantidade; // Atualiza o mês específico (0 = Jan, 1 = Fev...)

      await _db.collection('estatisticas').doc('matriculas_$ano').set({
        'valores_mensais': dadosAtuais,
        'atualizadoEm': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) print("❌ Erro ao atualizar estatística: $e");
    }
  }

  // ... Aguardando mais funcionalidades ...
}
