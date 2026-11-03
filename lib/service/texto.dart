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
