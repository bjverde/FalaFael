/// Sugestão de palavras a partir das primeiras letras.
library;

import 'dart:math';

import 'palavras_iniciais.dart';

/// Junta as palavras iniciais às que a pessoa já usou.
class Vocabulario {
  Vocabulario([Map<String, int> usos = const {}]) : _usos = Map.of(usos);

  /// Com uma letra só, quase todo palpite estaria errado.
  static const letrasMinimas = 2;

  /// Acima disso, as palavras menos usadas são esquecidas.
  static const maximoAprendido = 500;

  static final _posicoes = {
    for (var i = 0; i < palavrasIniciais.length; i++) palavrasIniciais[i]: i,
  };
  static final _palavra = RegExp(r'^[a-zà-ÿ]{2,30}$');

  final Map<String, int> _usos;

  /// Quantas vezes cada palavra foi falada.
  Map<String, int> get usos => Map.unmodifiable(_usos);

  /// Palavras que começam com [inicio], com ou sem acento. As mais usadas pela
  /// pessoa vêm antes.
  List<String> sugerir(String inicio, {int maximo = 2}) {
    final procurado = semAcento(inicio.toLowerCase());
    if (procurado.length < letrasMinimas) return const [];
    final achadas = [
      for (final p in {..._usos.keys, ...palavrasIniciais})
        if (semAcento(p).startsWith(procurado) && p != inicio.toLowerCase()) p,
    ];
    int posicao(String p) => _posicoes[p] ?? palavrasIniciais.length;
    achadas.sort((a, b) {
      final porUso = (_usos[b] ?? 0).compareTo(_usos[a] ?? 0);
      return porUso != 0 ? porUso : posicao(a).compareTo(posicao(b));
    });
    return achadas.take(maximo).toList();
  }

  void aprender(String frase) {
    for (final palavra in frase.toLowerCase().split(RegExp(r'\s+'))) {
      // Sem acento e já conhecida com acento: conta para a forma certa.
      final certa = _posicoes.containsKey(palavra)
          ? palavra
          : palavrasIniciais.firstWhere(
              (p) => semAcento(p) == palavra,
              orElse: () => palavra,
            );
      if (!_palavra.hasMatch(certa)) continue;
      _usos[certa] = (_usos[certa] ?? 0) + 1;
    }
    if (_usos.length <= maximoAprendido) return;
    final menosUsadas = _usos.keys.toList()
      ..sort((a, b) => _usos[a]!.compareTo(_usos[b]!));
    menosUsadas
        .take(max(0, _usos.length - maximoAprendido))
        .forEach(_usos.remove);
  }

  void esquecer() => _usos.clear();
}

String semAcento(String texto) {
  const com = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const sem = 'aaaaaeeeeiiiiooooouuuuc';
  final saida = StringBuffer();
  for (final letra in texto.split('')) {
    final i = com.indexOf(letra);
    saida.write(i < 0 ? letra : sem[i]);
  }
  return saida.toString();
}
