import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/perfil_comum.dart';

// ============================================================================
// ALUNO → MEU PERFIL (e-mail de acesso e senha)
// ============================================================================
// Nome, matrícula e turma são da secretaria e só aparecem aqui. O e-mail novo
// só vale depois que o aluno clica no link que o Firebase manda para ele; no
// login seguinte o app copia o e-mail novo para o cadastro da escola.

/// O que a tela faz na conta (os testes trocam por uma versão falsa).
abstract class AcoesPerfilAluno {
  /// Lança FirebaseAuthException se a senha atual estiver errada.
  Future<void> trocarEmail({
    required String senhaAtual,
    required String novoEmail,
  });

  /// Lança FirebaseAuthException se a senha atual estiver errada.
  Future<void> trocarSenha({
    required String senhaAtual,
    required String novaSenha,
  });
}

class AcoesPerfilAlunoFirebase implements AcoesPerfilAluno {
  const AcoesPerfilAlunoFirebase();

  @override
  Future<void> trocarEmail({
    required String senhaAtual,
    required String novoEmail,
  }) => trocarEmailComSenhaAtual(
    FirebaseAuth.instance,
    senhaAtual: senhaAtual,
    novoEmail: novoEmail,
  );

  @override
  Future<void> trocarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) => trocarSenhaComSenhaAtual(
    FirebaseAuth.instance,
    senhaAtual: senhaAtual,
    novaSenha: novaSenha,
  );
}

class PerfilAlunoView extends StatelessWidget {
  final String nome;
  final String matricula;
  final String turma;
  final String emailAtual;
  final AcoesPerfilAluno acoes;

  const PerfilAlunoView({
    super.key,
    required this.nome,
    required this.matricula,
    required this.turma,
    required this.emailAtual,
    this.acoes = const AcoesPerfilAlunoFirebase(),
  });

  @override
  Widget build(BuildContext context) {
    // Align: a página do aluno estica o conteúdo na largura toda
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecaoPerfil(
              titulo: "Seus dados",
              descricao:
                  "Para corrigir algum destes dados, procure a secretaria.",
              filhos: [
                informacaoPerfil("Nome", nome),
                informacaoPerfil("Matrícula", matricula),
                informacaoPerfil("Turma", turma),
              ],
            ),
            const SizedBox(height: 24),
            _TrocaDeEmail(emailAtual: emailAtual, acoes: acoes),
            const SizedBox(height: 24),
            TrocaDeSenhaPerfil(trocarSenha: acoes.trocarSenha),
          ],
        ),
      ),
    );
  }
}

class _TrocaDeEmail extends StatefulWidget {
  final String emailAtual;
  final AcoesPerfilAluno acoes;

  const _TrocaDeEmail({required this.emailAtual, required this.acoes});

  @override
  State<_TrocaDeEmail> createState() => _TrocaDeEmailState();
}

class _TrocaDeEmailState extends State<_TrocaDeEmail> {
  final _formulario = GlobalKey<FormState>();
  final _novo = TextEditingController();
  final _senha = TextEditingController();
  bool _ocultar = true;
  bool _enviando = false;
  String? _linkEnviadoPara;

  @override
  void dispose() {
    _novo.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    final mensageiro = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final novo = _novo.text.trim().toLowerCase();
    setState(() => _enviando = true);
    String? erro;
    try {
      await widget.acoes.trocarEmail(senhaAtual: _senha.text, novoEmail: novo);
    } on FirebaseAuthException catch (e) {
      erro = mensagemErroTrocaEmail(e.code);
    } catch (_) {
      erro = mensagemErroTrocaEmail('');
    }
    if (!mounted) return;
    setState(() {
      _enviando = false;
      if (erro == null) {
        _linkEnviadoPara = novo;
        _formulario.currentState!.reset();
        _novo.clear();
        _senha.clear();
      }
    });
    mensageiro.showSnackBar(
      SnackBar(
        content: Text(erro ?? "Link de confirmação enviado para $novo."),
        backgroundColor: erro == null ? EstilosApp.sucesso : EstilosApp.perigo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SecaoPerfil(
      titulo: "E-mail de acesso",
      descricao:
          "Vamos mandar um link para o e-mail novo. Ele só passa a valer "
          "depois que você clicar no link.",
      filhos: [
        informacaoPerfil("E-mail atual", widget.emailAtual),
        if (_linkEnviadoPara != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: EstilosApp.infoFundo,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              "Enviamos um link para $_linkEnviadoPara. Abra esse e-mail e "
              "clique no link para confirmar a troca. Depois, saia e entre de "
              "novo usando o e-mail novo. Até lá, continue entrando com o "
              "atual.",
            ),
          ),
        Form(
          key: _formulario,
          child: Column(
            children: [
              TextFormField(
                controller: _novo,
                enabled: !_enviando,
                keyboardType: TextInputType.emailAddress,
                decoration: decoracaoCampoPerfil(
                  "Novo e-mail",
                  dica: "seu@email.com",
                ),
                validator: (v) {
                  final email = (v ?? '').trim().toLowerCase();
                  if (!emailValido(email)) return "Informe um e-mail válido";
                  if (email == widget.emailAtual.toLowerCase()) {
                    return "Este já é o seu e-mail";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _senha,
                enabled: !_enviando,
                obscureText: _ocultar,
                decoration: decoracaoCampoPerfil(
                  "Senha atual",
                  sufixo: IconButton(
                    tooltip: _ocultar ? "Mostrar senha" : "Ocultar senha",
                    icon: Icon(
                      _ocultar ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() => _ocultar = !_ocultar),
                  ),
                ),
                validator: (v) =>
                    (v ?? '').isEmpty ? "Digite a senha atual" : null,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        botaoSalvarPerfil(
          texto: "Enviar link de confirmação",
          textoSalvando: "Enviando...",
          salvando: _enviando,
          icone: Icons.mark_email_read_outlined,
          aoClicar: _enviar,
        ),
      ],
    );
  }
}
