// ignore_for_file: avoid_print

class Aluno {
  // 1. Propriedades/Atributos Principais (Privados)

  // Informações Imutáveis (definidas no construtor e não mudam)
  final int _matricula;
  final String _nomeCompleto;

  // Informações Mutáveis (podem ser alteradas após a criação)
  String _email;
  String? _telefone; // Pode ser nulo (null safety com '?')

  // Informações de Desempenho
  final List<double> _notas = []; // Inicializa a lista de notas vazia
  int _faltas = 0;

  // 2. Construtor Nomeado (Melhor para clareza e obrigatoriedade)
  // Recomenda-se usar parâmetros nomeados {} com 'required'.
  Aluno({
    required int matricula,
    required String nomeCompleto,
    required String email,

    String? telefone,
  }) : _matricula = matricula,
       _nomeCompleto = nomeCompleto,
       _email = email,
       _telefone = telefone;

  // --- 3. Getters (Para Leitura e Informações Calculadas) ---

  int get getMatricula => _matricula;
  String get getNomeCompleto => _nomeCompleto;
  String get getEmail => _email;
  String? get getTelefone => _telefone;
  List<double> get getNotas =>
      List.unmodifiable(_notas); // Retorna cópia da lista
  int get getFaltas => _faltas;

  // Getter Calculado: Calcula a média das notas
  double get media {
    if (_notas.isEmpty) {
      return 0.0;
    }
    // Soma todas as notas e divide pelo número de notas
    double soma = _notas.reduce((a, b) => a + b);
    return soma / _notas.length;
  }

  // Getter Calculado: Verifica a situação do aluno (ex: Aprovado se média >= 7)
  String get situacao {
    if (media >= 7.0) {
      return 'APROVADO';
    } else if (media >= 5.0) {
      return 'EM RECUPERAÇÃO';
    } else {
      return 'REPROVADO';
    }
  }

  // --- 4. Setters (Para Modificação Controlada) ---

  // Setter para o email: Garante que o email não seja vazio.
  set email(String novoEmail) {
    if (novoEmail.contains('@') && novoEmail.trim().isNotEmpty) {
      _email = novoEmail.trim();
    } else {
      throw ArgumentError("Email inválido. Deve conter '@' e não ser vazio.");
    }
  }

  // Setter para o telefone: Permite alterar o telefone (pode ser nulo)
  set telefone(String? novoTelefone) {
    _telefone = novoTelefone;
  }

  // --- 5. Métodos de Ação/Comportamento ---

  // Adiciona uma nota à lista (com validação)
  void adicionarNota(double nota) {
    if (nota >= 0.0 && nota <= 10.0) {
      _notas.add(nota);
    } else {
      print('Aviso: Nota $nota ignorada. O valor deve ser entre 0.0 e 10.0.');
    }
  }

  // Registra uma falta (incrementa o contador)
  void registrarFalta() {
    _faltas++;
  }

  // Método de Exibição
  void exibirDetalhes() {
    print('=======================================');
    print('DADOS DO ALUNO: $_nomeCompleto (Matrícula: $_matricula)');
    print('Email: $_email');
    print('Telefone: ${_telefone ?? "Não Cadastrado"}');
    print('Faltas Registradas: $_faltas');
    print('Média Final: ${media.toStringAsFixed(2)}');
    print('SITUAÇÃO: $situacao');
    print('=======================================');
  }
}

// 6. Exemplo de Uso
void main() {
  var alunoNovo = Aluno(
    matricula: 2025010,
    nomeCompleto: 'Felipe Almeida Costa',
    email: 'felipe.costa@escola.com',
  );

  // Adicionando notas
  alunoNovo.adicionarNota(7.5);
  alunoNovo.adicionarNota(8.0);
  alunoNovo.adicionarNota(6.8);

  // Tentativa de nota inválida
  alunoNovo.adicionarNota(11.0); // Imprime o Aviso

  // Registrando falta
  alunoNovo.registrarFalta();
  alunoNovo.registrarFalta();

  // Modificando contato
  alunoNovo.telefone = '(11) 99876-5432';

  // Exibindo os resultados
  alunoNovo.exibirDetalhes();
}
