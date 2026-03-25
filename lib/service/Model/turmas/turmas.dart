// Importamos a classe Aluno para poder usá-la na lista
// Se a classe Aluno estiver no mesmo arquivo ou for simples, você não precisa disso.
// import 'aluno.dart';

// ignore_for_file: avoid_print

import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';

class Turma {
  // 1. Propriedades/Atributos

  // Propriedades essenciais e imutáveis (final)
  final String _codigo;
  final String _disciplina;
  final int _ano;

  // Propriedades mutáveis
  String _professor; // Nome ou ID do Professor

  // Lista de alunos, inicializada como uma lista vazia
  final List<Aluno> _listaDeAlunos = [];

  // 2. Construtor Padrão
  Turma({
    required String codigo,
    required String disciplina,
    required int ano,
    required String professor,
  }) : _codigo = codigo,
       _disciplina = disciplina,
       _ano = ano,
       _professor = professor;

  // --- Getters (Métodos para Obter/Ler) ---

  String get codigo => _codigo;
  String get disciplina => _disciplina;
  int get ano => _ano;
  String get professor => _professor;

  // Getter para a lista de alunos (retorna uma cópia para proteger a lista original de modificações externas não controladas)
  List<Aluno> get listaDeAlunos => List.unmodifiable(_listaDeAlunos);

  // Getter que calcula o número de alunos
  int get numeroDeAlunos => _listaDeAlunos.length;

  // --- Setters (Métodos para Definir/Modificar) ---

  // Setter para o professor
  set professor(String novoProfessor) {
    if (novoProfessor.trim().isNotEmpty) {
      _professor = novoProfessor.trim();
    } else {
      print("ERRO: O nome do professor não pode ser vazio.");
    }
  }

  // --- Métodos de Negócio (Funcionalidades) ---

  // Método para adicionar um aluno à turma
  void adicionarAluno(Aluno aluno) {
    if (_listaDeAlunos.any((a) => a.getMatricula == aluno.getMatricula)) {
      print(
        "AVISO: Aluno com matrícula ${aluno.getMatricula} já está na turma.",
      );
      return;
    }
    _listaDeAlunos.add(aluno);
    print('Aluno ${aluno.getNomeCompleto} adicionado à turma $_codigo.');
  }

  // Método para remover um aluno pela matrícula
  void removerAluno(int matricula) {
    _listaDeAlunos.removeWhere((aluno) => aluno.getMatricula == matricula);
    print('Aluno com matrícula $matricula removido da turma $_codigo.');
  }

  // Método para calcular a média de notas da turma
  double calcularMediaDaTurma() {
    if (_listaDeAlunos.isEmpty) {
      return 0.0;
    }
    double somaDasNotas = 0.0;

    // Itera sobre a lista e soma as notas
    for (var aluno in _listaDeAlunos) {
      for (double nota in aluno.getNotas) {
        somaDasNotas += nota;
      }
      // Nota: Assume-se que a classe Aluno tem o getter 'nota'
    }

    return somaDasNotas / _listaDeAlunos.length;
  }

  // Método de Exibição
  void exibirInformacoes() {
    print('\n=======================================');
    print('Turma: $_disciplina (Cód: $_codigo - $_ano)');
    print('Professor(a): $_professor');
    print('Total de Alunos: $numeroDeAlunos');
    print('Média da Turma: ${calcularMediaDaTurma().toStringAsFixed(2)}');
    print('---------------------------------------');
    if (_listaDeAlunos.isNotEmpty) {
      print('Lista de Alunos:');
      for (var aluno in _listaDeAlunos) {
        print(
          '- ${aluno.getNomeCompleto} (Matrícula: ${aluno.getMatricula}, Nota: ${aluno.getNotas})',
        );
      }
    } else {
      print('Turma vazia.');
    }
    print('=======================================\n');
  }
}

// Nota: Para este modelo funcionar, você precisa da Classe Aluno.
// Usamos o modelo anterior da Classe Aluno para o exemplo abaixo.

/* // CLASSE ALUNO SIMPLIFICADA PARA TESTE (usando a sintaxe arrow nos getters)
class Aluno {
  final int matricula;
  final String nome;
  double _nota;

  Aluno({required this.matricula, required this.nome, double nota = 0.0}) : _nota = nota;
  
  double get nota => _nota;
  set nota(double novaNota) => _nota = novaNota; 
}
*/

// 3. Exemplo de Uso
void main() {
  // Criando alguns alunos (usando a classe Aluno do exemplo anterior)
  var maria = Aluno(
    matricula: 101,
    nomeCompleto: 'Maria',
    email: 'emailteste1@outlook.com',
  );
  var joao = Aluno(
    matricula: 102,
    nomeCompleto: 'João',
    email: 'emailteste2@outlook.com',
  );
  var ana = Aluno(
    matricula: 103,
    nomeCompleto: 'Ana',
    email: 'emailteste3@outlook.com',
  );

  // Criação da turma
  var t1 = Turma(
    codigo: 'MAT-2025',
    disciplina: 'Matemática Avançada',
    ano: 2025,
    professor: 'Dr. Ricardo M.',
  );

  // Adicionando alunos
  t1.adicionarAluno(maria);
  t1.adicionarAluno(joao);
  t1.adicionarAluno(ana);
  t1.adicionarAluno(maria); // Tentativa duplicada

  // Exibe informações e estatísticas
  t1.exibirInformacoes();
  /*
    Saída esperada:
    Total de Alunos: 3
    Média da Turma: 7.83
  */

  // Removendo um aluno
  t1.removerAluno(102); // Remove João

  // Mudando o professor
  t1.professor = 'Profa. Lúcia S.';

  // Exibe informações atualizadas
  t1.exibirInformacoes();
  /*
    Saída esperada:
    Total de Alunos: 2
    Média da Turma: 8.75 (apenas Maria e Ana)
  */
}
