import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/telas/tela_login.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/navegador_telas.dart';

// ============================================================================
// TROCA OBRIGATÓRIA DE SENHA
// ============================================================================
// Aparece logo depois do login de quem entrou com a senha provisória definida
// pela secretaria: sem criar uma senha própria, a pessoa não chega ao sistema.

String mensagemErroTrocaSenha(String codigo) => switch (codigo) {
  'weak-password' => 'Escolha uma senha mais forte, com ao menos 6 caracteres.',
  'requires-recent-login' => 'Sua sessão expirou. Saia e entre de novo.',
  'network-request-failed' =>
    'Sem conexão com a internet. Verifique a rede e tente de novo.',
  _ => 'Não foi possível salvar a senha. Tente novamente.',
};

Future<void> _sairParaLogin(BuildContext context) async {
  await FirebaseAuth.instance.signOut();
  if (context.mounted) {
    NavegadorTelas().navegarSemRetorno(context, const TelaLogin());
  }
}

class TelaTrocarSenha extends StatefulWidget {
  final String senhaProvisoria;
  final Widget telaSeguinte;
  final Future<void> Function(String novaSenha) salvar;
  final Future<void> Function(BuildContext context) sair;

  const TelaTrocarSenha({
    super.key,
    required this.senhaProvisoria,
    required this.telaSeguinte,
    this.salvar = trocarSenhaProvisoria,
    this.sair = _sairParaLogin,
  });

  @override
  State<TelaTrocarSenha> createState() => _TelaTrocarSenhaState();
}

class _TelaTrocarSenhaState extends State<TelaTrocarSenha> {
  final _formulario = GlobalKey<FormState>();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _ocultar = true;
  bool _salvando = false;

  @override
  void dispose() {
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _salvando = true);
    String? erro;
    try {
      await widget.salvar(_senha.text);
    } on FirebaseAuthException catch (e) {
      erro = mensagemErroTrocaSenha(e.code);
    } catch (_) {
      erro = mensagemErroTrocaSenha('');
    }
    if (!mounted) return;
    if (erro == null) {
      NavegadorTelas().navegarSemRetorno(context, widget.telaSeguinte);
      return;
    }
    setState(() => _salvando = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(erro), backgroundColor: EstilosApp.perigo),
    );
  }

  Widget _campo(
    String rotulo,
    String dica,
    TextEditingController controlador,
    String? Function(String?) validar,
  ) {
    OutlineInputBorder contorno(Color cor, {double largura = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: cor, width: largura),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: EstilosApp.rotuloCampo,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controlador,
          obscureText: _ocultar,
          enabled: !_salvando,
          decoration: InputDecoration(
            hintText: dica,
            hintStyle: TextStyle(color: EstilosApp.textoDica),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: contorno(EstilosApp.bordaCampo),
            enabledBorder: contorno(EstilosApp.bordaCampo),
            focusedBorder: contorno(EstilosApp.primary),
            errorBorder: contorno(EstilosApp.perigo),
            focusedErrorBorder: contorno(EstilosApp.perigo, largura: 2),
            suffixIcon: IconButton(
              tooltip: _ocultar ? "Mostrar senha" : "Ocultar senha",
              icon: Icon(
                _ocultar ? Icons.visibility : Icons.visibility_off,
                color: EstilosApp.textoSecundario,
              ),
              onPressed: () => setState(() => _ocultar = !_ocultar),
            ),
          ),
          validator: validar,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // no Android, o botão voltar não pula esta etapa
      child: Scaffold(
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
                child: Form(
                  key: _formulario,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: EstilosApp.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        "Crie sua senha",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: EstilosApp.tituloCartao,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Você entrou com uma senha provisória. Para continuar, crie uma senha que só você conheça.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: EstilosApp.textoSecundario,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _campo("Nova senha", "••••••••", _senha, (v) {
                        final senha = v ?? '';
                        if (senha.length < 6) {
                          return "Use ao menos 6 caracteres";
                        }
                        if (senha == widget.senhaProvisoria) {
                          return "Use uma senha diferente da provisória";
                        }
                        return null;
                      }),
                      const SizedBox(height: 20),
                      _campo(
                        "Confirme a nova senha",
                        "••••••••",
                        _confirmacao,
                        (v) => v == _senha.text
                            ? null
                            : "As senhas não são iguais",
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _salvando ? null : _salvar,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: EstilosApp.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            _salvando ? "Salvando..." : "Salvar e entrar",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _salvando
                            ? null
                            : () => widget.sair(context),
                        style: TextButton.styleFrom(
                          foregroundColor: EstilosApp.textoSecundario,
                        ),
                        child: const Text("Sair"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
