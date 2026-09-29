class Usuario {
  String? id;
  String? nome;
  String? email;
  String? senha;
  String? tipoUsuario; // Pode ser "aluno", "professor" ou "funcionario"
  String? perfil;

  Usuario({
    this.id,
    this.nome,
    this.email,
    this.senha,
    this.tipoUsuario,
    required String? perfil,
  });

  void login(String email, String senha) {
    // Lógica de autenticação (exemplo simplificado)
    if (this.email == email && this.senha == senha) {
      print('Login bem-sucedido para o usuário: $nome');
    } else {
      print('Falha no login. Email ou senha incorretos.');
    }
  }
}
