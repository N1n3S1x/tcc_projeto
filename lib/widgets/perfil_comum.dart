import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ---------------------------------------------------------------------------
// Peças das telas "Meu perfil" (professor e aluno)
// ---------------------------------------------------------------------------
class SecaoPerfil extends StatelessWidget {
  final String titulo;
  final String? descricao;
  final List<Widget> filhos;

  const SecaoPerfil({
    super.key,
    required this.titulo,
    this.descricao,
    required this.filhos,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          if (descricao != null) ...[
            const SizedBox(height: 4),
            Text(
              descricao!,
              style: const TextStyle(
                fontSize: 13,
                color: EstilosApp.textoSecundario,
              ),
            ),
          ],
          const SizedBox(height: 20),
          ...filhos,
        ],
      ),
    );
  }
}

InputDecoration decoracaoCampoPerfil(
  String rotulo, {
  String? dica,
  Widget? sufixo,
}) => InputDecoration(
  labelText: rotulo,
  hintText: dica,
  suffixIcon: sufixo,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
);

Widget informacaoPerfil(String rotulo, String valor) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        rotulo,
        style: const TextStyle(fontSize: 12, color: EstilosApp.textoSecundario),
      ),
      const SizedBox(height: 2),
      Text(valor, style: const TextStyle(color: EstilosApp.textDark)),
    ],
  ),
);

Widget botaoSalvarPerfil({
  required String texto,
  required String textoSalvando,
  required bool salvando,
  required VoidCallback? aoClicar,
  required IconData icone,
}) => ElevatedButton.icon(
  onPressed: salvando ? null : aoClicar,
  icon: salvando
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(icone),
  label: Text(salvando ? textoSalvando : texto),
  style: ElevatedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
  ),
);

// ---------------------------------------------------------------------------
// Senha
// ---------------------------------------------------------------------------
/// Formulário de troca de senha: senha atual, nova e confirmação.
class TrocaDeSenhaPerfil extends StatefulWidget {
  /// Lança FirebaseAuthException se a senha atual estiver errada.
  final Future<void> Function({
    required String senhaAtual,
    required String novaSenha,
  })
  trocarSenha;

  const TrocaDeSenhaPerfil({super.key, required this.trocarSenha});

  @override
  State<TrocaDeSenhaPerfil> createState() => _TrocaDeSenhaPerfilState();
}

class _TrocaDeSenhaPerfilState extends State<TrocaDeSenhaPerfil> {
  final _formulario = GlobalKey<FormState>();
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _ocultar = true;
  bool _salvando = false;

  @override
  void dispose() {
    _atual.dispose();
    _nova.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _trocar() async {
    if (!_formulario.currentState!.validate()) return;
    // Cada aviso substitui o anterior (senão o novo espera o antigo sumir)
    final mensageiro = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    setState(() => _salvando = true);
    String? erro;
    try {
      await widget.trocarSenha(senhaAtual: _atual.text, novaSenha: _nova.text);
    } on FirebaseAuthException catch (e) {
      erro = mensagemErroSenhaAtual(e.code);
    } catch (_) {
      erro = mensagemErroSenhaAtual('');
    }
    if (!mounted) return;
    setState(() => _salvando = false);
    if (erro == null) {
      _formulario.currentState!.reset();
      _atual.clear();
      _nova.clear();
      _confirmacao.clear();
    }
    mensageiro.showSnackBar(
      SnackBar(
        content: Text(
          erro ?? "Senha alterada. Use a nova senha no próximo login.",
        ),
        backgroundColor: erro == null ? EstilosApp.sucesso : EstilosApp.perigo,
      ),
    );
  }

  Widget _campo(
    String rotulo,
    TextEditingController controlador,
    String? Function(String?) validar,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controlador,
      obscureText: _ocultar,
      enabled: !_salvando,
      decoration: decoracaoCampoPerfil(
        rotulo,
        sufixo: IconButton(
          tooltip: _ocultar ? "Mostrar senhas" : "Ocultar senhas",
          icon: Icon(_ocultar ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _ocultar = !_ocultar),
        ),
      ),
      validator: validar,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SecaoPerfil(
      titulo: "Senha",
      descricao: "Para trocar, confirme primeiro a senha que você usa hoje.",
      filhos: [
        Form(
          key: _formulario,
          child: Column(
            children: [
              _campo(
                "Senha atual",
                _atual,
                (v) => (v ?? '').isEmpty ? "Digite a senha atual" : null,
              ),
              _campo("Nova senha", _nova, (v) {
                final senha = v ?? '';
                if (senha.length < 6) return "Use ao menos 6 caracteres";
                if (senha == _atual.text) {
                  return "Use uma senha diferente da atual";
                }
                return null;
              }),
              _campo(
                "Confirme a nova senha",
                _confirmacao,
                (v) => v == _nova.text ? null : "As senhas não são iguais",
              ),
            ],
          ),
        ),
        botaoSalvarPerfil(
          texto: "Trocar senha",
          textoSalvando: "Trocando...",
          salvando: _salvando,
          icone: Icons.lock_reset,
          aoClicar: _trocar,
        ),
      ],
    );
  }
}
