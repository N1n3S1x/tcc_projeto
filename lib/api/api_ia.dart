import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Resultado do cálculo de risco devolvido pela API.
class ResultadoRisco {
  final double? risco; // fração das redes do comitê que preveem evasão (0 a 1)
  final String classificacao; // Baixo | Médio | Alto | Não calculado
  final List<String> fatores;
  final String? perfil;
  final String? motivo;
  final String? versaoModelo;

  const ResultadoRisco({
    required this.risco,
    required this.classificacao,
    this.fatores = const [],
    this.perfil,
    this.motivo,
    this.versaoModelo,
  });

  factory ResultadoRisco.fromJson(Map<String, dynamic> json) => ResultadoRisco(
    risco: (json['risco'] as num?)?.toDouble(),
    classificacao: json['classificacao']?.toString() ?? 'Não calculado',
    fatores: List<String>.from(json['fatores'] ?? const []),
    perfil: json['perfil'] as String?,
    motivo: json['motivo'] as String?,
    versaoModelo: json['versaoModelo'] as String?,
  );
}

/// Cliente da API de IA (FastAPI no Render). A API calcula o risco a partir do
/// documento do aluno e grava o resultado; o app só pede o cálculo.
class ApiIA {
  // Para testar com a API local:
  //   flutter run --dart-define=API_IA_URL=http://127.0.0.1:8000
  static const String baseUrl = String.fromEnvironment(
    'API_IA_URL',
    defaultValue: 'https://api-tcc-fuzzy-artmap.onrender.com',
  );

  // O plano gratuito do Render hiberna e leva ~40 s para acordar.
  static const Duration _tempoLimite = Duration(seconds: 75);

  /// Mensagem da última falha, para mostrar ao usuário.
  static String? ultimoErro;

  /// Chamado ao abrir o app: acorda a API antes do primeiro cálculo.
  static Future<void> acordar() async {
    try {
      await http.get(Uri.parse('$baseUrl/')).timeout(_tempoLimite);
    } catch (_) {
      // Sem problema: a próxima chamada tenta de novo.
    }
  }

  static Future<Map<String, String>> _cabecalhos() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>?> _requisitar(
    String metodo,
    String caminho, {
    Object? corpo,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$caminho');
      final cabecalhos = await _cabecalhos();
      final resposta =
          await (metodo == 'GET'
                  ? http.get(uri, headers: cabecalhos)
                  : http.post(
                      uri,
                      headers: cabecalhos,
                      body: jsonEncode(corpo ?? {}),
                    ))
              .timeout(_tempoLimite);
      final dados = resposta.bodyBytes.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;
      if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
        ultimoErro = null;
        return dados;
      }
      // `detail` é texto nos erros da API e lista nos de validação dos campos
      final detalhe = dados['detail'];
      ultimoErro = detalhe is String
          ? detalhe
          : detalhe != null
          ? 'Dados inválidos.'
          : 'Erro ${resposta.statusCode} na API de IA.';
    } on TimeoutException {
      ultimoErro = 'A API de IA não respondeu a tempo.';
    } catch (_) {
      ultimoErro = 'Sem conexão com a API de IA.';
    }
    if (kDebugMode) print('❌ API de IA ($caminho): $ultimoErro');
    return null;
  }

  static String _id(String alunoId) => Uri.encodeComponent(alunoId);

  /// Calcula e grava o risco de um aluno. Em caso de falha devolve null e o
  /// aluno continua como estava (nunca é marcado como "baixo risco" por falha).
  static Future<ResultadoRisco?> recalcularRiscoAluno(String alunoId) async {
    final dados = await _requisitar('POST', '/alunos/${_id(alunoId)}/risco');
    return dados == null ? null : ResultadoRisco.fromJson(dados);
  }

  /// Recalcula vários alunos (ids ou turma). Sem filtros, só a gestão pode.
  static Future<Map<String, dynamic>?> recalcularRiscos({
    List<String>? alunoIds,
    String? turma,
  }) => _requisitar(
    'POST',
    '/alunos/risco/recalcular',
    corpo: {'aluno_ids': ?alunoIds, 'turma': ?turma},
  );

  /// Recalcula a escola inteira em segundo plano na API (gestão). Acompanhe
  /// com [estadoRecalculoGeral] até `estado` deixar de ser 'executando'.
  static Future<Map<String, dynamic>?> recalcularTodos() =>
      _requisitar('POST', '/alunos/risco/recalcular-todos');

  static Future<Map<String, dynamic>?> estadoRecalculoGeral() =>
      _requisitar('GET', '/alunos/risco/recalcular-todos');

  /// Avisa a API que a situação do aluno mudou (aprende o desfecho, se houver).
  static Future<Map<String, dynamic>?> registrarDesfecho(String alunoId) =>
      _requisitar('POST', '/alunos/${_id(alunoId)}/desfecho');

  static Future<Map<String, dynamic>?> infoModelo() =>
      _requisitar('GET', '/modelo');

  static Future<Map<String, dynamic>?> retreinarModelo() =>
      _requisitar('POST', '/modelo/retreinar');

  // Contas de acesso. A resposta traz o link para a pessoa definir a própria senha.
  // Com senha inicial não há link: ela é provisória e o app pede a troca no login.
  static Future<Map<String, dynamic>?> criarAcessoAluno(
    String alunoId,
    String email, {
    String? senha,
  }) => _requisitar(
    'POST',
    '/contas/aluno/${_id(alunoId)}',
    corpo: {'email': email, 'senha_inicial': ?senha},
  );

  static Future<Map<String, dynamic>?> criarContaProfessor({
    required String nome,
    required String email,
    required String telefone,
    required List<String> turmas,
    required List<String> disciplinas,
    String? senha,
  }) => _requisitar(
    'POST',
    '/contas/professor',
    corpo: {
      'nome': nome,
      'email': email,
      'telefone': telefone,
      'turmas': turmas,
      'disciplinas': disciplinas,
      'senha_inicial': ?senha,
    },
  );

  /// Dá acesso a um professor que já está na lista.
  static Future<Map<String, dynamic>?> criarAcessoProfessor(
    String uid,
    String email, {
    String? senha,
  }) => _requisitar(
    'POST',
    '/contas/professor/${_id(uid)}',
    corpo: {'email': email, 'senha_inicial': ?senha},
  );

  static Future<Map<String, dynamic>?> novoLinkDeSenha(String uid) =>
      _requisitar('POST', '/contas/${_id(uid)}/link-senha');

  /// Simulação: risco para valores informados, sem gravar nada.
  static Future<ResultadoRisco?> simular({
    required double frequencia,
    required double notaMedia,
    String? faixaRenda,
  }) async {
    final dados = await _requisitar(
      'POST',
      '/prever-evasao',
      corpo: {
        'frequencia': frequencia,
        'nota_media': notaMedia,
        'faixa_renda': faixaRenda,
      },
    );
    return dados == null ? null : ResultadoRisco.fromJson(dados);
  }
}
