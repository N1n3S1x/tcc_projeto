// Perfis de acesso. O campo `perfil` de DBSistemaTCC já foi gravado com
// variações ('direcao', 'Diretor', 'Secretário'...); a forma canônica abaixo é a
// mesma usada pelas regras do Firestore (firestore.rules) e pela API (ia/).

const String perfilAluno = 'aluno';
const String perfilProfessor = 'professor';
const String perfilDirecao = 'direcao';
const String perfilSecretaria = 'secretaria';
const String perfilCoordenacao = 'coordenacao';

const Map<String, String> _sinonimos = {
  'direcao': perfilDirecao,
  'diretor': perfilDirecao,
  'diretora': perfilDirecao,
  'diretoria': perfilDirecao,
  'secretaria': perfilSecretaria,
  'secretario': perfilSecretaria,
  'coordenacao': perfilCoordenacao,
  'coordenador': perfilCoordenacao,
  'coordenadora': perfilCoordenacao,
  'professor': perfilProfessor,
  'professora': perfilProfessor,
  'aluno': perfilAluno,
  'aluna': perfilAluno,
};

String _semAcento(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const para = 'aaaaaeeeeiiiiooooouuuuc';
  final buffer = StringBuffer();
  for (final c in texto.trim().toLowerCase().split('')) {
    final i = de.indexOf(c);
    buffer.write(i >= 0 ? para[i] : c);
  }
  return buffer.toString();
}

/// Forma canônica do perfil, ou null se o valor não for reconhecido.
String? perfilCanonico(Object? valor) =>
    valor == null ? null : _sinonimos[_semAcento(valor.toString())];
