// // ignore_for_file: file_names

// import 'package:flutter/material.dart';
// import 'package:sistema_tcc/utils/estilos_app.dart';
// import 'package:sistema_tcc/widgets/buttons/botoes_home.dart';

// class TelaHome extends StatelessWidget {
//   const TelaHome({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Tela Home'),
//         backgroundColor: EstilosApp.azulCeu,
//         scrolledUnderElevation: 10.0,
//         actions: [],
//       ),
//       drawer: Drawer(
//         // backgroundColor: EstilosApp.cinzaClaro,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.only(
//             topRight: Radius.circular(20),
//             bottomRight: Radius.circular(20),
//           ),
//         ),
//         child: ListView(
//           padding: EdgeInsets.zero,
//           children: [
//             // Cabeçalho do Drawer
//             DrawerHeader(
//               decoration: BoxDecoration(color: EstilosApp.azulCeu),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 spacing: 10,
//                 // mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     'Menu',
//                     style: TextStyle(color: Colors.white, fontSize: 24),
//                   ),
//                   // Imagem circular e texto do usuário
//                   Row(
//                     spacing: 15,
//                     children: [
//                       ClipOval(
//                         child: Image.asset(
//                           'assets/images/meu_personagem.jpg',
//                           width: 70,
//                           height: 70,
//                           fit: BoxFit.cover,
//                         ),
//                       ),
//                       Text(
//                         'Usuário',
//                         style: TextStyle(color: Colors.white, fontSize: 18),
//                         // Lembrar de usar o nome do usuário real aqui !!!!
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//             ListTile(
//               leading: Icon(Icons.home),
//               title: Text('Início'),
//               onTap: () {
//                 // Ação do item de menu
//                 Navigator.pop(context);
//               },
//             ),
//             ListTile(
//               leading: Icon(Icons.person),
//               title: Text('Perfil'),
//               onTap: () {
//                 // Ação do item de menu
//                 Navigator.pop(context);
//               },
//             ),
//             ListTile(
//               leading: Icon(Icons.settings),
//               title: Text('Configurações'),
//               onTap: () {
//                 // Ação do item de menu
//                 Navigator.pop(context);
//               },
//             ),
//             ListTile(
//               leading: Icon(Icons.info),
//               title: Text('Sobre'),
//               onTap: () {
//                 // Ação do item de menu
//                 Navigator.pop(context);
//               },
//             ),
//             ListTile(
//               leading: Icon(Icons.exit_to_app),
//               title: Text('Sair'),
//               onTap: () {
//                 // Ação do item de menu
//                 Navigator.pop(context);
//               },
//             ),
//           ],
//         ),
//       ),
//       body: Container(
//         padding: const EdgeInsets.all(20.0),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.start,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           spacing: 20.0,
//           children: [
//             Text(
//               'Bem-vindo à Tela Home!',
//               style: TextStyle(fontSize: 24, color: Colors.black),
//             ),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               crossAxisAlignment: CrossAxisAlignment.start,
//               spacing: 20.0,
//               children: [
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//               ],
//             ),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               crossAxisAlignment: CrossAxisAlignment.start,
//               spacing: 20.0,
//               children: [
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//               ],
//             ),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               crossAxisAlignment: CrossAxisAlignment.start,
//               spacing: 20.0,
//               children: [
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//                 BototesHome(texto: "Ola home", onPressed: () => {}),
//               ],
//             ),
//           ],
//         ),
//       ),

// ignore_for_file: file_names

//       floatingActionButton: FloatingActionButton(
//         onPressed: () {
//           // Ação do botão flutuante
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text('Botão flutuante pressionado!')),
//           );
//         },
//         backgroundColor: Colors.blue,
//         child: Icon(Icons.add),
//       ),
//     );
//   }
// }
