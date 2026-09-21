// ============================================================================
// SERVIÇO DE AUTENTICAÇÃO (Responsável apenas por criar a conta e logar)
// ============================================================================
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final BancoDados _db = BancoDados();

  // Função para usar no botão "Cadastrar" da interface
  Future<String?> registrarNovoUsuario({
    required String email,
    required String senha,
    required String perfil,
    required String nome,
  }) async {
    try {
      // 1. Cria a conta no cofre do Google Auth
      UserCredential credencial = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: senha,
      );

      String uidGerado = credencial.user!.uid;

      // 2. Salva o Perfil no Firestore para roteamento futuro
      await _db.salvarUsuarioGlobal(
        uid: uidGerado,
        email: email,
        perfil: perfil,
        nome: nome,
      );

      if (kDebugMode) print("✅ Usuário $nome registrado com sucesso!");
      return uidGerado;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) print("❌ Erro do Firebase Auth: ${e.code}");
      return null;
    } catch (e) {
      if (kDebugMode) print("❌ Erro geral ao registrar usuário: $e");
      return null;
    }
  }

  Future<User?> logarUsuario({
    required String email,
    required String senha,
  }) async {
    try {
      UserCredential credencial = await _auth.signInWithEmailAndPassword(
        email: email,
        password: senha,
      );
      return credencial.user;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) print("❌ Erro do Firebase Auth ao logar: ${e.code}");
      return null;
    } catch (e) {
      if (kDebugMode) print("❌ Erro geral ao logar usuário: $e");
      return null;
    }
  }
}
