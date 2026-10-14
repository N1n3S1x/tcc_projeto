// Tipos das consultas paginadas de alunos (painel de risco da diretoria).
// O painel depende só da interface FonteAlunos: no app quem atende é o
// BancoDados (Firestore); nos testes, uma fonte em memória.

import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';

/// Filtros aplicados no próprio Firestore (nada é filtrado no aparelho).
class FiltroAlunos {
  final bool somenteAtivos;
  final String? turma;
  final NivelRisco? nivel;
  final String busca; // nome (prefixo) ou matrícula

  const FiltroAlunos({
    this.somenteAtivos = true,
    this.turma,
    this.nivel,
    this.busca = '',
  });

  FiltroAlunos copiar({
    bool? somenteAtivos,
    String? Function()? turma,
    NivelRisco? Function()? nivel,
    String? busca,
  }) => FiltroAlunos(
    somenteAtivos: somenteAtivos ?? this.somenteAtivos,
    turma: turma != null ? turma() : this.turma,
    nivel: nivel != null ? nivel() : this.nivel,
    busca: busca ?? this.busca,
  );
}

/// Uma página de resultados e o cursor para buscar a próxima.
class PaginaAlunos {
  final List<Aluno> alunos;
  final Object? cursor;
  final bool temMais;

  const PaginaAlunos({required this.alunos, this.cursor, this.temMais = false});
}

/// Quantos alunos há em cada nível de risco (consultas `count()` no servidor).
class ContagemRisco {
  final int total;
  final Map<NivelRisco, int> porNivel;

  /// Cadastros sem `statusMatricula` (antigos): o Firestore não os inclui nas
  /// consultas filtradas por situação, então ficam fora da lista e das contagens.
  final int semSituacao;

  const ContagemRisco({
    required this.total,
    required this.porNivel,
    this.semSituacao = 0,
  });

  /// Alunos ainda sem nenhum resultado da IA (cadastros antigos, por exemplo).
  int get semResultado =>
      total - porNivel.values.fold<int>(0, (soma, n) => soma + n);
}

abstract class FonteAlunos {
  static const int tamanhoPagina = 50;

  Future<PaginaAlunos> buscarPagina(FiltroAlunos filtro, {Object? depoisDe});

  /// Contagens por nível respeitando situação e turma (ignora nível e busca).
  Future<ContagemRisco> contarPorNivel(FiltroAlunos filtro);

  Future<List<String>> listarTurmas();

  Future<Aluno?> buscarAluno(String id);

  Future<void> atualizarSituacaoAluno(String id, String status);
}
