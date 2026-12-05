// Regras de apresentação do risco de evasão compartilhadas pelas telas.
// O cálculo em si acontece na API de IA (pasta ia/), que grava o resultado no
// Firestore; o app só lê, exibe e pede recálculos.

import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

enum NivelRisco {
  alto('Alto', EstilosApp.riscoAlto, Icons.warning_amber_rounded),
  medio('Médio', EstilosApp.riscoMedio, Icons.error_outline),
  baixo('Baixo', EstilosApp.riscoBaixo, Icons.check_circle_outline),
  naoCalculado(
    'Não calculado',
    EstilosApp.riscoNaoCalculado,
    Icons.help_outline,
  );

  const NivelRisco(this.rotulo, this.cor, this.icone);

  final String rotulo;
  final Color cor;
  final IconData icone;

  /// Fundo e texto da etiqueta (contraste AA conferido em tema_projeto_test).
  Color get fundo => switch (this) {
    alto => EstilosApp.perigoFundo,
    medio => EstilosApp.avisoFundo,
    baixo => EstilosApp.sucessoFundo,
    naoCalculado => EstilosApp.background,
  };

  Color get corTexto => switch (this) {
    alto => EstilosApp.perigoTexto,
    medio => EstilosApp.avisoTexto,
    baixo => EstilosApp.sucesso,
    naoCalculado => EstilosApp.rotuloCampo,
  };

  /// Alto e Médio pedem acompanhamento da equipe pedagógica.
  bool get pedeAtencao => this == alto || this == medio;

  /// Converte o que estiver gravado, inclusive formatos antigos
  /// ('Baixo Risco', 'Alto', risco 0/1 sem classificação).
  static NivelRisco de(String? classificacao, {double? risco}) {
    final texto = (classificacao ?? '').toLowerCase();
    if (texto.contains('alto')) return alto;
    if (texto.contains('médio') || texto.contains('medio')) return medio;
    if (texto.contains('baixo')) return baixo;
    if (texto.isEmpty && risco != null) {
      if (risco >= 2 / 3) return alto;
      if (risco >= 1 / 3) return medio;
      return baixo;
    }
    return naoCalculado;
  }
}

/// Faixas de renda familiar usadas pelo modelo (mesmas da base de treino).
enum FaixaRenda {
  baixa('baixa', 'Até 2 salários mínimos'),
  media('media', 'De 2 a 5 salários mínimos'),
  alta('alta', 'Acima de 5 salários mínimos');

  const FaixaRenda(this.valor, this.descricao);

  final String valor;
  final String descricao;

  static FaixaRenda? de(String? valor) {
    for (final faixa in values) {
      if (faixa.valor == valor) return faixa;
    }
    return null;
  }
}

class StatusMatricula {
  static const ativo = 'Ativo';
  static const concluido = 'Concluído';
  static const transferido = 'Transferido';
  static const evadido = 'Evadido';
  static const todos = [ativo, concluido, transferido, evadido];

  /// Rótulo de treino da IA: só desfechos conhecidos. Transferência não é
  /// evasão e aluno ativo ainda não tem desfecho, então os dois ficam de fora.
  static int? rotuloParaIA(String status) => switch (status) {
    evadido => 1,
    concluido => 0,
    _ => null,
  };
}

const double mediaAprovacao = 7.0;
const double mediaRecuperacao = 5.0;
const int bimestresDoAno = 4;

/// Situação de uma disciplina no boletim. Bimestre sem nota não conta como zero:
/// enquanto faltar nota a disciplina está em curso, e aprovação, recuperação e
/// reprovação só valem com os quatro bimestres lançados.
enum SituacaoDisciplina {
  semNotas('Sem notas'),
  cursando('Cursando'),
  aprovado('Aprovado'),
  recuperacao('Recuperação'),
  reprovado('Reprovado');

  const SituacaoDisciplina(this.rotulo);

  final String rotulo;

  static SituacaoDisciplina de(List<double> notas) {
    final media = mediaDasNotasLancadas(notas);
    if (media == null) return semNotas;
    if (notas.where((n) => n > 0).length < bimestresDoAno) return cursando;
    if (media >= mediaAprovacao) return aprovado;
    if (media >= mediaRecuperacao) return recuperacao;
    return reprovado;
  }
}

/// Notas dos 4 bimestres como estão em `alunos/{id}/disciplinas/{disciplina}`.
/// O console do Firebase grava nota redonda como inteiro (8 em vez de 8.0), e
/// uma conversão direta para `double` falha no Windows e no Android. Valor que
/// não é número conta como bimestre sem nota (0,0).
List<double> notasDosBimestres(Object? valor) {
  final lista = valor is List ? valor : const [];
  return [
    for (var i = 0; i < bimestresDoAno; i++)
      i < lista.length && lista[i] is num ? (lista[i] as num).toDouble() : 0.0,
  ];
}

/// Média geral considerando só as notas lançadas (0,0 = bimestre ainda sem nota).
double? mediaDasNotasLancadas(Iterable<double> notas) {
  final lancadas = notas.where((n) => n > 0).toList();
  if (lancadas.isEmpty) return null;
  return lancadas.reduce((a, b) => a + b) / lancadas.length;
}

/// Nota digitada pelo professor (aceita vírgula). Null se não for um número
/// de 0 a 10: nota inválida nunca é gravada.
double? lerNota(String texto) {
  final nota = double.tryParse(texto.trim().replaceAll(',', '.'));
  if (nota == null || nota.isNaN || nota < 0 || nota > 10) return null;
  return nota;
}

/// Frequência (%) a partir dos contadores de chamada.
double? frequenciaPercentual(int aulas, int faltas) {
  if (aulas <= 0) return null;
  return 100 * (aulas - faltas.clamp(0, aulas)) / aulas;
}

/// Mínimo de frequência da LDB (Lei 9.394/1996, art. 24, VI); a API usa o mesmo.
const double frequenciaMinima = 75.0;

/// Frequência do aluno como ele a vê no boletim: percentual e faltas.
class ResumoFrequencia {
  final double? percentual; // null = nenhuma aula registrada
  final int faltas; // inclui as justificadas, como no cálculo da IA
  final int aulas;

  const ResumoFrequencia({
    required this.percentual,
    required this.faltas,
    required this.aulas,
  });

  bool get semRegistro => percentual == null;
  bool get abaixoDoMinimo =>
      percentual != null && percentual! < frequenciaMinima;

  /// "88%" ou "74,6%": com uma casa quando não é inteiro, para que 74,6% não
  /// apareça arredondado como "75%" ao lado do aviso de abaixo do mínimo.
  String get valor {
    final p = percentual;
    if (p == null) return '—';
    final arredondado = (p * 10).round() / 10;
    return arredondado == arredondado.roundToDouble()
        ? '${arredondado.toStringAsFixed(0)}%'
        : '${arredondado.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  String get detalhe {
    if (semRegistro) return 'Nenhuma aula registrada';
    final minimo = frequenciaMinima.toStringAsFixed(0);
    if (aulas <= 0) {
      // Cadastro antigo: só o percentual, sem os contadores do diário
      return abaixoDoMinimo
          ? 'Abaixo do mínimo de $minimo%'
          : 'Dentro do mínimo de $minimo%';
    }
    final contagem =
        '$faltas ${faltas == 1 ? 'falta' : 'faltas'} em $aulas ${aulas == 1 ? 'aula' : 'aulas'}';
    return abaixoDoMinimo ? 'Abaixo de $minimo%: $contagem' : contagem;
  }
}

/// Texto curto para tabelas: "85%" ou "—" quando ainda não há registro.
String formatarPercentual(double? valor) =>
    valor == null ? '—' : '${valor.toStringAsFixed(0)}%';

String formatarNota(double? valor) =>
    valor == null ? '—' : valor.toStringAsFixed(1).replaceAll('.', ',');

/// Tamanho do comitê de redes da API (N_REDES em ia/treinar_modelo.py).
const int redesDoComite = 7;

/// O score é a fração de redes que preveem evasão, não uma probabilidade, por
/// isso aparece como votos. Sem a faixa de renda ele é uma média entre as faixas
/// e o número de redes fica aproximado.
String descreverVotos(double risco) {
  final votos = risco * redesDoComite;
  final inteiro = votos.round();
  final exato = (votos - inteiro).abs() < 0.001;
  return '${exato ? '' : '≈ '}$inteiro de $redesDoComite redes';
}

/// Etiqueta de risco: ponto e nível numa pílula, e os votos do comitê ao lado
/// (o nível vem sempre escrito: a cor nunca carrega o significado sozinha).
class EtiquetaRisco extends StatelessWidget {
  final NivelRisco nivel;
  final double? risco;

  /// Celular: os votos vão para baixo da pílula.
  final bool votosAbaixo;

  const EtiquetaRisco({
    super.key,
    required this.nivel,
    this.risco,
    this.votosAbaixo = false,
  });

  @override
  Widget build(BuildContext context) {
    final pilula = Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 10, 3),
      decoration: BoxDecoration(
        color: nivel.fundo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: nivel.cor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            nivel.rotulo,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: nivel.corTexto,
            ),
          ),
        ],
      ),
    );
    if (risco == null) return pilula;
    final votos = Text(
      descreverVotos(risco!),
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 12, color: EstilosApp.textoSecundario),
    );
    return votosAbaixo
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [pilula, const SizedBox(height: 4), votos],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              pilula,
              const SizedBox(width: 8),
              Flexible(child: votos),
            ],
          );
  }
}
