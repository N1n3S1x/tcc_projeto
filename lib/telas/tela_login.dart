import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/telas/reserva/tela_basee.dart';
import 'package:sistema_tcc_final/telas/usuarioAluno/tela_aluno.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/tela_Professor.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/tela_Professor_reserva1.dart';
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
                        onPressed: () {
                          // Verifica se o formulário é válido antes de prosseguir
                          if (_formKey.currentState!.validate()) {
                            // login(_emailController.text, _senhaController.text);
                            var email = _emailController.text = _emailController
                                .text
                                .trim();
                            var senha = _senhaController.text = _senhaController
                                .text
                                .trim();
                            //#TODO: Implementar autenticação real com Firebase Auth ou outro serviço
                            if (email == 'joao@aluno.com') {
                              NavegadorTelas().navegarSemRetorno(
                                context,
                                TelaAlunoNotas(),
                              );
                            } else if (email == 'ana@coordenacao.com' &&
                                senha == '123456') {
                              NavegadorTelas().navegarSemRetorno(
                                context,
                                TelaHome(),
                              );
                            } else if (email == 'maria@professor.com' &&
                                senha == '123456') {
                              NavegadorTelas().navegarSemRetorno(
                                context,
                                TelaProfessorReserva11(),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Credenciais inválidas.'),
                                ),
                              );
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
                        child: const Text(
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

  void login(String email, String senha) {
    // Se chegou aqui, os campos já foram validados e não estão vazios
    var db = FirebaseFirestore.instance;
    final user = <String, dynamic>{'email': email, 'senha': senha};

    db
        .collection('DBSistemaTcc')
        .add(user)
        .then((DocumentReference doc) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Login simulado: $email')));

          if (email == 'joao@aluno.com') {
            NavegadorTelas().navegarSemRetorno(context, TelaAlunoNotas());
          } else if (email == 'ana@coordenacao.com' && senha == '123456') {
            NavegadorTelas().navegarSemRetorno(context, TelaHome());
          } else if (email == 'maria@professor.com' && senha == '123456') {
            NavegadorTelas().navegarSemRetorno(
              context,
              TelaProfessor(),
            ); // teamplate professer TelaProfessor()
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Credenciais inválidas.')),
            );
          }
        })
        .catchError((error) {
          print('Erro: $error');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erro ao conectar com o banco de dados.'),
            ),
          );
        });
  }
}
