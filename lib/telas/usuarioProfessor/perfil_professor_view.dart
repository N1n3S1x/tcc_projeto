import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// TELA 5: MEU PERFIL (o professor edita os próprios dados e a senha)
// ============================================================================
// Turmas, disciplinas, e-mail e matrícula são definidos pela secretaria e só
// aparecem aqui. As regras do Firestore deixam o professor mudar apenas o nome
// e o telefone do próprio documento em `professores`.

/// O que a tela faz no banco e na conta (os testes trocam por uma versão falsa).
abstract class AcoesPerfilProfessor {
  Future<void> salvarDados(
    String uid, {
    required String nome,
    required String telefone,
  });

  /// Lança FirebaseAuthException se a senha atual estiver errada.
  Future<void> trocarSenha({
    required String senhaAtual,
    required String novaSenha,
  });
}

class AcoesPerfilFirebase implements AcoesPerfilProfessor {
  const AcoesPerfilFirebase();

  @override
  Future<void> salvarDados(
    String uid, {
    required String nome,
    required String telefone,
  }) => FirebaseFirestore.instance.collection('professores').doc(uid).update({
    'nome': nome,
    'telefone': telefone,
    'dadosAtualizadosEm': FieldValue.serverTimestamp(),
  });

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

class PerfilProfessorView extends StatelessWidget {
  final Professor professor;
  final AcoesPerfilProfessor acoes;

  const PerfilProfessorView({
    super.key,
    required this.professor,
    this.acoes = const AcoesPerfilFirebase(),
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Meu perfil",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: EstilosApp.textDark,
                ),
              ),
              const Text(
                "Seus dados de contato e a sua senha de acesso.",
                style: TextStyle(color: Colors.black87),
              ),
              const SizedBox(height: 24),
              _DadosPessoais(
                // Recomeça o formulário quando os dados salvos mudam
                key: ValueKey('${professor.nome}|${professor.telefone}'),
                professor: professor,
                acoes: acoes,
              ),
              const SizedBox(height: 24),
              _TrocaDeSenha(acoes: acoes),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Peças comuns
// ---------------------------------------------------------------------------
class _Secao extends StatelessWidget {
  final String titulo;
  final String? descricao;
  final List<Widget> filhos;

  const _Secao({required this.titulo, this.descricao, required this.filhos});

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
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
          const SizedBox(height: 20),
          ...filhos,
        ],
      ),
    );
  }
}

InputDecoration _decoracao(String rotulo, {String? dica, Widget? sufixo}) =>
    InputDecoration(
      labelText: rotulo,
      hintText: dica,
      suffixIcon: sufixo,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );

Widget _informacao(String rotulo, String valor) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(rotulo, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      const SizedBox(height: 2),
      Text(valor, style: const TextStyle(color: EstilosApp.textDark)),
    ],
  ),
);

Widget _botaoSalvar({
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
// Dados pessoais
// ---------------------------------------------------------------------------
class _DadosPessoais extends StatefulWidget {
  final Professor professor;
  final AcoesPerfilProfessor acoes;

  const _DadosPessoais({
    super.key,
    required this.professor,
    required this.acoes,
  });

  @override
  State<_DadosPessoais> createState() => _DadosPessoaisState();
}

class _DadosPessoaisState extends State<_DadosPessoais> {
  final _formulario = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.professor.nome ?? '');
  late final _telefone = TextEditingController(
    text: widget.professor.telefone ?? '',
  );
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _nome.addListener(_atualizar);
    _telefone.addListener(_atualizar);
  }

  void _atualizar() => setState(() {});

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  bool get _mudou =>
      _nome.text.trim() != (widget.professor.nome ?? '').trim() ||
      _telefone.text.trim() != (widget.professor.telefone ?? '').trim();

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    // Cada aviso substitui o anterior (senão o novo espera o antigo sumir)
    final mensageiro = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final nome = _nome.text.trim().split(RegExp(r'\s+')).join(' ');
    final telefone = formatarTelefone(_telefone.text)!;
    setState(() => _salvando = true);
    try {
      await widget.acoes.salvarDados(
        widget.professor.id!,
        nome: nome,
        telefone: telefone,
      );
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text("Dados atualizados."),
            backgroundColor: Colors.green,
          ),
        );
    } catch (erro) {
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text("Não foi possível salvar os dados: $erro"),
            backgroundColor: Colors.red,
          ),
        );
    }
    // Se deu certo, o perfil chega atualizado e este formulário é recriado
    if (mounted) setState(() => _salvando = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.professor;
    String lista(List<String> itens) {
      final validos = itens.where((i) => !i.startsWith('Nenhuma')).toList();
      return validos.isEmpty ? 'Nenhuma vinculada' : validos.join(', ');
    }

    return _Secao(
      titulo: "Dados pessoais",
      descricao:
          "Turmas, disciplinas e e-mail de acesso são definidos pela secretaria.",
      filhos: [
        Form(
          key: _formulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nome,
                enabled: !_salvando,
                textCapitalization: TextCapitalization.words,
                decoration: _decoracao("Nome completo"),
                validator: (v) => (v ?? '').trim().length < 3
                    ? "Informe o seu nome completo"
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _telefone,
                enabled: !_salvando,
                keyboardType: TextInputType.phone,
                decoration: _decoracao(
                  "Telefone (opcional)",
                  dica: "(91) 99999-0000",
                ),
                validator: (v) => formatarTelefone(v ?? '') == null
                    ? "Use o DDD e o número, com 10 ou 11 dígitos"
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _informacao("E-mail de acesso", p.email ?? '—'),
        _informacao("Matrícula", p.matricula.toString()),
        _informacao("Turmas", lista(p.turmas)),
        _informacao("Disciplinas", lista(p.disciplinas)),
        const SizedBox(height: 4),
        _botaoSalvar(
          texto: "Salvar dados",
          textoSalvando: "Salvando...",
          salvando: _salvando,
          icone: Icons.save_outlined,
          aoClicar: _mudou ? _salvar : null,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Senha
// ---------------------------------------------------------------------------
class _TrocaDeSenha extends StatefulWidget {
  final AcoesPerfilProfessor acoes;

  const _TrocaDeSenha({required this.acoes});

  @override
  State<_TrocaDeSenha> createState() => _TrocaDeSenhaState();
}

class _TrocaDeSenhaState extends State<_TrocaDeSenha> {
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
      await widget.acoes.trocarSenha(
        senhaAtual: _atual.text,
        novaSenha: _nova.text,
      );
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
        backgroundColor: erro == null ? Colors.green : Colors.red,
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
      decoration: _decoracao(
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
    return _Secao(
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
        _botaoSalvar(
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
