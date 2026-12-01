import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/professor/chamada.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart'
    show Presenca;
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// FREQUÊNCIA → AULAS REGISTRADAS
// ============================================================================
// Todas as aulas com chamada da turma e disciplina escolhidas: dia a dia (quem
// veio, quem faltou) e por aluno (frequência somada nesta disciplina).

enum _Modo { porAula, porAluno }

class HistoricoFrequencia extends StatefulWidget {
  final FonteHistoricoChamadas fonte;
  final String turma;
  final String disciplina;

  /// Abre a chamada daquele dia na aba "Registrar chamada", para corrigir.
  final ValueChanged<DateTime> aoCorrigir;

  const HistoricoFrequencia({
    super.key,
    required this.fonte,
    required this.turma,
    required this.disciplina,
    required this.aoCorrigir,
  });

  @override
  State<HistoricoFrequencia> createState() => _HistoricoFrequenciaState();
}

class _Dados {
  final List<ChamadaRegistrada> chamadas;
  final Map<String, String> nomes;

  const _Dados(this.chamadas, this.nomes);

  String nome(String id) => nomes[id] ?? 'Aluno não encontrado';
}

String _plural(int n, String singular, String plural) =>
    '$n ${n == 1 ? singular : plural}';

class _HistoricoFrequenciaState extends State<HistoricoFrequencia> {
  // ..ignore(): o erro aparece na tela (FutureBuilder) e não vira "erro não
  // tratado" quando chega antes de a tela começar a escutar
  late Future<_Dados> _dados = _carregar()..ignore();
  _Modo _modo = _Modo.porAula;

  Future<_Dados> _carregar() async {
    final chamadas = await widget.fonte.listarChamadas(
      turma: widget.turma,
      disciplina: widget.disciplina,
    );
    final ids = {for (final c in chamadas) ...c.presencas.keys};
    final nomes = ids.isEmpty
        ? <String, String>{}
        : await widget.fonte.nomesDosAlunos(ids, turma: widget.turma);
    return _Dados(chamadas, nomes);
  }

  void _recarregar() {
    final futuro = _carregar()..ignore();
    setState(() {
      _dados = futuro;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: FutureBuilder<_Dados>(
        future: _dados,
        builder: (context, estado) {
          if (estado.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (estado.hasError) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    "Não foi possível carregar as aulas: ${estado.error}",
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _recarregar,
                    child: const Text("Tentar de novo"),
                  ),
                ],
              ),
            );
          }
          final dados = estado.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cabecalho(dados),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              if (dados.chamadas.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    "Nenhuma aula registrada para ${widget.turma} em "
                    "${widget.disciplina}. As chamadas salvas aparecem aqui.",
                  ),
                )
              else if (_modo == _Modo.porAula)
                for (final chamada in dados.chamadas)
                  _AulaRegistrada(
                    chamada: chamada,
                    dados: dados,
                    aoCorrigir: () => widget.aoCorrigir(chamada.data),
                  )
              else
                _TabelaPorAluno(dados: dados),
            ],
          );
        },
      ),
    );
  }

  Widget _cabecalho(_Dados dados) {
    final registros = dados.chamadas.fold<int>(0, (s, c) => s + c.alunos);
    final presencas = dados.chamadas.fold<int>(0, (s, c) => s + c.presentes);
    final media = registros == 0 ? null : 100 * presencas / registros;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _plural(
                  dados.chamadas.length,
                  "aula registrada",
                  "aulas registradas",
                ),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (media != null)
                Text(
                  "Frequência média da turma nesta disciplina: "
                  "${formatarPercentual(media)}",
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
            ],
          ),
          // Wrap: no celular o botão de atualizar desce para a linha de baixo
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<_Modo>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _Modo.porAula,
                    icon: Icon(Icons.event_note_outlined),
                    label: Text("Por aula"),
                  ),
                  ButtonSegment(
                    value: _Modo.porAluno,
                    icon: Icon(Icons.people_outline),
                    label: Text("Por aluno"),
                  ),
                ],
                selected: {_modo},
                onSelectionChanged: (s) => setState(() => _modo = s.first),
              ),
              IconButton(
                tooltip: "Atualizar",
                onPressed: _recarregar,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Uma aula: resumo e, aberta, a situação de cada aluno
// ---------------------------------------------------------------------------
class _AulaRegistrada extends StatelessWidget {
  final ChamadaRegistrada chamada;
  final _Dados dados;
  final VoidCallback aoCorrigir;

  const _AulaRegistrada({
    required this.chamada,
    required this.dados,
    required this.aoCorrigir,
  });

  @override
  Widget build(BuildContext context) {
    final alunos = chamada.presencas.entries.toList()
      ..sort((a, b) => dados.nome(a.key).compareTo(dados.nome(b.key)));
    final resumo = [
      _plural(chamada.presentes, "presente", "presentes"),
      _plural(chamada.faltas, "falta", "faltas"),
      if (chamada.justificadas > 0)
        _plural(chamada.justificadas, "justificada", "justificadas"),
    ].join(' · ');
    return Column(
      children: [
        ExpansionTile(
          leading: const Icon(Icons.event_available, color: EstilosApp.primary),
          title: Text(
            formatarDataComDia(chamada.data),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(resumo),
          childrenPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          children: [
            for (final entrada in alunos)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(dados.nome(entrada.key))),
                    _EtiquetaPresenca(entrada.value),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: aoCorrigir,
                icon: const Icon(Icons.edit_calendar_outlined),
                label: const Text("Corrigir esta chamada"),
              ),
            ),
          ],
        ),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
      ],
    );
  }
}

class _EtiquetaPresenca extends StatelessWidget {
  final Presenca presenca;

  const _EtiquetaPresenca(this.presenca);

  @override
  Widget build(BuildContext context) {
    final (texto, cor) = switch (presenca) {
      Presenca.presente => ("Presente", EstilosApp.primaryGreen),
      Presenca.falta => ("Falta", EstilosApp.primaryRed),
      Presenca.justificada => ("Justificada", EstilosApp.primaryYellow),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cor.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cor),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Por aluno: frequência somada nesta turma e disciplina
// ---------------------------------------------------------------------------
class _TabelaPorAluno extends StatelessWidget {
  final _Dados dados;

  const _TabelaPorAluno({required this.dados});

  @override
  Widget build(BuildContext context) {
    final linhas = frequenciaPorAluno(dados.chamadas)
      ..sort((a, b) => dados.nome(a.alunoId).compareTo(dados.nome(b.alunoId)));
    // Ocupa a largura do cartão; em tela estreita, rola na horizontal
    return LayoutBuilder(
      builder: (context, limites) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: limites.maxWidth),
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
            columns: const [
              DataColumn(label: Text("Aluno")),
              DataColumn(label: Text("Aulas"), numeric: true),
              DataColumn(label: Text("Presenças"), numeric: true),
              DataColumn(label: Text("Faltas"), numeric: true),
              DataColumn(label: Text("Justificadas"), numeric: true),
              DataColumn(label: Text("Frequência"), numeric: true),
            ],
            rows: [
              for (final linha in linhas)
                DataRow(
                  cells: [
                    DataCell(Text(dados.nome(linha.alunoId))),
                    DataCell(Text('${linha.aulas}')),
                    DataCell(Text('${linha.presencas}')),
                    DataCell(Text('${linha.faltas}')),
                    DataCell(Text('${linha.justificadas}')),
                    DataCell(
                      Text(
                        formatarPercentual(linha.percentual),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: (linha.percentual ?? 100) < frequenciaMinima
                              ? EstilosApp.primaryRed
                              : EstilosApp.primaryGreen,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
