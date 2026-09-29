// Caminho sugerido: lib/service/Model/user/class_diretoria.dart

import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart'; // Ajuste o caminho se necessário

class Diretoria extends Funcionario {
  // Se no futuro o Diretor tiver um campo exclusivo (ex: nivelDeAcessoMaster),
  // você pode adicioná-lo aqui. Por enquanto, aproveitamos a estrutura do Funcionario.

  Diretoria({
    required super.idAuth,
    required super.nome,
    required super.email,
    super.perfil = 'Diretoria', // O perfil padrão será sempre Diretoria
    required super.matricula,
    super.salario,
    super.telefone,
  });

  // =========================================================================
  // INTEGRAÇÃO FIREBASE
  // =========================================================================

  @override
  Map<String, dynamic> toMap() {
    // Aproveita o toMap do Funcionario e adiciona o que for específico da Diretoria, se houver
    Map<String, dynamic> map = super.toMap();
    // Exemplo: map['nivelDeAcesso'] = 'Master';
    return map;
  }

  factory Diretoria.fromMap(Map<String, dynamic> map, String documentId) {
    return Diretoria(
      idAuth: documentId,
      nome: map['nome'] ?? 'Sem Nome',
      email: map['email'] ?? '',
      perfil: map['perfil'] ?? 'Diretoria',

      // Mesma conversão segura da matrícula feita no Funcionario
      matricula: map['matricula'] is int
          ? map['matricula']
          : int.tryParse(map['matricula'].toString()) ?? 0,

      salario: (map['salario'] ?? 0.0).toDouble(),
      telefone: map['telefone'],
    );
  }

  // --- Exibição para Depuração (Debug) ---
  @override
  void imprimirInformacoes() {
    print('====== PAINEL MASTER: DIRETORIA ======');
    // O super já imprime as informações organizadas do Funcionario
    super.imprimirInformacoes();
  }
}
