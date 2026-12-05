import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/atividade.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// QUEM FEZ A ATIVIDADE
// ============================================================================
// O professor marca quem entregou. Cada marcação é gravada na hora, em
// atividades/{id}/entregas/{aluno}, que só o professor da atividade e a gestão leem.

enum _Exibir { todos, fizeram, naoFizeram }

class _Linha {
  final String uid;
  final String nome;
  final EntregaAtividade? entrega;
  final bool foraDaTurma;

  const _Linha({
    required this.uid,
    required this.nome,
    this.entrega,
    this.foraDaTurma = false,
  });

  bool get fez => entrega != null;
}

/// Alunos ativos da turma mais quem entregou e já não está nela: a entrega de quem
/// saiu continua registrada e pode ser corrigida.
List<_Linha> _juntar(List<Aluno> alunos, List<EntregaAtividade> entregas) {
  final porAluno = {for (final e in entregas) e.alunoUid: e};
  final daTurma = {for (final a in alunos) a.id};
  return [
    for (final a in alunos)
      _Linha(uid: a.id!, nome: a.getNomeCompleto, entrega: porAluno[a.id]),
    for (final e in entregas)
      if (!daTurma.contains(e.alunoUid))
        _Linha(
          uid: e.alunoUid,
          nome: e.alunoNome,
          entrega: e,
          foraDaTurma: true,
        ),
  ]..sort((a, b) => semAcento(a.nome).compareTo(semAcento(b.nome)));
}

class TelaEntregasAtividade extends StatefulWidget {
  final AtividadePublicada atividade;
  final AcoesAtividades acoes;

  const TelaEntregasAtividade({
    super.key,
    required this.atividade,
    required this.acoes,
  });

  @override
  State<TelaEntregasAtividade> createState() => _TelaEntregasAtividadeState();
}

class _TelaEntregasAtividadeState extends State<TelaEntregasAtividade> {
  late Future<List<Aluno>> _alunos = _buscarAlunos();
  late Stream<List<EntregaAtividade>> _entregas = _observarEntregas();
  final Set<String> _salvando = {};
  _Exibir _exibir = _Exibir.todos;

  Future<List<Aluno>> _buscarAlunos() => widget.acoes.buscarAlunosAtivosDaTurma(
    widget.atividade.turma,
    disciplina: widget.atividade.disciplina,
  );

  Stream<List<EntregaAtividade>> _observarEntregas() =>
      widget.acoes.observarEntregas(widget.atividade.id);

  void _tentarDeNovo() {
    final alunos = _buscarAlunos();
    final entregas = _observarEntregas();
    setState(() {
      _alunos = alunos;
      _entregas = entregas;
    });
  }

  Future<void> _marcar(_Linha linha, bool entregue) async {
    setState(() => _salvando.add(linha.uid));
    try {
      await widget.acoes.marcarEntrega(
        widget.atividade.id,
        alunoUid: linha.uid,
        alunoNome: linha.nome,
        entregue: entregue,
      );
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_mensagemDeErro(erro)),
            backgroundColor: EstilosApp.perigo,
          ),
        );
      }
    }
    if (mounted) setState(() => _salvando.remove(linha.uid));
  }

  String _mensagemDeErro(Object erro) => '$erro'.contains('permission-denied')
      ? "Sem permissão para ver ou marcar as entregas. As regras do Firestore precisam estar publicadas."
      : "Não foi possível concluir: $erro";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EstilosApp.background,
      appBar: AppBar(title: const Text("Quem fez")),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: FutureBuilder<List<Aluno>>(
            future: _alunos,
            builder: (context, alunos) {
              return StreamBuilder<List<EntregaAtividade>>(
                stream: _entregas,
                builder: (context, entregas) {
                  final erro = alunos.error ?? entregas.error;
                  if (erro != null) return _erro(erro);
                  if (!alunos.hasData || !entregas.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: EstilosApp.primary,
                      ),
                    );
                  }
                  return _conteudo(_juntar(alunos.data!, entregas.data!));
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _erro(Object erro) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_mensagemDeErro(erro), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _tentarDeNovo,
              child: const Text("Tentar de novo"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(List<_Linha> linhas) {
    final atividade = widget.atividade;
    final fizeram = linhas.where((l) => l.fez).length;
    final naoFizeram = linhas.length - fizeram;
    final visiveis = switch (_exibir) {
      _Exibir.todos => linhas,
      _Exibir.fizeram => linhas.where((l) => l.fez).toList(),
      _Exibir.naoFizeram => linhas.where((l) => !l.fez).toList(),
    };

    Widget opcao(_Exibir valor, String rotulo) => ChoiceChip(
      label: Text(rotulo),
      selected: _exibir == valor,
      onSelected: (_) => setState(() => _exibir = valor),
    );

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: visiveis.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  atividade.titulo,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: EstilosApp.textDark,
                  ),
                ),
                Text(
                  "${atividade.turma} · ${atividade.disciplina}",
                  style: const TextStyle(color: EstilosApp.textDark),
                ),
                Text(
                  "Período: ${atividade.periodo}",
                  style: const TextStyle(
                    fontSize: 12,
                    color: EstilosApp.textoSecundario,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "$fizeram de ${linhas.length} fizeram",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: linhas.isEmpty ? 0 : fizeram / linhas.length,
                  color: EstilosApp.sucesso,
                  backgroundColor: EstilosApp.border,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    opcao(_Exibir.todos, "Todos (${linhas.length})"),
                    opcao(_Exibir.fizeram, "Fizeram ($fizeram)"),
                    opcao(_Exibir.naoFizeram, "Não fizeram ($naoFizeram)"),
                  ],
                ),
              ],
            ),
          );
        }
        if (i == visiveis.length + 1) {
          if (visiveis.isNotEmpty) return const SizedBox(height: 16);
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                linhas.isEmpty
                    ? "Nenhum aluno ativo nesta turma."
                    : "Nenhum aluno nesta lista.",
                style: const TextStyle(color: EstilosApp.textoSecundario),
              ),
            ),
          );
        }
        return _linha(visiveis[i - 1]);
      },
    );
  }

  Widget _linha(_Linha linha) {
    final entrega = linha.entrega;
    final detalhes = [
      if (entrega == null)
        "Ainda não fez"
      else if (entrega.entregueEm == null)
        "Fez a atividade"
      else
        "Fez em ${formatarData(entrega.entregueEm)}",
      if (linha.foraDaTurma) "não está mais na turma",
    ].join(" · ");
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: EstilosApp.border),
      ),
      child: CheckboxListTile(
        value: linha.fez,
        title: Text(linha.nome),
        subtitle: Text(detalhes),
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: _salvando.contains(linha.uid)
            ? null
            : (marcado) => _marcar(linha, marcado ?? false),
      ),
    );
  }
}
