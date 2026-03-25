// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../tela_home.dart';
import '../tela_login.dart';

// import 'package:sistema_tcc/telas/base/backupHome.dart';

final routes = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const TelaLogin()),
    GoRoute(path: '/home', builder: (context, state) => const TelaHome()),
    // Rota dinamica
    GoRoute(
      path: '/backupHome/:userId',
      builder: (context, state) {
        final userId = state.pathParameters['userId'];
        /*BackupHome(id: id)*/
        return Container(); // Substitua pelo Builder (pagina) quando a classe BackupHome estiver implementada
      },
    ),
  ],
  debugLogDiagnostics: true,
);
