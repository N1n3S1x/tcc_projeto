import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/Model/aluno/aluno.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';
import 'package:sistema_tcc_final/telas/usuarioProfessor/acoes/professorServices.dart'
    show Presenca;
import 'package:sistema_tcc_final/widgets/tabela.dart';

// ============================================================================
// LISTAS DO PROFESSOR NO CELULAR (e o campo de nota usado também na tabela)
// ============================================================================
// As tabelas de "Lançar Notas" e da chamada têm colunas demais para a largura
// de um telefone. Abaixo de [larguraMinimaTabelaProfessor] elas viram estas
// listas, no mesmo estilo das tabelas (lib/widgets/tabela.dart).

const double larguraMinimaTabelaProfessor = 600;

/// Margem das telas do professor: menor no celular, para sobrar espaço.
double margemDaTela(BuildContext context) =>
    MediaQuery.sizeOf(context).width < larguraMinimaTabelaProfessor ? 16 : 32;

// ---------------------------------------------------------------------------
// Estado de cada nota enquanto o professor digita
// ---------------------------------------------------------------------------
enum EstadoNota {
  semNota('Sem nota'),
  salva('Salva'),
  alterada('Alterada, não salva'),
  invalida('Nota inválida: use de 0 a 10');

  const EstadoNota(this.rotulo);

  final String rotulo;

  Color get ponto => switch (this) {
    semNota => EstilosApp.textoDica,
    salva => EstilosApp.riscoBaixo,
    alterada => EstilosApp.aviso,
    invalida => EstilosApp.perigo,
  };

  Color get corTexto => switch (this) {
    semNota => EstilosApp.textoSecundario,
    salva => EstilosApp.sucesso,
    alterada => EstilosApp.avisoTexto,
    invalida => EstilosApp.perigoTexto,
  };

  /// Contorno do campo: âmbar se mudou, vermelho se não vale.
  Color get borda => switch (this) {
    alterada => EstilosApp.aviso,
    invalida => EstilosApp.perigo,
    _ => EstilosApp.bordaCampo,
  };
}

/// Campo vazio não apaga a nota salva (o "Salvar notas" ignora campo vazio).
EstadoNota estadoDaNota(String texto, double? notaSalva) {
  final temSalva = notaSalva != null && notaSalva > 0;
  final digitado = texto.trim();
  if (digitado.isEmpty) return temSalva ? EstadoNota.salva : EstadoNota.semNota;
  final nota = lerNota(digitado);
  if (nota == null) return EstadoNota.invalida;
  return temSalva && nota == notaSalva ? EstadoNota.salva : EstadoNota.alterada;
}

/// Nota já gravada no bimestre, como vem de `buscarAlunosComNotas`.
double? notaSalvaDoAluno(Map<String, dynamic> aluno, int bimestre) {
  final notas = aluno['notas'];
  if (notas is! List || bimestre >= notas.length) return null;
  final nota = notas[bimestre];
  return nota is num && nota > 0 ? nota.toDouble() : null;
}

class IndicadorEstadoNota extends StatelessWidget {
  final EstadoNota estado;

  /// Texto no lugar do rótulo quando a nota está salva ou vazia.
  final String? textoNeutro;

  const IndicadorEstadoNota(this.estado, {super.key, this.textoNeutro});

  @override
  Widget build(BuildContext context) {
    final neutro = estado == EstadoNota.salva || estado == EstadoNota.semNota;
    final texto = neutro && textoNeutro != null
        ? '$textoNeutro · ${estado.rotulo.toLowerCase()}'
        : estado.rotulo;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: estado.ponto,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 12,
              fontWeight: neutro ? FontWeight.w400 : FontWeight.w500,
              color: neutro ? EstilosApp.textoSecundario : estado.corTexto,
            ),
          ),
        ),
      ],
    );
  }
}

/// Campo da nota (0 a 10, aceita vírgula), com o contorno do estado.
class CampoNota extends StatelessWidget {
  final String alunoId;
  final String nomeAluno;
  final TextEditingController controlador;
  final double? notaSalva;
  final double largura;
  final double altura;

  const CampoNota({
    super.key,
    required this.alunoId,
    required this.nomeAluno,
    required this.controlador,
    this.notaSalva,
    this.largura = 88,
    this.altura = 40,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder contorno(Color cor, [double largura = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: cor, width: largura),
        );
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controlador,
      builder: (context, valor, _) {
        final estado = estadoDaNota(valor.text, notaSalva);
        return SizedBox(
          width: largura,
          height: altura,
          child: Semantics(
            label: 'Nota de $nomeAluno',
            child: TextField(
              key: ValueKey('nota-$alunoId'),
              controller: controlador,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              expands: true,
              maxLines: null,
              style: estiloNumero.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: EstilosApp.tituloCartao,
              ),
              decoration: InputDecoration(
                hintText: '—',
                hintStyle: const TextStyle(color: EstilosApp.textoDica),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                border: contorno(estado.borda),
                enabledBorder: contorno(estado.borda),
                focusedBorder: contorno(EstilosApp.primary, 2),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Lançar Notas no celular
// ---------------------------------------------------------------------------
/// Um aluno por linha: avatar, nome, estado da nota e o campo à direita.
class ListaNotasCelular extends StatelessWidget {
  /// Como `ProfessorService.buscarAlunosComNotas` devolve: uid, nome, matrícula.
  final List<Map<String, dynamic>> alunos;
  final Map<String, TextEditingController> controladores;

  /// Bimestre em edição (para saber a nota já salva de cada aluno).
  final int bimestre;

  const ListaNotasCelular({
    super.key,
    required this.alunos,
    required this.controladores,
    this.bimestre = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, aluno) in alunos.indexed) ...[
          if (i > 0) const Divider(height: 1, color: EstilosApp.border),
          _linha(aluno),
        ],
      ],
    );
  }

  Widget _linha(Map<String, dynamic> aluno) {
    final uid = '${aluno['uid']}';
    final nome = '${aluno['nome']}';
    final controlador = controladores[uid]!;
    final salva = notaSalvaDoAluno(aluno, bimestre);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          AvatarIniciais(nome),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: EstilosApp.tituloCartao,
                  ),
                ),
                const SizedBox(height: 3),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controlador,
                  builder: (context, valor, _) => IndicadorEstadoNota(
                    estadoDaNota(valor.text, salva),
                    textoNeutro: 'Matrícula ${aluno['matricula']}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          CampoNota(
            alunoId: uid,
            nomeAluno: nome,
            controlador: controlador,
            notaSalva: salva,
            largura: 76,
            altura: 48,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chamada no celular
// ---------------------------------------------------------------------------
/// O aluno e a frequência em cima, os três botões de presença na largura toda.
class ListaChamadaCelular extends StatelessWidget {
  final List<Aluno> alunos;
  final Map<String, Presenca> presencas;
  final void Function(String alunoId, Presenca presenca) aoMarcar;

  const ListaChamadaCelular({
    super.key,
    required this.alunos,
    required this.presencas,
    required this.aoMarcar,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, aluno) in alunos.indexed) ...[
          if (i > 0) const Divider(height: 1, color: EstilosApp.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CelulaPessoa(
                  nome: aluno.getNomeCompleto,
                  detalhe:
                      'Matrícula ${aluno.getMatricula} · '
                      '${aluno.aulasRegistradas} aulas',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const RotuloPequeno('Frequência'),
                    const SizedBox(width: 8),
                    Flexible(child: BarraFrequencia(aluno.getFrequencia)),
                  ],
                ),
                const SizedBox(height: 10),
                BotoesDePresenca(
                  key: ValueKey('presenca-${aluno.id}'),
                  presenca: presencas[aluno.id] ?? Presenca.presente,
                  aoMarcar: (p) => aoMarcar(aluno.id!, p),
                  larguraToda: true,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Presente · Falta · Justificada (o mesmo controle na tabela e no celular).
class BotoesDePresenca extends StatelessWidget {
  final Presenca presenca;
  final ValueChanged<Presenca> aoMarcar;
  final bool larguraToda;

  const BotoesDePresenca({
    super.key,
    required this.presenca,
    required this.aoMarcar,
    this.larguraToda = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget rotulo(String texto) =>
        FittedBox(fit: BoxFit.scaleDown, child: Text(texto, maxLines: 1));
    return SegmentedButton<Presenca>(
      // Celular: ocupa a largura toda, em três partes iguais
      expandedInsets: larguraToda ? EdgeInsets.zero : null,
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: Presenca.presente, label: rotulo("Presente")),
        ButtonSegment(value: Presenca.falta, label: rotulo("Falta")),
        ButtonSegment(
          value: Presenca.justificada,
          label: rotulo("Justificada"),
        ),
      ],
      selected: {presenca},
      onSelectionChanged: (s) => aoMarcar(s.first),
    );
  }
}
