import 'package:sistema_tcc_final/service/Model/user/class_usuario.dart';

class Funcionario extends Usuario {
  double? salario;

  String? telefone;
  int matricula;

  Funcionario({
    required String idAuth, // Obriga a usar o UID do Firebase
    required String nome,
    required String email,
    required String? perfil,
    required this.matricula,
    this.salario = 0.0,
    this.telefone,
  }) : super(
         id: idAuth,
         nome: nome,
         email: email,
         perfil: perfil ?? 'Funcionário',
       );

  // =========================================================================
  // INTEGRAÇÃO FIREBASE
  // =========================================================================

  Map<String, dynamic> toMap() {
    return {
      'nome': nome,
      'email': email,
      'perfil': perfil,
      'salario': salario,
      'telefone': telefone,
      'matricula': matricula,
    };
  }

  factory Funcionario.fromMap(Map<String, dynamic> map, String documentId) {
    return Funcionario(
      idAuth: documentId,
      nome: map['nome'] ?? 'Sem Nome',
      email: map['email'] ?? '',
      perfil: map['perfil'] ?? 'Funcionário',
      // Conversão segura caso o Firebase devolva uma String ou um Int
      matricula: map['matricula'] is int
          ? map['matricula']
          : int.tryParse(map['matricula'].toString()) ?? 0,
      salario: (map['salario'] ?? 0.0).toDouble(),
      telefone: map['telefone'],
    );
  }

  // --- Exibição ---
  void imprimirInformacoes() {
    print('=======================================');
    print('ID Auth: $id');
    print('Nome: $nome | Matrícula: $matricula');
    print('Email: $email');
    print('Perfil: $perfil');
    print('Salário: R\$ ${salario?.toStringAsFixed(2) ?? "0.00"}');
    print('=======================================');
  }
}
