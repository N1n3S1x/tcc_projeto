class Ocorrencia {
  int id;
  late final DateTime data;
  String? descricao;
  int tipoOcorrenciaId;

  int idAluno;
  int idProfessor;

  Ocorrencia({
    required this.id,
    required this.data,
    this.descricao,
    required this.tipoOcorrenciaId,
    required this.idAluno,
    required this.idProfessor,
  });

  Future<void> carregarOcorrencias() async {
    // Lógica para carregar ocorrências do banco de dados
  }

  void criarOcorrencia() async {
    // Lógica para criar uma nova ocorrência
  }

  void atualizarOcorrencia() async {
    // Lógica para atualizar uma ocorrência existente
  }

  void deletarOcorrencia() async {
    // Lógica para deletar uma ocorrência
  }
}
