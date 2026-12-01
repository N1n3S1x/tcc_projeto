// Perfis de acesso. O campo `perfil` de DBSistemaTCC já foi gravado com
// variações ('direcao', 'Diretor', 'Secretário'...); a forma canônica abaixo é a
// mesma usada pelas regras do Firestore (firestore.rules) e pela API (ia/).

import 'package:sistema_tcc_final/service/texto.dart';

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

/// Só a direção re-treina o modelo de IA: a API recusa os outros perfis
/// (rota /modelo/retreinar), então o botão nem aparece para eles.
bool podeAtualizarModelo(Object? perfil) =>
    perfilCanonico(perfil) == perfilDirecao;

/// Forma canônica do perfil, ou null se o valor não for reconhecido.
String? perfilCanonico(Object? valor) =>
    valor == null ? null : _sinonimos[semAcento(valor.toString()).trim()];
