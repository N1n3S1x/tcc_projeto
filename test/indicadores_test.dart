import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_tcc_final/service/Model/DataBase/bancoDados.dart';
import 'package:sistema_tcc_final/service/consultas_alunos.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/service/texto.dart';

void main() {
  test('média geral é ponderada pelos alunos com nota de cada turma', () {
    const indicadores = IndicadoresPainel(
      risco: ContagemRisco(total: 0, porNivel: {}),
      professores: 0,
      ocorrencias: 0,
      matriculasPorMes: [],
      turmas: [
        ResumoTurma(
          turma: '9º A',
          alunosAtivos: 30,
          alunosComNota: 30,
          media: 8,
        ),
        ResumoTurma(
          turma: '9º B',
          alunosAtivos: 10,
          alunosComNota: 10,
          media: 4,
        ),
        ResumoTurma(turma: '8º A', alunosAtivos: 5, alunosComNota: 0),
      ],
    );
    expect(indicadores.mediaGeral, 7.0); // (30×8 + 10×4) / 40
    expect(indicadores.mediaPorTurma, {'9º A': 8.0, '9º B': 4.0});
  });

  test('alunos sem resultado da IA são separados das contagens', () {
    const contagem = ContagemRisco(
      total: 100,
      porNivel: {
        NivelRisco.alto: 20,
        NivelRisco.medio: 10,
        NivelRisco.baixo: 60,
        NivelRisco.naoCalculado: 5,
      },
    );
    expect(contagem.semResultado, 5);
  });

  test('busca por nome usa o mesmo formato que a API grava', () {
    expect(normalizarBusca('  João   da SILVA '), 'joao da silva');
    expect(normalizarBusca('Conceição Ñandu'), 'conceicao nandu');
    expect(normalizarBusca(null), '');
  });
}
