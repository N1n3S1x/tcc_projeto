import 'package:flutter/material.dart';
import 'package:sistema_tcc_final/service/risco_evasao.dart';
import 'package:sistema_tcc_final/utils/estilos_app.dart';

// ============================================================================
// TABELAS DO SISTEMA
// ============================================================================
// O mesmo cartão, cabeçalho, linha e etiquetas em todas as tabelas (Painel de
// risco, Boletim, Lançar notas, Chamada, Histórico, Matrículas, Funcionários).
// Em tela estreita as telas trocam a tabela pelos cartões do fim deste arquivo.

const _raio = Radius.circular(12);
const _borda = BorderSide(color: EstilosApp.border);

/// Algarismos de mesma largura: números alinham coluna abaixo.
const estiloNumero = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

const _estiloCabecalho = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.5,
  color: EstilosApp.textoSecundario,
);

/// Rótulo pequeno em maiúsculas (cabeçalhos e dados dos cartões do celular).
class RotuloPequeno extends StatelessWidget {
  final String texto;

  const RotuloPequeno(this.texto, {super.key});

  @override
  Widget build(BuildContext context) => Text(
    texto.toUpperCase(),
    semanticsLabel: texto,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: _estiloCabecalho.copyWith(fontSize: 11),
  );
}

// ---------------------------------------------------------------------------
// Colunas e ordenação
// ---------------------------------------------------------------------------
class ColunaTabela {
  final String titulo;

  /// Parte da largura que sobra (como o flex de um Expanded)...
  final int flex;

  /// ...ou largura fixa, para números, etiquetas e ações.
  final double? largura;

  /// Números alinham à direita.
  final bool numerica;

  /// O título vira um botão que pede a ordenação por esta coluna.
  final bool ordenavel;

  const ColunaTabela(
    this.titulo, {
    this.flex = 1,
    this.largura,
    this.numerica = false,
    this.ordenavel = false,
  });
}

class OrdemTabela {
  final int coluna;
  final bool crescente;

  const OrdemTabela(this.coluna, {this.crescente = true});

  /// Clicar na mesma coluna inverte; numa nova, começa pelo sentido indicado.
  OrdemTabela alternar(int nova, {bool crescenteAoTrocar = true}) =>
      nova == coluna
      ? OrdemTabela(coluna, crescente: !crescente)
      : OrdemTabela(nova, crescente: crescenteAoTrocar);
}

Widget _celula(ColunaTabela coluna, Widget filho, EdgeInsets espaco) {
  final conteudo = Padding(
    padding: espaco,
    child: Align(
      alignment: coluna.numerica ? Alignment.centerRight : Alignment.centerLeft,
      child: filho,
    ),
  );
  return coluna.largura != null
      ? SizedBox(width: coluna.largura, child: conteudo)
      : Expanded(flex: coluna.flex, child: conteudo);
}

Border _bordas({bool topo = false, bool laterais = false, bool base = true}) =>
    Border(
      top: topo ? _borda : BorderSide.none,
      left: laterais ? _borda : BorderSide.none,
      right: laterais ? _borda : BorderSide.none,
      bottom: base ? _borda : BorderSide.none,
    );

// ---------------------------------------------------------------------------
// Cabeçalho e linha (usados soltos nas listas longas, que montam só o visível)
// ---------------------------------------------------------------------------
class CabecalhoTabela extends StatelessWidget {
  final List<ColunaTabela> colunas;
  final OrdemTabela? ordem;
  final ValueChanged<int>? aoOrdenar;

  /// Laterais desenhadas pela própria linha (listas fora de um cartão).
  final bool bordasLaterais;

  const CabecalhoTabela({
    super.key,
    required this.colunas,
    this.ordem,
    this.aoOrdenar,
    this.bordasLaterais = false,
  });

  Widget _titulo(int i) {
    final coluna = colunas[i];
    if (!coluna.ordenavel || aoOrdenar == null) {
      return Text(
        coluna.titulo.toUpperCase(),
        semanticsLabel: coluna.titulo,
        style: _estiloCabecalho,
        overflow: TextOverflow.ellipsis,
      );
    }
    final ativa = ordem?.coluna == i;
    final seta = !ativa
        ? Icons.unfold_more
        : ordem!.crescente
        ? Icons.arrow_upward
        : Icons.arrow_downward;
    return Semantics(
      button: true,
      label: ativa
          ? 'Ordenado por ${coluna.titulo}, '
                '${ordem!.crescente ? 'crescente' : 'decrescente'}'
          : 'Ordenar por ${coluna.titulo}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => aoOrdenar!(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  coluna.titulo.toUpperCase(),
                  style: _estiloCabecalho.copyWith(
                    color: ativa ? EstilosApp.primariaEscura : null,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                seta,
                size: 14,
                color: ativa ? EstilosApp.primary : EstilosApp.textoDica,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: EstilosApp.superficieSuave,
        border: _bordas(laterais: bordasLaterais),
      ),
      child: Row(
        children: [
          for (var i = 0; i < colunas.length; i++)
            _celula(
              colunas[i],
              _titulo(i),
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
        ],
      ),
    );
  }
}

class LinhaTabela extends StatefulWidget {
  final List<ColunaTabela> colunas;
  final List<Widget> celulas;
  final VoidCallback? aoTocar;
  final bool bordaInferior;
  final bool bordasLaterais;

  const LinhaTabela({
    super.key,
    required this.colunas,
    required this.celulas,
    this.aoTocar,
    this.bordaInferior = true,
    this.bordasLaterais = false,
  }) : assert(colunas.length == celulas.length);

  @override
  State<LinhaTabela> createState() => _LinhaTabelaState();
}

class _LinhaTabelaState extends State<LinhaTabela> {
  bool _emFoco = false;

  @override
  Widget build(BuildContext context) {
    final conteudo = Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: _bordas(
          laterais: widget.bordasLaterais,
          base: widget.bordaInferior,
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < widget.colunas.length; i++)
            _celula(
              widget.colunas[i],
              widget.celulas[i],
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
        ],
      ),
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _emFoco = true),
      onExit: (_) => setState(() => _emFoco = false),
      child: Material(
        color: _emFoco ? EstilosApp.linhaEmFoco : Colors.white,
        child: widget.aoTocar == null
            ? conteudo
            : InkWell(onTap: widget.aoTocar, child: conteudo),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Partes do cartão: barra de cima e rodapé
// ---------------------------------------------------------------------------
/// Título do cartão à esquerda e ações (botões, filtros) à direita.
class BarraDaTabela extends StatelessWidget {
  final String? titulo;
  final String? detalhe;
  final List<Widget> acoes;

  /// Linha extra abaixo do título (abas, filtros).
  final Widget? abaixo;

  const BarraDaTabela({
    super.key,
    this.titulo,
    this.detalhe,
    this.acoes = const [],
    this.abaixo,
  });

  @override
  Widget build(BuildContext context) {
    final cabeca = Wrap(
      spacing: 10,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        if (titulo != null)
          Text(
            titulo!,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: EstilosApp.tituloCartao,
            ),
          ),
        if (detalhe != null)
          Text(
            detalhe!,
            style: const TextStyle(
              fontSize: 13,
              color: EstilosApp.textoSecundario,
            ),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (titulo != null || detalhe != null) cabeca,
              if (acoes.isNotEmpty)
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: acoes,
                ),
            ],
          ),
          if (abaixo != null) ...[
            if (titulo != null || acoes.isNotEmpty) const SizedBox(height: 12),
            abaixo!,
          ],
        ],
      ),
    );
  }
}

/// Texto à esquerda ("Mostrando 12 de 40") e uma ação à direita.
class RodapeDaTabela extends StatelessWidget {
  final String? texto;
  final Widget? acao;

  const RodapeDaTabela({super.key, this.texto, this.acao});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (texto != null)
            Text(
              texto!,
              style: const TextStyle(
                fontSize: 13,
                color: EstilosApp.textoSecundario,
              ),
            ),
          ?acao,
        ],
      ),
    );
  }
}

/// Moldura do cartão: branco, borda fina, cantos de 12.
class CartaoDaTabela extends StatelessWidget {
  final Widget child;

  const CartaoDaTabela({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(_raio),
      ),
      // Borda por cima do conteúdo: as linhas brancas não a cobrem
      foregroundDecoration: const BoxDecoration(
        border: Border.fromBorderSide(_borda),
        borderRadius: BorderRadius.all(_raio),
      ),
      child: child,
    );
  }
}

/// Bordas e cantos das partes de uma tabela montada aos pedaços (listas
/// longas, que só montam as linhas visíveis): topo, meio e base do cartão.
BoxDecoration decoracaoPedacoDaTabela({bool topo = false, bool base = false}) =>
    BoxDecoration(
      color: Colors.white,
      border: Border(
        top: topo ? _borda : BorderSide.none,
        left: _borda,
        right: _borda,
        bottom: base ? _borda : BorderSide.none,
      ),
      borderRadius: BorderRadius.vertical(
        top: topo ? _raio : Radius.zero,
        bottom: base ? _raio : Radius.zero,
      ),
    );

// ---------------------------------------------------------------------------
// A tabela inteira
// ---------------------------------------------------------------------------
class LinhaDaTabela {
  final List<Widget> celulas;
  final VoidCallback? aoTocar;
  final Key? chave;

  const LinhaDaTabela(this.celulas, {this.aoTocar, this.chave});
}

class TabelaDoSistema extends StatelessWidget {
  final List<ColunaTabela> colunas;
  final List<LinhaDaTabela> linhas;
  final Widget? barra;
  final Widget? rodape;

  /// Mostrado no lugar das linhas quando não há nenhuma.
  final Widget? vazio;

  /// Abaixo desta largura a tabela rola para o lado.
  final double larguraMinima;

  final OrdemTabela? ordem;
  final ValueChanged<int>? aoOrdenar;

  /// Sem o cartão em volta: para tabelas dentro de um cartão que já existe.
  final bool moldura;

  const TabelaDoSistema({
    super.key,
    required this.colunas,
    required this.linhas,
    this.barra,
    this.rodape,
    this.vazio,
    this.larguraMinima = 0,
    this.ordem,
    this.aoOrdenar,
    this.moldura = true,
  });

  @override
  Widget build(BuildContext context) {
    final semLinhas = linhas.isEmpty && vazio != null;
    final tabela = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabecalhoTabela(colunas: colunas, ordem: ordem, aoOrdenar: aoOrdenar),
        for (final (i, linha) in linhas.indexed)
          LinhaTabela(
            key: linha.chave,
            colunas: colunas,
            celulas: linha.celulas,
            aoTocar: linha.aoTocar,
            bordaInferior: rodape != null || i < linhas.length - 1,
          ),
      ],
    );
    final conteudo = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (barra != null) ...[
          barra!,
          const Divider(height: 1, thickness: 1, color: EstilosApp.border),
        ],
        if (semLinhas)
          vazio!
        else
          LayoutBuilder(
            builder: (context, limites) => limites.maxWidth >= larguraMinima
                ? tabela
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(width: larguraMinima, child: tabela),
                  ),
          ),
        ?rodape,
      ],
    );
    return moldura ? CartaoDaTabela(child: conteudo) : conteudo;
  }
}

/// Mensagem centralizada para tabela vazia ou com erro.
class AvisoDaTabela extends StatelessWidget {
  final String texto;
  final Widget? acao;

  const AvisoDaTabela(this.texto, {super.key, this.acao});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Column(
        children: [
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(color: EstilosApp.textoSecundario),
          ),
          if (acao != null) ...[const SizedBox(height: 12), acao!],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Abas de filtro com contagem (Todos 40 · Alto 10 · Médio 10 ...)
// ---------------------------------------------------------------------------
class AbaDeFiltro {
  final String rotulo;
  final String? contagem;
  final Color? ponto;
  final bool selecionada;
  final VoidCallback? aoTocar;
  final Key? chave;

  const AbaDeFiltro({
    required this.rotulo,
    this.contagem,
    this.ponto,
    this.selecionada = false,
    this.aoTocar,
    this.chave,
  });
}

class AbasDeFiltro extends StatelessWidget {
  final List<AbaDeFiltro> abas;

  /// Celular: pílulas numa linha que desliza para o lado.
  final bool deslizar;

  const AbasDeFiltro({super.key, required this.abas, this.deslizar = false});

  Widget _aba(AbaDeFiltro aba) {
    final fundo = aba.selecionada
        ? EstilosApp.primariaSuave
        : (deslizar ? Colors.white : Colors.transparent);
    final contorno = aba.selecionada
        ? EstilosApp.primariaBorda
        : (deslizar ? EstilosApp.border : Colors.transparent);
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(deslizar ? 999 : 8),
      side: BorderSide(color: contorno),
    );
    return Semantics(
      selected: aba.selecionada,
      child: Material(
        key: aba.chave,
        color: fundo,
        shape: forma,
        child: InkWell(
          customBorder: forma,
          onTap: aba.aoTocar,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (aba.ponto != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: aba.ponto,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  aba.rotulo,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: aba.selecionada
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: aba.selecionada
                        ? EstilosApp.primariaEscura
                        : EstilosApp.rotuloCampo,
                  ),
                ),
                if (aba.contagem != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(minWidth: 22),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: aba.selecionada || deslizar
                          ? Colors.white
                          : EstilosApp.background,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      aba.contagem!,
                      textAlign: TextAlign.center,
                      style: estiloNumero.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: EstilosApp.rotuloCampo,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!deslizar) {
      return Wrap(spacing: 4, runSpacing: 4, children: abas.map(_aba).toList());
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, aba) in abas.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            _aba(aba),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Conteúdo das células
// ---------------------------------------------------------------------------
/// Iniciais do nome (duas primeiras palavras com letra), num círculo índigo.
String iniciaisDoNome(String nome) {
  final palavras = nome
      .split(RegExp(r'\s+'))
      .where(
        (p) => p.length > 2 && RegExp(r'^\p{L}', unicode: true).hasMatch(p),
      )
      .toList();
  if (palavras.isEmpty) {
    final limpo = nome.trim();
    return limpo.isEmpty ? '?' : limpo[0].toUpperCase();
  }
  return palavras.take(2).map((p) => p[0].toUpperCase()).join();
}

class AvatarIniciais extends StatelessWidget {
  final String nome;
  final double tamanho;

  const AvatarIniciais(this.nome, {super.key, this.tamanho = 36});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: tamanho,
        height: tamanho,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: EstilosApp.primariaSuave,
          shape: BoxShape.circle,
        ),
        child: Text(
          iniciaisDoNome(nome),
          style: TextStyle(
            fontSize: tamanho * 0.36,
            fontWeight: FontWeight.w600,
            color: EstilosApp.primariaEscura,
          ),
        ),
      ),
    );
  }
}

/// Avatar, nome e uma linha de detalhe (matrícula, turma...).
class CelulaPessoa extends StatelessWidget {
  final String nome;
  final String? detalhe;
  final bool comAvatar;

  /// Algo embaixo do nome (no celular, a etiqueta de status vai aqui em vez
  /// de ficar ao lado, onde espremia o nome).
  final Widget? abaixo;

  const CelulaPessoa({
    super.key,
    required this.nome,
    this.detalhe,
    this.comAvatar = true,
    this.abaixo,
  });

  @override
  Widget build(BuildContext context) {
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          nome,
          overflow: TextOverflow.ellipsis,
          maxLines: abaixo == null ? 1 : 2,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: EstilosApp.tituloCartao,
          ),
        ),
        if (detalhe != null && detalhe!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            detalhe!,
            overflow: TextOverflow.ellipsis,
            maxLines: abaixo == null ? 1 : 2,
            style: const TextStyle(
              fontSize: 12,
              color: EstilosApp.textoSecundario,
            ),
          ),
        ],
        if (abaixo != null) ...[const SizedBox(height: 6), abaixo!],
      ],
    );
    if (!comAvatar) return textos;
    // Coluna estreita demais: só o texto (o avatar é enfeite)
    return LayoutBuilder(
      builder: (context, limites) => limites.maxWidth < 120
          ? textos
          : Row(
              children: [
                AvatarIniciais(nome),
                const SizedBox(width: 12),
                Flexible(child: textos),
              ],
            ),
    );
  }
}

/// Etiqueta em pílula com um ponto colorido: situação, risco, presença.
class EtiquetaStatus extends StatelessWidget {
  final String texto;
  final Color ponto;
  final Color fundo;
  final Color corTexto;

  const EtiquetaStatus({
    super.key,
    required this.texto,
    required this.ponto,
    required this.fundo,
    required this.corTexto,
  });

  const EtiquetaStatus.sucesso(this.texto, {super.key})
    : ponto = EstilosApp.riscoBaixo,
      fundo = EstilosApp.sucessoFundo,
      corTexto = EstilosApp.sucesso;

  const EtiquetaStatus.aviso(this.texto, {super.key})
    : ponto = EstilosApp.aviso,
      fundo = EstilosApp.avisoFundo,
      corTexto = EstilosApp.avisoTexto;

  const EtiquetaStatus.perigo(this.texto, {super.key})
    : ponto = EstilosApp.perigo,
      fundo = EstilosApp.perigoFundo,
      corTexto = EstilosApp.perigoTexto;

  const EtiquetaStatus.info(this.texto, {super.key})
    : ponto = EstilosApp.info,
      fundo = EstilosApp.infoFundo,
      corTexto = EstilosApp.info;

  const EtiquetaStatus.neutra(this.texto, {super.key})
    : ponto = EstilosApp.textoDica,
      fundo = EstilosApp.background,
      corTexto = EstilosApp.rotuloCampo;

  EtiquetaStatus.risco(NivelRisco nivel, {super.key})
    : texto = nivel.rotulo,
      ponto = nivel.cor,
      fundo = nivel.fundo,
      corTexto = nivel.corTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 10, 3),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: ponto, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: corTexto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ponto e texto, sem pílula: informação de apoio (situação da matrícula).
class PontoStatus extends StatelessWidget {
  final String texto;
  final Color cor;

  const PontoStatus(this.texto, {super.key, required this.cor});

  /// Matrícula ativa em verde; evadido, transferido etc. em cinza.
  PontoStatus.matricula(String situacao, {super.key})
    : texto = situacao,
      cor = situacao.toLowerCase().startsWith('ativ')
          ? EstilosApp.riscoBaixo
          : EstilosApp.textoDica;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: EstilosApp.rotuloCampo),
          ),
        ),
      ],
    );
  }
}

/// "68%" e uma barrinha; abaixo do mínimo legal (75%) tudo em vermelho.
class BarraFrequencia extends StatelessWidget {
  final double? percentual;
  final double larguraBarra;

  const BarraFrequencia(this.percentual, {super.key, this.larguraBarra = 96});

  @override
  Widget build(BuildContext context) {
    final baixa = percentual != null && percentual! < frequenciaMinima;
    final cor = baixa ? EstilosApp.perigo : EstilosApp.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 44,
          child: Text(
            formatarPercentual(percentual),
            textAlign: TextAlign.right,
            style: estiloNumero.copyWith(
              fontWeight: FontWeight.w500,
              color: baixa ? EstilosApp.perigo : EstilosApp.textDark,
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Flexible: em coluna estreita a barra encolhe em vez de estourar
        Flexible(
          child: ExcludeSemantics(
            child: Container(
              width: larguraBarra,
              height: 6,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: EstilosApp.border,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ((percentual ?? 0) / 100).clamp(0.0, 1.0),
                heightFactor: 1,
                child: ColoredBox(color: cor),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Cor de uma nota: abaixo de 5 em vermelho, de 5 a 6,9 em âmbar.
Color corDaNota(double? nota, {Color normal = EstilosApp.tituloCartao}) =>
    nota == null
    ? EstilosApp.textoDica
    : nota < mediaRecuperacao
    ? EstilosApp.perigo
    : nota < mediaAprovacao
    ? EstilosApp.avisoTexto
    : normal;

/// Nota com uma casa e vírgula ("7,5"), colorida pela faixa.
class TextoNota extends StatelessWidget {
  final double? nota;
  final double tamanho;
  final FontWeight? peso;

  const TextoNota(this.nota, {super.key, this.tamanho = 14, this.peso});

  @override
  Widget build(BuildContext context) {
    final abaixo = nota != null && nota! < mediaAprovacao;
    return Text(
      formatarNota(nota),
      style: estiloNumero.copyWith(
        fontSize: tamanho,
        fontWeight: peso ?? (abaixo ? FontWeight.w600 : FontWeight.w400),
        color: corDaNota(nota, normal: EstilosApp.textDark),
      ),
    );
  }
}

/// Botão de ícone discreto das colunas de ações (ganha cor sob o mouse).
class AcaoDaLinha extends StatelessWidget {
  final IconData icone;
  final String dica;
  final VoidCallback? aoTocar;

  const AcaoDaLinha({
    super.key,
    required this.icone,
    required this.dica,
    this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: dica,
      onPressed: aoTocar,
      icon: Icon(icone, size: 20),
      // 40 px: duas ações cabem numa coluna de 112
      visualDensity: VisualDensity.compact,
      color: EstilosApp.textoSecundario,
      hoverColor: EstilosApp.primariaSuave,
      highlightColor: EstilosApp.primariaSuave,
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Celular: cada linha vira um cartão
// ---------------------------------------------------------------------------
class CartaoDaLista extends StatelessWidget {
  final Widget child;
  final VoidCallback? aoTocar;
  final EdgeInsets espaco;

  const CartaoDaLista({
    super.key,
    required this.child,
    this.aoTocar,
    this.espaco = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final forma = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(_raio),
      side: _borda,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: forma,
        child: InkWell(
          customBorder: forma,
          onTap: aoTocar,
          child: Padding(padding: espaco, child: child),
        ),
      ),
    );
  }
}

/// Faixa cinza-clara com até três dados lado a lado (rótulo em cima).
class FaixaDeDados extends StatelessWidget {
  final List<(String, Widget)> dados;

  const FaixaDeDados(this.dados, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: EstilosApp.superficieSuave,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, (rotulo, valor)) in dados.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RotuloPequeno(rotulo),
                  const SizedBox(height: 4),
                  valor,
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "68%" grande com a barrinha embaixo (dentro da [FaixaDeDados]).
class FrequenciaEmBloco extends StatelessWidget {
  final double? percentual;

  const FrequenciaEmBloco(this.percentual, {super.key});

  @override
  Widget build(BuildContext context) {
    final baixa = percentual != null && percentual! < frequenciaMinima;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          formatarPercentual(percentual),
          style: estiloNumero.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: baixa ? EstilosApp.perigo : EstilosApp.tituloCartao,
          ),
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Container(
            height: 4,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: EstilosApp.border,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ((percentual ?? 0) / 100).clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(
                color: baixa ? EstilosApp.perigo : EstilosApp.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
