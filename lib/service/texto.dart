// Normalização e formatação de texto compartilhadas pelo app. A API normaliza do
// mesmo jeito em ia/preprocessamento.py (normalizar_busca), para que a busca por
// nome do painel encontre o campo `nomeBusca` gravado no Firestore.

const String _comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñýÿºª';
const String _semAcentoMapa = 'aaaaaeeeeiiiiooooouuuucnyyoa';

/// Minúsculas e sem acento.
String semAcento(String texto) {
  final buffer = StringBuffer();
  for (final c in texto.toLowerCase().split('')) {
    final i = _comAcento.indexOf(c);
    buffer.write(i >= 0 ? _semAcentoMapa[i] : c);
  }
  return buffer.toString();
}

/// Formato do campo `nomeBusca`: minúsculas, sem acento e com espaços simples.
String normalizarBusca(String? texto) {
  if (texto == null) return '';
  return semAcento(
    texto,
  ).split(RegExp(r'\s+')).where((p) => p.isNotEmpty).join(' ');
}

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// "03/11/2026" ou "—" quando não há data.
String formatarData(DateTime? d) => d == null
    ? '—'
    : '${_doisDigitos(d.day)}/${_doisDigitos(d.month)}/${d.year}';

/// "03/11/2026 09:30" ou "—" quando não há data.
String formatarDataHora(DateTime? d) => d == null
    ? '—'
    : '${formatarData(d)} ${_doisDigitos(d.hour)}:${_doisDigitos(d.minute)}';

const _diasDaSemana = ['seg.', 'ter.', 'qua.', 'qui.', 'sex.', 'sáb.', 'dom.'];

/// "seg., 13/10/2026".
String formatarDataComDia(DateTime d) =>
    '${_diasDaSemana[d.weekday - 1]}, ${formatarData(d)}';

/// Telefone com DDD no formato "(91) 99999-0000" (ou "(91) 3333-0000").
/// Devolve null se não tiver 10 ou 11 dígitos; vazio continua vazio.
String? formatarTelefone(String texto) {
  final digitos = texto.replaceAll(RegExp(r'\D'), '');
  if (digitos.isEmpty) return '';
  if (digitos.length != 10 && digitos.length != 11) return null;
  final meio = digitos.length - 4;
  return '(${digitos.substring(0, 2)}) ${digitos.substring(2, meio)}-${digitos.substring(meio)}';
}

/// E-mail com cara de válido (algo@dominio.tld), sem espaços.
bool emailValido(String texto) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(texto.trim());
