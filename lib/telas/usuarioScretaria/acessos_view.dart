import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/escola.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// CONTAS DE ACESSO (secretaria)
// ============================================================================
// A conta é criada pela API (só o Admin SDK cria conta sem encerrar a sessão de
// quem está logado). Nenhuma senha passa pelo app: a pessoa define a dela com o
// link que a secretaria entrega.

bool emailValido(String texto) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(texto.trim());

class AcessoGerado {
  final String uid;
  final String email;
  final String link;

  const AcessoGerado({
    required this.uid,
    required this.email,
    required this.link,
  });

  static AcessoGerado? daResposta(Map<String, dynamic>? dados) => dados == null
      ? null
      : AcessoGerado(
          uid: '${dados['uid']}',
          email: '${dados['email']}',
          link: '${dados['link']}',
        );
}

abstract class ServicoContas {
  String? get ultimoErro;

  Future<AcessoGerado?> criarAcessoAluno(String alunoId, String email);

  Future<AcessoGerado?> criarProfessor({
    required String nome,
    required String email,
    required String telefone,
    required List<String> turmas,
    required List<String> disciplinas,
  });

  Future<AcessoGerado?> novoLink(String uid);
}

class ContasViaApi implements ServicoContas {
  const ContasViaApi();

  @override
  String? get ultimoErro => ApiIA.ultimoErro;

  @override
  Future<AcessoGerado?> criarAcessoAluno(String alunoId, String email) async =>
      AcessoGerado.daResposta(await ApiIA.criarAcessoAluno(alunoId, email));

  @override
  Future<AcessoGerado?> criarProfessor({
    required String nome,
    required String email,
    required String telefone,
    required List<String> turmas,
    required List<String> disciplinas,
  }) async => AcessoGerado.daResposta(
    await ApiIA.criarContaProfessor(
      nome: nome,
      email: email,
      telefone: telefone,
      turmas: turmas,
      disciplinas: disciplinas,
    ),
  );

  @override
  Future<AcessoGerado?> novoLink(String uid) async =>
      AcessoGerado.daResposta(await ApiIA.novoLinkDeSenha(uid));
}

// ---------------------------------------------------------------------------
// Peças comuns
// ---------------------------------------------------------------------------
Future<void> _mostrarLink(
  BuildContext context,
  String nome,
  AcessoGerado acesso,
) {
  return showDialog<void>(
    context: context,
    builder: (contexto) => AlertDialog(
      title: const Text("Link de acesso"),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Entregue este link para $nome (${acesso.email}). É por ele que a pessoa "
              "define a própria senha e passa a entrar com esse e-mail.",
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                border: Border.all(color: EstilosApp.border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                acesso.link,
                maxLines: 4,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Quem tiver o link consegue definir a senha, então envie só para a pessoa. "
              "O link vale por tempo limitado: se expirar, gere outro aqui.",
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy, size: 18),
          label: const Text("Copiar link"),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: acesso.link));
            if (contexto.mounted) Navigator.pop(contexto);
          },
        ),
        TextButton(
          onPressed: () => Navigator.pop(contexto),
          child: const Text("Fechar"),
        ),
      ],
    ),
  );
}

void _avisarErro(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(mensagem), backgroundColor: Colors.redAccent),
  );
}

class _Titulo extends StatelessWidget {
  final String titulo;
  final String subtitulo;

  const _Titulo({required this.titulo, required this.subtitulo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: EstilosApp.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitulo, style: const TextStyle(color: EstilosApp.textDark)),
      ],
    );
  }
}

class _CartaoLinha extends StatelessWidget {
  final List<Widget> dados;
  final List<Widget> acoes;

  const _CartaoLinha({required this.dados, required this.acoes});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EstilosApp.border),
      ),
      // Wrap: no celular as ações descem para a linha de baixo
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: dados,
          ),
          Wrap(spacing: 8, runSpacing: 8, children: acoes),
        ],
      ),
    );
  }
}

const _estiloNome = TextStyle(
  fontWeight: FontWeight.w600,
  color: EstilosApp.textDark,
);
const _estiloInfo = TextStyle(fontSize: 12, color: Colors.black54);

// ---------------------------------------------------------------------------
// Acesso dos alunos
// ---------------------------------------------------------------------------
class AcessoAlunosView extends StatefulWidget {
  final FonteAlunos fonte;
  final ServicoContas contas;

  const AcessoAlunosView({
    super.key,
    required this.fonte,
    this.contas = const ContasViaApi(),
  });

  @override
  State<AcessoAlunosView> createState() => _AcessoAlunosViewState();
}

class _AcessoAlunosViewState extends State<AcessoAlunosView> {
  final List<Aluno> _alunos = [];
  final TextEditingController _campoBusca = TextEditingController();
  Timer? _atrasoBusca;
  Object? _cursor;
  bool _temMais = false;
  bool _carregando = true;
  Object? _erro;
  String?
  _ocupado; // aluno com pedido em andamento (a API pode estar acordando)
  int _geracao = 0;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  @override
  void dispose() {
    _atrasoBusca?.cancel();
    _campoBusca.dispose();
    super.dispose();
  }

  Future<void> _buscar({bool mais = false}) async {
    final geracao = mais ? _geracao : ++_geracao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final pagina = await widget.fonte.buscarPagina(
        FiltroAlunos(busca: _campoBusca.text, ordemAlfabetica: true),
        depoisDe: mais ? _cursor : null,
      );
      if (!mounted || geracao != _geracao) return;
      setState(() {
        if (!mais) _alunos.clear();
        _alunos.addAll(pagina.alunos);
        _cursor = pagina.cursor;
        _temMais = pagina.temMais;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _erro = e;
        _carregando = false;
      });
    }
  }

  void _aoDigitar(String _) {
    _atrasoBusca?.cancel();
    _atrasoBusca = Timer(const Duration(milliseconds: 400), _buscar);
  }

  Future<void> _gerar(
    Aluno aluno,
    Future<AcessoGerado?> Function() pedido,
  ) async {
    setState(() => _ocupado = aluno.id);
    final acesso = await pedido();
    final novo = acesso == null
        ? null
        : await widget.fonte.buscarAluno(aluno.id!);
    if (!mounted) return;
    setState(() {
      _ocupado = null;
      final i = _alunos.indexWhere((a) => a.id == aluno.id);
      if (novo != null && i >= 0) _alunos[i] = novo;
    });
    if (acesso == null) {
      _avisarErro(
        context,
        widget.contas.ultimoErro ?? "Não foi possível gerar o acesso.",
      );
      return;
    }
    await _mostrarLink(context, aluno.getNomeCompleto, acesso);
  }

  Future<void> _criarAcesso(Aluno aluno) async {
    DadosPrivados? privados;
    try {
      privados = await widget.fonte.buscarDadosPrivados(aluno.id!);
    } catch (_) {
      // Só serviria para sugerir o e-mail: segue com o campo vazio
    }
    if (!mounted) return;
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoEmail(aluno: aluno, inicial: privados?.email),
    );
    if (email == null) return;
    await _gerar(aluno, () => widget.contas.criarAcessoAluno(aluno.id!, email));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        final margem = restricoes.maxWidth < 600 ? 16.0 : 32.0;
        return ListView.builder(
          padding: EdgeInsets.all(margem),
          itemCount: _alunos.length + 2,
          itemBuilder: (context, i) {
            if (i == 0) return _topo();
            if (i == _alunos.length + 1) return _rodape();
            return _linha(_alunos[i - 1]);
          },
        );
      },
    );
  }

  Widget _topo() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Titulo(
            titulo: "Acesso dos Alunos",
            subtitulo:
                "Dê acesso ao boletim para os alunos matriculados. Só aparecem alunos ativos.",
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _campoBusca,
            onChanged: _aoDigitar,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: "Buscar por nome ou matrícula",
              border: OutlineInputBorder(),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _linha(Aluno aluno) {
    final ocupado = _ocupado != null;
    return _CartaoLinha(
      dados: [
        Text(aluno.getNomeCompleto, style: _estiloNome),
        Text(
          "Matrícula ${aluno.getMatricula} · ${aluno.turma}",
          style: _estiloInfo,
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              aluno.temAcesso ? Icons.check_circle_outline : Icons.block,
              size: 14,
              color: aluno.temAcesso ? Colors.green : Colors.grey,
            ),
            const SizedBox(width: 4),
            Text(
              aluno.temAcesso ? "Com acesso" : "Sem acesso",
              style: _estiloInfo,
            ),
          ],
        ),
      ],
      acoes: [
        if (_ocupado == aluno.id)
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (aluno.temAcesso)
          OutlinedButton.icon(
            onPressed: ocupado
                ? null
                : () => _gerar(aluno, () => widget.contas.novoLink(aluno.id!)),
            icon: const Icon(Icons.link, size: 18),
            label: const Text("Novo link"),
          )
        else
          ElevatedButton.icon(
            onPressed: ocupado ? null : () => _criarAcesso(aluno),
            icon: const Icon(Icons.vpn_key_outlined, size: 18),
            label: const Text("Criar acesso"),
          ),
      ],
    );
  }

  Widget _rodape() {
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: CircularProgressIndicator(color: EstilosApp.primary),
        ),
      );
    }
    if (_erro != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              "$_erro".contains('failed-precondition')
                  ? "O banco ainda está criando o índice desta consulta. Tente de novo em alguns minutos."
                  : "Não foi possível carregar os alunos: $_erro",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _buscar,
              child: const Text("Tentar de novo"),
            ),
          ],
        ),
      );
    }
    if (_alunos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            "Nenhum aluno encontrado.",
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }
    if (!_temMais) return const SizedBox(height: 16);
    return Center(
      child: TextButton.icon(
        onPressed: () => _buscar(mais: true),
        icon: const Icon(Icons.expand_more),
        label: const Text("Carregar mais alunos"),
      ),
    );
  }
}

class _DialogoEmail extends StatefulWidget {
  final Aluno aluno;
  final String? inicial;

  const _DialogoEmail({required this.aluno, this.inicial});

  @override
  State<_DialogoEmail> createState() => _DialogoEmailState();
}

class _DialogoEmailState extends State<_DialogoEmail> {
  final _formulario = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("Acesso de ${widget.aluno.getNomeCompleto}"),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formulario,
          child: TextFormField(
            controller: _email,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: "E-mail do aluno ou do responsável",
              helperText: "Será o login do aluno no app.",
            ),
            validator: (v) =>
                emailValido(v ?? '') ? null : "Informe um e-mail válido",
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formulario.currentState!.validate()) return;
            Navigator.pop(context, _email.text.trim());
          },
          child: const Text("Criar acesso"),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Professores: conta, turmas e disciplinas
// ---------------------------------------------------------------------------
class ProfessoresView extends StatefulWidget {
  final FonteProfessores fonte;
  final ServicoContas contas;

  const ProfessoresView({
    super.key,
    required this.fonte,
    this.contas = const ContasViaApi(),
  });

  @override
  State<ProfessoresView> createState() => _ProfessoresViewState();
}

class _ProfessoresViewState extends State<ProfessoresView> {
  List<Professor> _professores = [];
  bool _carregando = true;
  bool _ocupado = false;
  Object? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final lista = await widget.fonte.listarProfessores();
      if (!mounted) return;
      setState(() {
        _professores = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e;
        _carregando = false;
      });
    }
  }

  Future<void> _novoProfessor() async {
    final dados = await showDialog<_DadosProfessor>(
      context: context,
      builder: (_) => const _DialogoProfessor(),
    );
    if (dados == null || !mounted) return;
    setState(() => _ocupado = true);
    final acesso = await widget.contas.criarProfessor(
      nome: dados.nome,
      email: dados.email,
      telefone: dados.telefone,
      turmas: dados.turmas,
      disciplinas: dados.disciplinas,
    );
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (acesso == null) {
      _avisarErro(
        context,
        widget.contas.ultimoErro ?? "Não foi possível criar a conta.",
      );
      return;
    }
    await _carregar();
    if (mounted) await _mostrarLink(context, dados.nome, acesso);
  }

  Future<void> _editar(Professor professor) async {
    final dados = await showDialog<_DadosProfessor>(
      context: context,
      builder: (_) => _DialogoProfessor(professor: professor),
    );
    if (dados == null || !mounted) return;
    try {
      await widget.fonte.atualizarProfessor(
        professor.id!,
        turmas: dados.turmas,
        disciplinas: dados.disciplinas,
      );
      await _carregar();
    } catch (e) {
      if (mounted) _avisarErro(context, "Não foi possível salvar: $e");
    }
  }

  Future<void> _novoLink(Professor professor) async {
    setState(() => _ocupado = true);
    final acesso = await widget.contas.novoLink(professor.id!);
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (acesso == null) {
      _avisarErro(
        context,
        widget.contas.ultimoErro ?? "Não foi possível gerar o link.",
      );
      return;
    }
    await _mostrarLink(context, professor.nome ?? "o professor", acesso);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        final margem = restricoes.maxWidth < 600 ? 16.0 : 32.0;
        return ListView(
          padding: EdgeInsets.all(margem),
          children: [
            const _Titulo(
              titulo: "Professores",
              subtitulo:
                  "Crie contas e defina as turmas e disciplinas de cada professor.",
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: _ocupado ? null : _novoProfessor,
                icon: const Icon(Icons.person_add_outlined),
                label: const Text("Novo professor"),
              ),
            ),
            if (_ocupado) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 16),
            if (_carregando)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(color: EstilosApp.primary),
                ),
              )
            else if (_erro != null)
              Column(
                children: [
                  Text("Não foi possível carregar os professores: $_erro"),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _carregar,
                    child: const Text("Tentar de novo"),
                  ),
                ],
              )
            else if (_professores.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    "Nenhum professor cadastrado.",
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              for (final professor in _professores) _linha(professor),
          ],
        );
      },
    );
  }

  Widget _linha(Professor professor) {
    String lista(List<String> itens) =>
        itens.isEmpty ? "nenhuma" : itens.join(", ");
    return _CartaoLinha(
      dados: [
        Text(professor.nome ?? "Sem nome", style: _estiloNome),
        Text(professor.email ?? "", style: _estiloInfo),
        const SizedBox(height: 4),
        Text("Turmas: ${lista(professor.turmas)}", style: _estiloInfo),
        Text(
          "Disciplinas: ${lista(professor.disciplinas)}",
          style: _estiloInfo,
        ),
      ],
      acoes: [
        OutlinedButton.icon(
          onPressed: _ocupado ? null : () => _editar(professor),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text("Editar"),
        ),
        OutlinedButton.icon(
          onPressed: _ocupado ? null : () => _novoLink(professor),
          icon: const Icon(Icons.link, size: 18),
          label: const Text("Novo link"),
        ),
      ],
    );
  }
}

class _DadosProfessor {
  final String nome;
  final String email;
  final String telefone;
  final List<String> turmas;
  final List<String> disciplinas;

  const _DadosProfessor({
    required this.nome,
    required this.email,
    required this.telefone,
    required this.turmas,
    required this.disciplinas,
  });
}

/// Sem [professor]: cria a conta. Com ele: edita só turmas e disciplinas.
class _DialogoProfessor extends StatefulWidget {
  final Professor? professor;

  const _DialogoProfessor({this.professor});

  @override
  State<_DialogoProfessor> createState() => _DialogoProfessorState();
}

class _DialogoProfessorState extends State<_DialogoProfessor> {
  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _telefone = TextEditingController();
  late final Set<String> _turmas = {...?widget.professor?.turmas};
  late final Set<String> _disciplinas = {...?widget.professor?.disciplinas};

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _telefone.dispose();
    super.dispose();
  }

  /// A opção cadastrada fora da lista da escola continua aparecendo marcada.
  Widget _opcoes(String titulo, List<String> escola, Set<String> marcadas) {
    final opcoes = {...escola, ...marcadas}.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: _estiloNome),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final opcao in opcoes)
              FilterChip(
                label: Text(opcao),
                selected: marcadas.contains(opcao),
                onSelected: (ligado) => setState(
                  () => ligado ? marcadas.add(opcao) : marcadas.remove(opcao),
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final professor = widget.professor;
    return AlertDialog(
      title: Text(
        professor == null ? "Novo professor" : "Editar ${professor.nome}",
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (professor == null) ...[
                  TextFormField(
                    controller: _nome,
                    decoration: const InputDecoration(labelText: "Nome"),
                    validator: (v) => (v ?? '').trim().length < 3
                        ? "Informe o nome do professor"
                        : null,
                  ),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: "E-mail",
                      helperText: "Será o login do professor no app.",
                    ),
                    validator: (v) => emailValido(v ?? '')
                        ? null
                        : "Informe um e-mail válido",
                  ),
                  TextFormField(
                    controller: _telefone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: "Telefone (opcional)",
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _opcoes("Turmas", turmasDaEscola, _turmas),
                const SizedBox(height: 16),
                _opcoes("Disciplinas", disciplinasDaEscola, _disciplinas),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formulario.currentState!.validate()) return;
            Navigator.pop(
              context,
              _DadosProfessor(
                nome: _nome.text.trim(),
                email: _email.text.trim(),
                telefone: _telefone.text.trim(),
                turmas: _turmas.toList(),
                disciplinas: _disciplinas.toList(),
              ),
            );
          },
          child: Text(professor == null ? "Criar conta" : "Salvar"),
        ),
      ],
    );
  }
}
