class Professor {
  final String id;
  final String login;
  final String senha;
  final String nome;
  final String departamento;
  final String? turmas;
  final String email;

  Professor(
    this.login,
    this.senha,
    this.turmas, {
    required this.id,
    required this.nome,
    required this.departamento,
    required this.email,
  });
}
