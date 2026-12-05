import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// ESQUECI MINHA SENHA (tela de login)
// ============================================================================
// O Firebase manda ao e-mail um link para a pessoa criar uma senha nova. A
// resposta é a mesma havendo ou não uma conta com aquele e-mail: a tela não
// revela quem tem conta na escola.

Future<void> abrirRecuperacaoDeSenha(
  BuildContext context, {
  String emailInicial = '',
}) => showDialog<void>(
  context: context,
  builder: (_) => DialogoRecuperarSenha(
    emailInicial: emailInicial,
    enviar: (email) => enviarLinkRecuperacao(FirebaseAuth.instance, email),
  ),
);

class DialogoRecuperarSenha extends StatefulWidget {
  final String emailInicial;

  /// Envia o link (os testes trocam por uma versão falsa).
  final Future<void> Function(String email) enviar;

  const DialogoRecuperarSenha({
    super.key,
    this.emailInicial = '',
    required this.enviar,
  });

  @override
  State<DialogoRecuperarSenha> createState() => _DialogoRecuperarSenhaState();
}

class _DialogoRecuperarSenhaState extends State<DialogoRecuperarSenha> {
  final _formulario = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.emailInicial.trim());
  bool _enviando = false;
  String? _erro;
  String? _enviadoPara; // preenchido quando o link foi pedido

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    final email = _email.text.trim();
    setState(() {
      _enviando = true;
      _erro = null;
    });
    String? erro;
    try {
      await widget.enviar(email);
    } on FirebaseAuthException catch (e) {
      erro = mensagemErroRecuperacao(e.code);
    } catch (_) {
      erro = mensagemErroRecuperacao('');
    }
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _erro = erro;
      if (erro == null) _enviadoPara = email;
    });
  }

  @override
  Widget build(BuildContext context) {
    final enviado = _enviadoPara != null;
    return AlertDialog(
      title: Text(enviado ? "Confira o seu e-mail" : "Recuperar a senha"),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: enviado
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.mark_email_read_outlined,
                    size: 48,
                    color: EstilosApp.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Se houver uma conta com $_enviadoPara, enviamos para ele "
                    "um link para você criar uma senha nova. Confira também a "
                    "caixa de spam. O link vale por pouco tempo.",
                    textAlign: TextAlign.center,
                  ),
                ],
              )
            : Form(
                key: _formulario,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Informe o e-mail que você usa para entrar. Vamos "
                      "mandar para ele um link para criar uma senha nova.",
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      enabled: !_enviando,
                      autofocus: widget.emailInicial.isEmpty,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: "E-mail",
                        hintText: "seu@email.com",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      validator: (v) => emailValido(v ?? '')
                          ? null
                          : "Informe um e-mail válido",
                      onFieldSubmitted: (_) => _enviar(),
                    ),
                    if (_erro != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _erro!,
                        style: const TextStyle(color: EstilosApp.perigo),
                      ),
                    ],
                  ],
                ),
              ),
      ),
      actions: enviado
          ? [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text("Voltar ao login"),
              ),
            ]
          : [
              TextButton(
                onPressed: _enviando ? null : () => Navigator.of(context).pop(),
                child: const Text("Cancelar"),
              ),
              FilledButton(
                onPressed: _enviando ? null : _enviar,
                child: Text(_enviando ? "Enviando..." : "Enviar link"),
              ),
            ],
    );
  }
}
