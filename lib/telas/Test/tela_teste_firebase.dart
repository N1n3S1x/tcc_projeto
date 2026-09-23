import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/autenticacao/authServices.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
// ATENÇÃO: Importe o arquivo onde você colocou o AuthService e BancoDados
// import 'package:sistema_tcc_final/service/banco_dados_service.dart';

class TelaTesteFirebase extends StatelessWidget {
  const TelaTesteFirebase({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Playground de Testes - TCC'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Center(
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(24)),
          onPressed: () async {
            // Instancia os seus serviços
            final authService = AuthService();
            final db = BancoDados();

            print("=========================================");
            print("🚀 INICIANDO BATERIA DE TESTES DO FIREBASE");
            print("=========================================");

            // 1. Gera um e-mail falso único baseado na hora atual para não dar erro
            String emailTeste =
                "teste_${DateTime.now().millisecondsSinceEpoch}@tcc.com";

            // PASSO A: Criar o Usuário no Auth
            print("⏳ 1. Tentando criar usuário no Auth: $emailTeste");
            String? uid = await authService.registrarNovoUsuario(
              email: emailTeste,
              senha: "senha123",
              perfil: "aluno",
              nome: "Aluno de Teste",
            );

            if (uid == null) {
              print("❌ FALHA CRÍTICA: Não foi possível criar o usuário.");
              return; // Para o teste aqui
            }
            print("✅ SUCESSO: Usuário criado! UID gerado: $uid");

            // PASSO B: Salvar dados do Aluno no Firestore
            print("\n⏳ 2. Tentando salvar a ficha do aluno no Firestore...");
            Aluno alunoMock = Aluno(
              matricula: 2026999,
              nomeCompleto: "Aluno de Teste da Silva",
              email: emailTeste,
              frequencia: 95.0,
              notas: [8.0, 9.0, 8.5, 7.5],
              faltas: 5,
              idAuth: uid,
              turma: "Turma de Teste",
              renda: 1500.0,
              riscoEvasao: 0.1, // Dados do seu Fuzzy ARTMAP
            );

            await db.salvarAluno(uid, alunoMock);
            print("✅ SUCESSO: Função de salvar executada!");

            // PASSO C: Buscar o Aluno recém-criado
            print("\n⏳ 3. Tentando ler os dados desse aluno no banco...");
            Aluno? alunoSalvo = await db.buscarAluno(uid);

            // ignore: unnecessary_null_comparison
            if (alunoSalvo != null) {
              print("✅ SUCESSO LENDO DO BANCO!");
              print("   -> Nome: ${alunoSalvo.getNomeCompleto}");
              print("   -> Matrícula: ${alunoSalvo.getMatricula}");
            } else {
              print("❌ ERRO: O aluno foi salvo, mas não conseguimos ler.");
            }

            print("\n🎉 BATERIA DE TESTES FINALIZADA!");
            print("=========================================");
          },
          child: const Text(
            'EXECUTAR TESTE COMPLETO',
            style: TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }
}
