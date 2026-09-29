import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/firebase_options.dart';

Future<void> popularBancoDeDadosJoao() async {
  String senha = "senha123"; // Defina a senha desejada aqui
  String email = "aluno12@aluno.com"; // Defina o email desejado aqui

  UserCredential credencial = await FirebaseAuth.instance
      .createUserWithEmailAndPassword(email: email, password: senha);

  // 2. Você captura o UID exato que o Auth acabou de gerar
  String uidGerado = credencial.user!.uid;

  final FirebaseFirestore db = FirebaseFirestore.instance;
  final String alunoId = uidGerado;

  // 1. Cria o documento principal do aluno
  await db.collection('alunos').doc(alunoId).set({
    'nome': 'Aluno Blaster Master Pereira',
    'email': email,
    'senha': senha,
    'frequencia': 90.0,
    'renda': 2,
    'riscoEvasao': 'Baixo Risco',
    'matricula': 123456,
    'turma': '3º Ano A',
  });

  // 2. Lista de disciplinas e notas
  final disciplinas = [
    {
      'nome': 'Matemática',
      'notas': [7.5, 8.0, 7.0, 8.5],
    },
    {
      'nome': 'Português',
      'notas': [9.0, 8.5, 9.0, 9.5],
    },
    {
      'nome': 'História',
      'notas': [8.0, 7.5, 8.5, 9.0],
    },
    {
      'nome': 'Geografia',
      'notas': [7.0, 7.5, 7.0, 7.5],
    },
    {
      'nome': 'Ciências',
      'notas': [6.5, 6.0, 6.5, 6.0],
    }, // Essa dará recuperação
    {
      'nome': 'Educação Física',
      'notas': [9.5, 10.0, 9.5, 10.0],
    },
    {
      'nome': 'Inglês',
      'notas': [8.5, 8.0, 8.5, 9.0],
    },
    {
      'nome': 'Artes',
      'notas': [9.0, 8.5, 9.0, 8.5],
    },
  ];

  // 3. Salva cada disciplina na subcoleção 'disciplinas'
  for (var disciplina in disciplinas) {
    await db
        .collection('alunos')
        .doc(alunoId)
        .collection('disciplinas')
        .add(disciplina);
  }

  print("Banco de dados do João populado com sucesso!");
}

void main() async {
  // Inicializa o Firebase antes de qualquer operação
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Popula o banco de dados com os dados do João
  await popularBancoDeDadosJoao();
}
