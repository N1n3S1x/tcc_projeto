import 'package:flutter/material.dart';

void main() {
  runApp(GoogleSalaDeAulaMock());
}

class GoogleSalaDeAulaMock extends StatelessWidget {
  const GoogleSalaDeAulaMock({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sala de Aula',
      home: SalaDeAulaHome(),
    );
  }
}

class SalaDeAulaHome extends StatelessWidget {
  const SalaDeAulaHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.green),
              child: Text(
                'Sala de Aula',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ListTile(leading: Icon(Icons.home), title: Text('Início')),
            ListTile(leading: Icon(Icons.calendar_today), title: Text('Agenda')),
            ExpansionTile(
              leading: Icon(Icons.book),
              title: Text('Cursos'),
              children: [
                ListTile(title: Text('2ºdão')),
              ],
            ),
            ExpansionTile(
              leading: Icon(Icons.school),
              title: Text('Minhas inscrições'),
              children: [
                ListTile(title: Text('VISÃO COMPUTACIONAL')),
                ListTile(title: Text('2º ano')),
              ],
            ),
            ListTile(leading: Icon(Icons.archive), title: Text('Turmas arquivadas')),
            ListTile(leading: Icon(Icons.settings), title: Text('Configurações')),
          ],
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: Colors.black),
        title: Text(
          'VISÃO COMPUTACIONAL: Conceitos, Técnicas e Aplicações',
          style: TextStyle(color: Colors.black),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Banner
          Container(
            height: 150,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/svgs/google.svg'), // Substitua por sua imagem
                fit: BoxFit.cover,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              'VISÃO COMPUTACIONAL\nPROEX/UFRA - CR022-2025',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                shadows: [Shadow(blurRadius: 6, color: Colors.black)],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Atividade 02
          Card(
            child: ListTile(
              leading: Icon(Icons.assignment),
              title: Text('Marcus De Barros Braga postou uma nova atividade: Atividade 02'),
              subtitle: Text('24 de mai.'),
            ),
          ),

          // Atividade 01
          Card(
            child: ListTile(
              leading: Icon(Icons.assignment),
              title: Text('Marcus De Barros Braga postou uma nova atividade: Atividade 01'),
              subtitle: Text('24 de mai.'),
            ),
          ),

          // Arquivos Google Drive
          Card(
            child: ListTile(
              leading: Icon(Icons.folder),
              title: Text('Implementações em Python no Colab'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('01. MLP_Regressor_House (Binário)'),
                  Text('02. MLP_Classificador_KE (Binário)'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
