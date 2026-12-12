// ATENÇÃO: com as regras de segurança (firestore.rules), um usuário não pode
// dar a si mesmo um perfil de equipe, então esta tela só consegue criar alunos.
// Para criar as contas de teste de todos os perfis, use o script com a chave
// de serviço:  cd ia && python criar_usuarios_teste.py
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/autenticacao/authServices.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';

// AJUSTE ESTES IMPORTS PARA OS CAMINHOS REAIS DO SEU PROJETO
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/Model/user/class_funcionario.dart';
// import 'package:sistema_tcc_final/service/auth_service.dart';
// import 'package:sistema_tcc_final/service/banco_dados_service.dart';

class TelaCriarUsuarios extends StatefulWidget {
  const TelaCriarUsuarios({super.key});

  @override
  State<TelaCriarUsuarios> createState() => _TelaCriarUsuariosState();
}

class _TelaCriarUsuariosState extends State<TelaCriarUsuarios> {
  bool _isLoading = false;
  String _status = "Pronto para criar os usuários.";

  void _criarUsuariosIniciais() async {
    setState(() {
      _isLoading = true;
      _status = "Iniciando criação em lote...\n";
    });

    final authService = AuthService();
    final db = BancoDados();
    const senhaPadrao = "123456";

    final usuarios = [
      {
        'email': 'joao@aluno.com',
        'perfil': 'aluno',
        'nome': 'João Aluno',
        'matricula': 2026001,
      },
      {
        'email': 'maria@professor.com',
        'perfil': 'professor',
        'nome': 'Maria Professora',
        'matricula': 2026002,
      },
      {
        'email': 'carlos@direcao.com',
        'perfil': 'direcao',
        'nome': 'Carlos Diretor',
        'matricula': 2026003,
      },
      {
        'email': 'pedro@secretaria.com',
        'perfil': 'secretaria',
        'nome': 'Pedro Secretário',
        'matricula': 2026004,
      },
    ];

    for (var u in usuarios) {
      try {
        setState(() => _status += "\n⏳ Processando ${u['email']}...");
        String? uid;

        // 1. TENTA CRIAR O USUÁRIO
        uid = await authService.registrarNovoUsuario(
          email: u['email'] as String,
          senha: senhaPadrao,
          perfil: u['perfil'] as String,
          nome: u['nome'] as String,
        );

        // 2. SE O EMAIL JÁ EXISTE, FAZ LOGIN PARA PEGAR O UID
        if (uid == null) {
          setState(
            () => _status += "\n⚠️ E-mail já existe. Recuperando UID...",
          );
          try {
            var credencial = await FirebaseAuth.instance
                .signInWithEmailAndPassword(
                  email: u['email'] as String,
                  password: senhaPadrao,
                );
            uid = credencial.user!.uid;

            await db.salvarUsuarioGlobal(
              uid: uid,
              email: u['email'] as String,
              perfil: u['perfil'] as String,
              nome: u['nome'] as String,
            );
          } catch (e) {
            setState(() => _status += "\n❌ Falha ao recuperar ${u['email']}.");
            continue;
          }
        }

        // 3. SALVA NO FIRESTORE E ADICIONA AS DISCIPLINAS
        if (u['perfil'] == 'aluno') {
          await db.salvarAluno(
            uid,
            Aluno(
              idAuth: uid,
              matricula: u['matricula'] as int,
              nomeCompleto: u['nome'] as String,
              email: u['email'] as String,
              frequencia: 92.5,
              renda: 1500.0,
              riscoEvasao: 0.1,
              turma: '1ª Série A',
            ),
          );

          // --- ADICIONANDO AS DISCIPLINAS E NOTAS PARA O ALUNO ---
          setState(() => _status += "\n📚 Criando boletim para o aluno...");
          List<String> materiasIniciais = [
            'Matemática',
            'Língua Portuguesa',
            'História',
            'Biologia',
          ];

          for (String materia in materiasIniciais) {
            // Cria o documento da disciplina zerado
            await db.adicionarDisciplina(uid, materia);
            // Injeta notas fictícias para a interface ficar bonita no teste
            await db.atualizarDisciplina(uid, materia, [7.5, 8.0, 9.0, 8.5]);
          }
        } else if (u['perfil'] == 'professor') {
          await db.salvarProfessor(
            uid,
            Professor(
              nome: u['nome'] as String,
              email: u['email'] as String,
              telefone: '(00) 0000-0000',
              matricula: 1, // Matrícula fictícia para teste
              // Vinculando a professora às matérias iniciais
              disciplinas: ['Matemática', 'Biologia'],
              salario: null,
              idAuth: uid,
            ),
          );
        } else if (u['perfil'] == 'direcao' || u['perfil'] == 'secretaria') {
          await db.salvarFuncionario(
            uid,
            Funcionario(
              nome: u['nome'] as String,
              email: u['email'] as String,
              telefone: '(00) 0000-0000',
              matricula: 1, // Matrícula fictícia para teste
              perfil: u['perfil'] == 'direcao' ? 'Diretor' : 'Secretário',
              salario: null,
              idAuth: uid,
            ),
          );
        }

        setState(
          () => _status += "\n✅ Dados de ${u['nome']} salvos no Firestore!",
        );
      } catch (e) {
        setState(() => _status += "\n❌ Erro grave em ${u['email']}: $e");
      }
    }

    setState(() {
      _isLoading = false;
      _status +=
          "\n\n🎉 BATERIA CONCLUÍDA! Banco de dados sincronizado e disciplinas adicionadas.";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuração do Banco (TCC)')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Esta tela criará os perfis oficiais ou ATUALIZARÁ o Firestore "
              "caso o e-mail já exista no Authentication.\n\n"
              "• joao@aluno.com (Aluno + Notas)\n"
              "• maria@professor.com (Professor)\n"
              "• carlos@direcao.com (Direção)\n"
              "• pedro@secretaria.com (Secretaria)\n\n"
              "A senha para TODOS é: senha123",
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _criarUsuariosIniciais,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(20),
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      "GERAR/ATUALIZAR USUÁRIOS",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _status,
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
