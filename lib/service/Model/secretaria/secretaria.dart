// AJUSTE O IMPORT PARA APONTAR PARA O SEU ARQUIVO FUNCIONARIO
import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart';

class Secretaria extends Funcionario {
  // Você pode adicionar propriedades exclusivas da Secretaria aqui
  // Exemplo: String? turnoDeTrabalho;
  // Exemplo: bool temAcessoDocumentosConfidenciais;

  Secretaria({
    required super.idAuth,
    required super.nome,
    required super.email,
    required super.matricula,
    super.salario,
    super.telefone,
    // Forçamos o perfil para "Secretaria"
  }) : super(perfil: 'Secretaria');

  // =========================================================================
  // INTEGRAÇÃO FIREBASE
  // =========================================================================

  /// Converte o objeto Secretaria para um Map (sobrescrevendo o Funcionario)
  @override
  Map<String, dynamic> toMap() {
    // Pegamos o mapa gerado pelo pai (Funcionario)
    Map<String, dynamic> map = super.toMap();

    // Podemos adicionar campos específicos da Secretaria aqui no futuro
    // map['turno'] = turnoDeTrabalho;

    return map;
  }

  /// Factory para construir uma Secretaria a partir do Firestore
  factory Secretaria.fromMap(Map<String, dynamic> map, String documentId) {
    return Secretaria(
      idAuth: documentId,
      nome: map['nome'] ?? 'Sem Nome',
      email: map['email'] ?? '',
      matricula: map['matricula'] is int
          ? map['matricula']
          : int.tryParse(map['matricula'].toString()) ?? 0,
      salario: (map['salario'] ?? 0.0).toDouble(),
      telefone: map['telefone'],
    );
  }

  // --- Exibição ---
  @override
  void imprimirInformacoes() {
    print('======== PERFIL DA SECRETARIA ========');
    print('ID Auth: $id');
    print('Nome: $nome | Matrícula: $matricula');
    print('Email: $email');
    print('Perfil: $perfil'); // Será "Secretaria"
    print('=======================================');
  }
}
