import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/perfis.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/telas/recuperar_senha.dart';
import 'package:sistema_tcc_final/telas/tela_trocar_senha.dart';
import 'package:sistema_tcc_final/telas/usuarioAluno/tela_aluno.dart';
import 'package:sistema_tcc_final/telas/usuarioDiretoria/tela_diretoria.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/tela_Professor.dart';
import 'package:sistema_tcc_final/telas/usuarioScretaria/tela_secretaria.dart';
// Certifique-se de que os caminhos para seus widgets antigos estão corretos
import '../widgets/navegador_telas.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

/// Mensagem para o usuário a partir do código de erro do Firebase Auth (os
/// códigos são os mesmos em web, Android e Windows).
String mensagemErroLogin(String codigo) => switch (codigo) {
  'invalid-credential' ||
  'invalid-login-credentials' ||
  'wrong-password' ||
  'user-not-found' => 'E-mail ou senha incorretos.',
  'invalid-email' => 'E-mail inválido.',
  'user-disabled' => 'Esta conta foi desativada. Procure a secretaria.',
  'too-many-requests' =>
    'Muitas tentativas seguidas. Aguarde alguns minutos e tente de novo.',
  'network-request-failed' =>
    'Sem conexão com a internet. Verifique a rede e tente de novo.',
  _ => 'Não foi possível entrar. Tente novamente.',
};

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
      backgroundColor: EstilosApp.primariaSuave,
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
                    color: EstilosApp.cardShadow,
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
                        color: EstilosApp.primary,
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
                        color: EstilosApp.tituloCartao,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Faça login para acessar o sistema",
                      style: TextStyle(
                        fontSize: 14,
                        color: EstilosApp.textoSecundario,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- Botões Sociais ---
                    // SocialButtons(
                    //   iconName: 'google_logo',
                    //   label: 'Entrar com Google',
                    //   onPressed: () {},
                    // ),
                    // const SizedBox(height: 12),
                    // SocialButtons(
                    //   iconName: 'Gov.br_logo',
                    //   label: 'Entrar com Gov.br',
                    //   onPressed: () {},
                    // ),
                    const SizedBox(height: 24),

                    // Divisor "OU"
                    // Row(
                    //   children: [
                    //     const Expanded(
                    //       child: Divider(color: EstilosApp.border),
                    //     ),
                    //     Padding(
                    //       padding: const EdgeInsets.symmetric(horizontal: 10),
                    //       child: Text(
                    //         "ou",
                    //         style: TextStyle(
                    //           color: EstilosApp.textoDica,
                    //           fontSize: 14,
                    //         ),
                    //       ),
                    //     ),
                    //     const Expanded(
                    //       child: Divider(color: EstilosApp.border),
                    //     ),
                    //   ],
                    // ),
                    // const SizedBox(height: 24),

                    // --- Input de Email com Validação ---
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Email",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: EstilosApp.rotuloCampo,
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
                          color: EstilosApp.rotuloCampo,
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

                    // --- Esqueci minha senha ---
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _isLoading
                            ? null
                            : () => abrirRecuperacaoDeSenha(
                                context,
                                emailInicial: _emailController.text,
                              ),
                        child: const Text("Esqueci minha senha"),
                      ),
                    ),
                    const SizedBox(height: 12),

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
                          backgroundColor: EstilosApp.primary,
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

                    // --- Usuários de Teste ---
                    // Só em `flutter run`: a versão publicada não traz estas senhas
                    if (kDebugMode) ...[
                      const SizedBox(height: 32),
                      const Divider(color: EstilosApp.border),
                      const SizedBox(height: 24),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Preenchimento rápido (Teste):",
                          style: TextStyle(
                            color: EstilosApp.textoSecundario,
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
                      _buildUserCartao(
                        "carlos@direcao.com",
                        "123456",
                        "Diretor",
                      ),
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
      hintStyle: TextStyle(color: EstilosApp.textoDica),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: EstilosApp.bordaCampo),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: EstilosApp.bordaCampo),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: EstilosApp.primary),
      ),
      // Estilo da mensagem de erro (vermelho)
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: EstilosApp.perigo),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: EstilosApp.perigo, width: 2),
      ),
    );
  }

  Widget _buildUserCartao(String email, String senha, String funcao) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: EstilosApp.superficieSuave,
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
                  color: EstilosApp.rotuloCampo,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                funcao,
                style: const TextStyle(
                  fontSize: 13,
                  color: EstilosApp.textoSecundario,
                ),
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
                color: EstilosApp.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarErro(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), backgroundColor: EstilosApp.perigo),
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

      if (!context.mounted) return;

      if (docSnapshot.exists) {
        var userData = docSnapshot.data() as Map<String, dynamic>;
        String tipoPerfil = perfilCanonico(userData['perfil']) ?? 'aluno';
        // Troca de e-mail confirmada pelo link: o cadastro passa a ter o novo
        unawaited(
          sincronizarEmailDaConta(
            banco: db,
            uid: uidUsuario,
            emailDaConta: userCredential.user!.email,
            cadastro: userData,
            ehAluno: tipoPerfil == perfilAluno,
          ),
        );

        print(
          "6. Perfil encontrado: $tipoPerfil. Redirecionando...",
        ); // <--- AQUI

        final Widget destino = switch (tipoPerfil) {
          'coordenacao' ||
          'direcao' => TelaDiretoriaPrincipal(perfil: tipoPerfil),
          'professor' => const TelaProfessor(),
          'secretaria' => TelaSecretariaPrincipal(),
          _ => const TelaAlunoNotas(),
        };
        // Com senha provisória, a pessoa só chega ao sistema depois de criar a dela
        NavegadorTelas().navegarSemRetorno(
          context,
          precisaTrocarSenha(userData)
              ? TelaTrocarSenha(senhaProvisoria: senha, telaSeguinte: destino)
              : destino,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil não encontrado no banco.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      print("ERRO DO FIREBASE AUTH: ${e.code} - ${e.message}");
      if (context.mounted) _mostrarErro(context, mensagemErroLogin(e.code));
    } catch (error) {
      print("ERRO GERAL INESPERADO: $error");
      if (context.mounted) _mostrarErro(context, mensagemErroLogin(''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
      print("7. Fim da função login."); // <--- AQUI
    }
  }
}
