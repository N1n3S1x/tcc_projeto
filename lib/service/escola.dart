// Configuração da escola compartilhada pelas telas (matrícula e filtros do painel).
// Antes a lista de turmas ficava repetida dentro da tela da secretaria.

const List<String> turmasDaEscola = [
  "1º Ano A",
  "1º Ano B",
  "2º Ano A",
  "2º Ano B",
  "3º Ano A",
  "3º Ano B",
  "4º Ano A",
  "5º Ano A",
  "6º Ano A",
  "7º Ano A",
  "8º Ano A",
  "8º Ano B",
  "9º Ano A",
  "9º Ano B",
];

const List<String> disciplinasDaEscola = [
  "Matemática",
  "Português",
  "Ciências",
  "História",
  "Geografia",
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
