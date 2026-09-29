import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/telas/reserva/tela_basee.dart';
import 'package:sistema_tcc_final/telas/usuarioAluno/tela_aluno.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/tela_diretoria.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/tela_Professor.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/tela_Professor_reserva1.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/tela_secretaria.dart';
// Certifique-se de que os caminhos para seus widgets antigos estão corretos
import '../widgets/navegador_telas.dart';
import '../widgets/buttons/social_buttons.dart';
import 'tela_home.dart';

class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  // Chave global para validar o formulário
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _senhaController = TextEditingController();
  bool _isLoading = false;

  // Teste para Saber se o Usuário já está logado no Firebase Auth
  @override
  void initState() {
    super.initState();
    // Verifica quem é o usuário logado assim que a tela de login abre
    var usuarioLogado = FirebaseAuth.instance.currentUser;

    if (usuarioLogado == null) {
      print("✅ LOGOUT PERFEITO: Não há nenhum usuário na memória do Firebase.");
    } else {
      print(
        "❌ ATENÇÃO: O usuário ${usuarioLogado.email} ainda está logado no cache!",
      );
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(13), // 0.05 * 255 = 13
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              // Envolvemos a coluna principal em um Form
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // --- Ícone do Topo ---
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0xFF4F46E5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.school_outlined,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- Títulos ---
                    const Text(
                      "Sistema Escolar",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Faça login para acessar o sistema",
                      style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 24),

                    // --- Botões Sociais ---
                    SocialButtons(
                      iconName: 'google_logo',
                      label: 'Entrar com Google',
                      onPressed: () {},
                    ),
                    const SizedBox(height: 12),
                    SocialButtons(
                      iconName: 'Gov.br_logo',
                      label: 'Entrar com Gov.br',
                      onPressed: () {},
                    ),

                    const SizedBox(height: 24),

                    // Divisor "OU"
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(color: Color(0xFFE5E7EB)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            "ou",
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Divider(color: Color(0xFFE5E7EB)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // --- Input de Email com Validação ---
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Email",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration("seu@email.com"),
                      // Validador de Email
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor, informe o e-mail.';
                        }
                        if (!value.contains('@') || !value.contains('.')) {
                          return 'Informe um e-mail válido.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // --- Input de Senha com Validação ---
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Senha",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _senhaController,
                      obscureText: true,
                      decoration: _inputDecoration("••••••••"),
                      // Validador de Senha
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor, informe a senha.';
                        }
                        if (value.length < 6) {
                          return 'A senha deve ter pelo menos 6 caracteres.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // --- Botão Entrar ---
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                // Verifica se o formulário é válido antes de prosseguir
                                if (_formKey.currentState!.validate()) {
                                  // login(_emailController.text, _senhaController.text);

                                  //#TODO: Implementar autenticação real com Firebase Auth ou outro serviço

                                  if (_formKey.currentState!.validate()) {
                                    String emailLimpo = _emailController.text
                                        .trim();
                                    String senhaLimpa = _senhaController.text
                                        .trim();
                                    // TODO: Chamar a função de login real aqui, passando emailLimpo e senhaLimpa
                                    login(context, emailLimpo, senhaLimpa);
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                "Entrar com Email",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 32),
                    const Divider(color: Color(0xFFE5E7EB)),
                    const SizedBox(height: 24),

                    // --- Usuários de Teste ---
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Preenchimento rápido (Teste):",
                        style: TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildUserCartao("joao@aluno.com", "123456", "Aluno"),
                    const SizedBox(height: 12),
                    _buildUserCartao(
                      "maria@professor.com",
                      "123456",
                      "Professor",
                    ),
                    _buildUserCartao("carlos@direcao.com", "123456", "Diretor"),
                    _buildUserCartao(
                      "ana@coordenacao.com",
                      "123456",
                      "Coordenacao",
                    ),
                    _buildUserCartao(
                      "pedro@secretaria.com",
                      "123456",
                      "Secretaria",
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey[400]),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Color(0xFF4F46E5)),
      ),
      // Estilo da mensagem de erro (vermelho)
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
    );
  }

  Widget _buildUserCartao(String email, String senha, String funcao) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                email,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF374151),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                funcao,
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
            ],
          ),
          TextButton(
            onPressed: () {
              // Opcional: Limpar mensagens de erro ao preencher automaticamente
              _formKey.currentState?.reset();
              setState(() {
                _emailController.text = email;
                _senhaController.text = senha;
              });
            },
            child: const Text(
              "Usar",
              style: TextStyle(
                color: Color(0xFF4F46E5),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void login(BuildContext context, String email, String senha) async {
    setState(() => _isLoading = true);

    print("1. O botão foi clicado. Tentando logar com: $email"); // <--- AQUI

    try {
      print("2. Iniciando requisição no Firebase Auth..."); // <--- AQUI

      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: senha);

      String uidUsuario = userCredential.user!.uid;
      print(
        "3. Auth deu certo! O ID (UID) gerado foi: ${userCredential.user?.uid}",
      ); // <--- AQUI

      var db = FirebaseFirestore.instance;
      print(
        "4. Buscando no Firestore o email: $email na coleção DBSistemaTcc...",
      ); // <--- AQUI

      DocumentSnapshot docSnapshot = await db
          .collection('DBSistemaTCC')
          .doc(uidUsuario)
          .get();

      print(
        "5. Firestore respondeu! Encontrou ${docSnapshot.exists ? 1 : 0} documento(s).",
      ); // <--- AQUI

      if (!mounted) return;

      if (docSnapshot.exists) {
        var userData = docSnapshot.data() as Map<String, dynamic>;
        String tipoPerfil = userData['perfil'] ?? 'aluno';

        print(
          "6. Perfil encontrado: $tipoPerfil. Redirecionando...",
        ); // <--- AQUI

        if (tipoPerfil == 'aluno') {
          NavegadorTelas().navegarSemRetorno(context, const TelaAlunoNotas());
        } else if (tipoPerfil == 'coordenacao') {
          // ... (suas rotas)
        } else if (tipoPerfil == 'professor') {
          NavegadorTelas().navegarSemRetorno(context, const TelaProfessor());
        } else if (tipoPerfil == 'direcao') {
          NavegadorTelas().navegarSemRetorno(
            context,
            const TelaDiretoriaPrincipal(),
          );
        } else if (tipoPerfil == 'secretaria') {
          NavegadorTelas().navegarSemRetorno(
            context,
            TelaSecretariaPrincipal(),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil não encontrado no banco.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      print("ERRO DO FIREBASE AUTH: ${e.code} - ${e.message}");
      // ... (sua mensagem de erro)
    } catch (error) {
      print("ERRO GERAL INESPERADO: $error");
    } finally {
      if (mounted) setState(() => _isLoading = false);
      print("7. Fim da função login."); // <--- AQUI
    }
  }

  // O BuildContext precisa ser recebido por parâmetro
  void loginVelho2(BuildContext context, String email, String senha) async {
    var db = FirebaseFirestore.instance;

    try {
      // 1. Busca no Firestore o documento exato onde email e senha batem
      QuerySnapshot querySnapshot = await db
          .collection('DBSistemaTcc')
          .where('email', isEqualTo: email)
          .where('senha', isEqualTo: senha)
          .limit(1) // Otimiza a leitura buscando no máximo 1 resultado
          .get();

      // 2. Verifica se a query encontrou o usuário no banco
      if (querySnapshot.docs.isNotEmpty) {
        // Extrai os dados reais do usuário encontrado
        var userData = querySnapshot.docs.first.data() as Map<String, dynamic>;

        // 3. Puxa o campo de permissão gravado no Firestore (ex: 'aluno', 'professor')
        String tipoPerfil = userData['perfil'] ?? 'aluno';

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Login simulado: $email')));

        // 4. Redireciona com base na informação dinâmica do banco
        if (tipoPerfil == 'aluno') {
          NavegadorTelas().navegarSemRetorno(context, TelaAlunoNotas());
        } else if (tipoPerfil == 'coordenacao') {
          NavegadorTelas().navegarSemRetorno(context, TelaHome());
        } else if (tipoPerfil == 'professor') {
          NavegadorTelas().navegarSemRetorno(context, TelaProfessor());
        }
      } else {
        // Nenhum usuário do Firestore correspondeu ao email/senha digitados
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Credenciais inválidas.')));
      }
    } catch (error) {
      print('Erro: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao conectar com o banco de dados.')),
      );
    }
  }
}
