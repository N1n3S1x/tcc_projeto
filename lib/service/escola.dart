// Configuração da escola compartilhada pelas telas (matrícula, filtros do
// painel, ficha do aluno e acessos da secretaria).

// Escola de ensino médio: três séries, com duas turmas em cada.
const List<String> turmasDaEscola = [
  "1ª Série A",
  "1ª Série B",
  "2ª Série A",
  "2ª Série B",
  "3ª Série A",
  "3ª Série B",
];

// Formação geral básica do ensino médio (LDB, art. 35-D, incluído pela
// Lei 14.945/2024), na ordem das quatro áreas do conhecimento:
// linguagens, matemática, ciências da natureza e ciências humanas.
// O script ia/criar_usuarios_teste.py usa as mesmas listas.
const List<String> disciplinasDaEscola = [
  "Língua Portuguesa",
  "Língua Inglesa",
  "Artes",
  "Educação Física",
  "Matemática",
  "Biologia",
  "Física",
  "Química",
  "Filosofia",
  "Geografia",
  "História",
  "Sociologia",
];

/// Disciplinas que o aluno cursa (campo `disciplinas` de `alunos/{id}`, editado
/// na ficha do aluno). Cadastro antigo sem o campo cursa todas as da escola.
List<String> disciplinasDoAluno(Object? valor) {
  if (valor is! List) return List.of(disciplinasDaEscola);
  return [
    for (final d in valor)
      if ('$d'.trim().isNotEmpty) '$d'.trim(),
  ];
}

/// Ordem de exibição: primeiro as da escola, depois as demais em ordem alfabética.
List<String> ordenarDisciplinas(Iterable<String> disciplinas) {
  final conjunto = disciplinas.toSet();
  final extras =
      conjunto.where((d) => !disciplinasDaEscola.contains(d)).toList()..sort();
  return [...disciplinasDaEscola.where(conjunto.contains), ...extras];
}
