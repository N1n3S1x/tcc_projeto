// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:get/get.dart';

// class AutenticacaoFirebase extends GetxService {
//   final FirebaseAuth _auth = FirebaseAuth.instance;
//   final Rx<User?> _firebaseUser = Rx<User?>(null);
//   var userIsAuthenticated = false.obs;

//   @override
//   void onInit() {
//     super.onInit();
//     _firebaseUser.bindStream(_auth.authStateChanges());

//     ever(
//       _firebaseUser,
//       (User user) {
//             userIsAuthenticated.value = true;
//                     }
//           as WorkerCallback<User?>,
//     );
//   }

//   User get user => _firebaseUser.value!;
//   static AutenticacaoFirebase get to => Get.find<AutenticacaoFirebase>();

//   void showSnack(String title, String message) {
//     Get.snackbar(
//       title,
//       message,
//       snackPosition: SnackPosition.BOTTOM,
//       backgroundColor: Colors.red,
//       colorText: Colors.white,
//       duration: const Duration(seconds: 3),
//     );
//   }

//   void createUser(String email, String senha) async {
//     try {
//       await _auth.createUserWithEmailAndPassword(email: email, password: senha);
//       showSnack('Sucesso', 'Usuário registrado com sucesso');
//     } on FirebaseAuthException catch (e) {
//       showSnack('Erro ao registrar', '${e.message}');
//     } catch (e) {
//       showSnack('Erro ao registrar', '$e');
//     }
//   }


//   void loginUser(String email, String senha) async {
//     try {
//       await _auth.signInWithEmailAndPassword(email: email, password: senha);
//       showSnack('Sucesso', 'Usuário logado com sucesso');
//     } on FirebaseAuthException catch (e) {
//       showSnack('Erro no Login', '${e.message}');
//     } catch (e) {
//       showSnack('Erro no Login', '$e');
//     }
//   }

//   void logoutUser() async {
//     try {
//       await _auth.signOut();
//       showSnack('Sucesso', 'Usuário deslogado com sucesso');
//     } catch (e) {
//       showSnack('Erro ao deslogar', '$e');
//     }
//   }

// }
