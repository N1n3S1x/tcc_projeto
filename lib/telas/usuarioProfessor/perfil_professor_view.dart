import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/sessao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/perfil_comum.dart';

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
                style: TextStyle(color: EstilosApp.textDark),
              ),
              const SizedBox(height: 24),
              _DadosPessoais(
                // Recomeça o formulário quando os dados salvos mudam
                key: ValueKey('${professor.nome}|${professor.telefone}'),
                professor: professor,
                acoes: acoes,
              ),
              const SizedBox(height: 24),
              TrocaDeSenhaPerfil(trocarSenha: acoes.trocarSenha),
            ],
          ),
        ),
      ),
    );
  }
}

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
            backgroundColor: EstilosApp.sucesso,
          ),
        );
    } catch (erro) {
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text("Não foi possível salvar os dados: $erro"),
            backgroundColor: EstilosApp.perigo,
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

    return SecaoPerfil(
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
                decoration: decoracaoCampoPerfil("Nome completo"),
                validator: (v) => (v ?? '').trim().length < 3
                    ? "Informe o seu nome completo"
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _telefone,
                enabled: !_salvando,
                keyboardType: TextInputType.phone,
                decoration: decoracaoCampoPerfil(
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
        informacaoPerfil("E-mail de acesso", p.email ?? '—'),
        informacaoPerfil("Matrícula", p.matricula.toString()),
        informacaoPerfil("Turmas", lista(p.turmas)),
        informacaoPerfil("Disciplinas", lista(p.disciplinas)),
        const SizedBox(height: 4),
        botaoSalvarPerfil(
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
