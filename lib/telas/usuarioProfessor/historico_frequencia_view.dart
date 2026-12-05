import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/professor/chamada.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart'
    show Presenca;
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/widgets/tabela.dart';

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
    return CartaoDaTabela(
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
              const Divider(height: 1, color: EstilosApp.border),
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
                  color: EstilosApp.tituloCartao,
                ),
              ),
              if (media != null)
                Text(
                  "Frequência média da turma nesta disciplina: "
                  "${formatarPercentual(media)}",
                  style: const TextStyle(
                    fontSize: 13,
                    color: EstilosApp.textoSecundario,
                  ),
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
        const Divider(height: 1, color: EstilosApp.border),
      ],
    );
  }
}

class _EtiquetaPresenca extends StatelessWidget {
  final Presenca presenca;

  const _EtiquetaPresenca(this.presenca);

  @override
  Widget build(BuildContext context) => switch (presenca) {
    Presenca.presente => const EtiquetaStatus.sucesso("Presente"),
    Presenca.falta => const EtiquetaStatus.perigo("Falta"),
    Presenca.justificada => const EtiquetaStatus.aviso("Justificada"),
  };
}

// ---------------------------------------------------------------------------
// Por aluno: frequência somada nesta turma e disciplina
// ---------------------------------------------------------------------------
class _TabelaPorAluno extends StatefulWidget {
  final _Dados dados;

  const _TabelaPorAluno({required this.dados});

  @override
  State<_TabelaPorAluno> createState() => _TabelaPorAlunoState();
}

class _TabelaPorAlunoState extends State<_TabelaPorAluno> {
  // Começa pelo nome; clicar num título ordena por aquela coluna
  OrdemTabela _ordem = const OrdemTabela(0);

  static const _colunas = [
    ColunaTabela("Aluno", flex: 3, ordenavel: true),
    ColunaTabela("Aulas", largura: 104, numerica: true, ordenavel: true),
    ColunaTabela("Presenças", largura: 140, numerica: true, ordenavel: true),
    ColunaTabela("Faltas", largura: 104, numerica: true, ordenavel: true),
    ColunaTabela("Justificadas", largura: 160, numerica: true, ordenavel: true),
    ColunaTabela("Frequência", largura: 190, ordenavel: true),
  ];

  List<FrequenciaNaDisciplina> _linhas() {
    final dados = widget.dados;
    Comparable chave(FrequenciaNaDisciplina l) => switch (_ordem.coluna) {
      1 => l.aulas,
      2 => l.presencas,
      3 => l.faltas,
      4 => l.justificadas,
      5 => l.percentual ?? -1,
      _ => dados.nome(l.alunoId).toLowerCase(),
    };
    final linhas = frequenciaPorAluno(dados.chamadas)
      ..sort((a, b) {
        final c = chave(a).compareTo(chave(b));
        // Empate: pelo nome, para a ordem não "pular"
        final desempate = c != 0
            ? c
            : dados.nome(a.alunoId).compareTo(dados.nome(b.alunoId));
        return _ordem.crescente ? desempate : -desempate;
      });
    return linhas;
  }

  @override
  Widget build(BuildContext context) {
    final dados = widget.dados;
    final linhas = _linhas();
    return LayoutBuilder(
      builder: (context, limites) {
        // Celular: um aluno por linha, com a frequência em destaque
        if (limites.maxWidth < 600) {
          return Column(
            children: [
              for (final (i, linha) in linhas.indexed) ...[
                if (i > 0) const Divider(height: 1, color: EstilosApp.border),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CelulaPessoa(
                        nome: dados.nome(linha.alunoId),
                        detalhe: [
                          _plural(linha.aulas, "aula", "aulas"),
                          _plural(linha.presencas, "presença", "presenças"),
                          _plural(linha.faltas, "falta", "faltas"),
                          if (linha.justificadas > 0)
                            _plural(
                              linha.justificadas,
                              "justificada",
                              "justificadas",
                            ),
                        ].join(' · '),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const RotuloPequeno('Frequência'),
                          const SizedBox(width: 8),
                          Flexible(child: BarraFrequencia(linha.percentual)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        }
        return TabelaDoSistema(
          moldura: false,
          larguraMinima: 900,
          colunas: _colunas,
          ordem: _ordem,
          aoOrdenar: (coluna) =>
              setState(() => _ordem = _ordem.alternar(coluna)),
          linhas: [
            for (final linha in linhas)
              LinhaDaTabela([
                CelulaPessoa(nome: dados.nome(linha.alunoId)),
                Text('${linha.aulas}', style: estiloNumero),
                Text('${linha.presencas}', style: estiloNumero),
                Text('${linha.faltas}', style: estiloNumero),
                Text('${linha.justificadas}', style: estiloNumero),
                BarraFrequencia(linha.percentual),
              ]),
          ],
        );
      },
    );
  }
}
