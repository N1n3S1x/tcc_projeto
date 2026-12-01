import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/api/api_ia.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/Model/professor/professor.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/historico_frequencia_view.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// TELA 4: FREQUÊNCIA (chamada por aula — alimenta o cálculo de risco)
// ============================================================================
// Duas abas com a mesma turma e disciplina: "Registrar chamada" (a aula de um
// dia) e "Aulas registradas" (todos os dias já lançados, por aula e por aluno).
class FrequenciaView extends StatefulWidget {
  final Professor professor;

  const FrequenciaView({super.key, required this.professor});

  @override
  State<FrequenciaView> createState() => _FrequenciaViewState();
}

class _FrequenciaViewState extends State<FrequenciaView>
    with SingleTickerProviderStateMixin {
  final ProfessorService _professorService = ProfessorService();

  String? _turma;
  String? _disciplina;
  DateTime _data = DateTime.now();

  bool _carregando = false;
  bool _salvando = false;
  bool _chamadaJaRegistrada = false;
  List<Aluno> _alunos = [];
  final Map<String, Presenca> _presencas = {};

  late final TabController _abas = TabController(length: 2, vsync: this)
    ..addListener(() => setState(() {}));
  int _versaoHistorico = 0; // muda a cada chamada salva: o histórico recarrega

  @override
  void dispose() {
    _abas.dispose();
    super.dispose();
  }

  /// "Corrigir esta chamada", no histórico: abre aquele dia para editar.
  void _corrigir(DateTime dia) {
    setState(() => _data = dia);
    _abas.animateTo(0);
    _carregar();
  }

  bool _valido(String? valor) => valor != null && !valor.startsWith('Nenhuma');

  @override
  void initState() {
    super.initState();
    _turma = widget.professor.turmas.firstWhere(_valido, orElse: () => '');
    _disciplina = widget.professor.disciplinas.firstWhere(
      _valido,
      orElse: () => '',
    );
    _carregar();
  }

  Future<void> _carregar() async {
    if (!_valido(_turma) || !_valido(_disciplina) || _turma!.isEmpty) return;
    setState(() => _carregando = true);
    final alunos = await _professorService.buscarAlunosAtivosDaTurma(
      _turma!,
      disciplina: _disciplina,
    );
    final anteriores = await _professorService.buscarChamada(
      turma: _turma!,
      disciplina: _disciplina!,
      data: _data,
    );
    if (!mounted) return;
    setState(() {
      _alunos = alunos;
      _presencas
        ..clear()
        ..addAll({
          for (final a in alunos) a.id!: anteriores[a.id] ?? Presenca.presente,
        });
      _chamadaJaRegistrada = anteriores.isNotEmpty;
      _carregando = false;
    });
  }

  Future<void> _escolherData() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime.now(),
      helpText: 'DATA DA AULA',
    );
    if (escolhida != null) {
      setState(() => _data = escolhida);
      _carregar();
    }
  }

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    final mensageiro = ScaffoldMessenger.of(context);
    final salvo = await _professorService.registrarChamada(
      turma: _turma!,
      disciplina: _disciplina!,
      data: _data,
      presencas: Map.of(_presencas),
      professorUid: FirebaseAuth.instance.currentUser!.uid,
    );

    String mensagem = 'Erro ao salvar a chamada. Tente novamente.';
    if (salvo) {
      // A frequência mudou: pede à API de IA o recálculo do risco desses alunos
      final resumo = await ApiIA.recalcularRiscos(
        alunoIds: _presencas.keys.toList(),
      );
      mensagem = resumo == null
          ? 'Chamada salva. O risco será recalculado quando a API de IA responder (${ApiIA.ultimoErro}).'
          : 'Chamada salva e risco recalculado para ${resumo['processados']} aluno(s).';
    }
    if (!mounted) return;
    setState(() => _salvando = false);
    mensageiro.showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: salvo ? Colors.green : Colors.red,
      ),
    );
    if (salvo) {
      _versaoHistorico++;
      _carregar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final turmas = widget.professor.turmas.where(_valido).toList();
    final disciplinas = widget.professor.disciplinas.where(_valido).toList();
    final dataTexto =
        '${_data.day.toString().padLeft(2, '0')}/${_data.month.toString().padLeft(2, '0')}/${_data.year}';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Frequência",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: EstilosApp.textDark,
            ),
          ),
          const Text(
            "Registre a chamada de cada aula e consulte as aulas já registradas. A frequência alimenta o cálculo de risco de evasão.",
            style: TextStyle(color: Colors.black87),
          ),
          const SizedBox(height: 24),

          if (turmas.isEmpty || disciplinas.isEmpty)
            const Text("Nenhuma turma ou disciplina vinculada ao seu perfil.")
          else ...[
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: EstilosApp.border),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  _filtro("Turma", turmas, _turma, (v) {
                    _turma = v;
                    _carregar();
                  }),
                  _filtro("Disciplina", disciplinas, _disciplina, (v) {
                    _disciplina = v;
                    _carregar();
                  }),
                  if (_abas.index == 0)
                    OutlinedButton.icon(
                      onPressed: _escolherData,
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text("Aula de $dataTexto"),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 18,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TabBar(
              controller: _abas,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: const [
                Tab(
                  icon: Icon(Icons.how_to_reg_outlined),
                  text: "Registrar chamada",
                ),
                Tab(icon: Icon(Icons.history), text: "Aulas registradas"),
              ],
            ),
            const SizedBox(height: 16),
            if (_abas.index == 1)
              HistoricoFrequencia(
                key: ValueKey('$_turma|$_disciplina|$_versaoHistorico'),
                fonte: _professorService,
                turma: _turma!,
                disciplina: _disciplina!,
                aoCorrigir: _corrigir,
              )
            else
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _chamadaJaRegistrada
                                  ? "Chamada já registrada — você pode corrigir"
                                  : "Nova chamada",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _alunos.isEmpty
                                ? null
                                : () => setState(() {
                                    for (final id in _presencas.keys) {
                                      _presencas[id] = Presenca.presente;
                                    }
                                  }),
                            icon: const Icon(Icons.done_all),
                            label: const Text("Todos presentes"),
                          ),
                        ],
                      ),
                    ),
                    if (_carregando)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_alunos.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text("Nenhum aluno ativo nesta turma."),
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            const Color(0xFFF8FAFC),
                          ),
                          columns: const [
                            DataColumn(label: Text("Matrícula")),
                            DataColumn(label: Text("Aluno")),
                            DataColumn(label: Text("Frequência atual")),
                            DataColumn(label: Text("Nesta aula")),
                          ],
                          rows: _alunos.map((aluno) {
                            return DataRow(
                              cells: [
                                DataCell(Text(aluno.getMatricula.toString())),
                                DataCell(Text(aluno.getNomeCompleto)),
                                DataCell(
                                  Text(
                                    "${formatarPercentual(aluno.getFrequencia)}"
                                    " (${aluno.aulasRegistradas} aulas)",
                                  ),
                                ),
                                DataCell(
                                  SegmentedButton<Presenca>(
                                    showSelectedIcon: false,
                                    segments: const [
                                      ButtonSegment(
                                        value: Presenca.presente,
                                        label: Text("Presente"),
                                      ),
                                      ButtonSegment(
                                        value: Presenca.falta,
                                        label: Text("Falta"),
                                      ),
                                      ButtonSegment(
                                        value: Presenca.justificada,
                                        label: Text("Justificada"),
                                      ),
                                    ],
                                    selected: {_presencas[aluno.id]!},
                                    onSelectionChanged: (s) => setState(
                                      () => _presencas[aluno.id!] = s.first,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: ElevatedButton.icon(
                        onPressed: (_salvando || _carregando || _alunos.isEmpty)
                            ? null
                            : _salvar,
                        icon: _salvando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.save_outlined,
                                color: Colors.white,
                              ),
                        label: Text(
                          _salvando ? "Salvando..." : "Salvar chamada",
                          style: const TextStyle(color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5546FF),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _filtro(
    String rotulo,
    List<String> itens,
    String? valor,
    ValueChanged<String?> aoMudar,
  ) {
    return SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: const TextStyle(fontSize: 14, color: EstilosApp.textDark),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: itens.contains(valor) ? valor : itens.first,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            items: itens
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: aoMudar,
          ),
        ],
      ),
    );
  }
}
