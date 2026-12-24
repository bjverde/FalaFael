/// Sugestão de palavras e das próximas letras a partir do que já foi escrito.
library;

import 'dart:math';

import 'dicionario.dart';
import 'varredura.dart';

/// Junta o dicionário às palavras que a pessoa já usou.
class Vocabulario {
  Vocabulario([Map<String, int> usos = const {}, Dicionario? dicionario])
    : _usos = Map.of(usos),
      dicionario = dicionario ?? Dicionario.inicial;

  /// Com uma letra só, quase todo palpite estaria errado.
  static const letrasMinimas = 2;

  /// Acima disso, as palavras menos usadas são esquecidas.
  static const maximoAprendido = 500;

  /// Quanto vale cada uso da pessoa, em relação a toda a língua. Com isso, uma
  /// palavra dita algumas vezes já conta como uma das mais comuns.
  static const _pesoDoUso = 0.001;

  static final _palavra = RegExp(r'^[a-zà-ÿ]{2,30}$');

  final Map<String, int> _usos;

  /// Pode ser trocado por um maior depois que o app já abriu.
  Dicionario dicionario;

  /// Quantas vezes cada palavra foi falada.
  Map<String, int> get usos => Map.unmodifiable(_usos);

  /// Palavras que começam com [inicio], com ou sem acento. As mais usadas pela
  /// pessoa vêm antes.
  List<String> sugerir(String inicio, {int maximo = 2}) {
    final digitado = inicio.toLowerCase();
    final procurado = semAcento(digitado);
    if (procurado.length < letrasMinimas) return const [];
    final usadas = [
      for (final p in _usos.keys)
        if (semAcento(p).startsWith(procurado)) p,
    ]..sort((a, b) => _usos[b]!.compareTo(_usos[a]!));
    return {
      ...usadas,
      // Uma a mais, porque a própria palavra digitada pode estar na lista.
      ...dicionario.comecamCom(procurado, maximo: maximo + 1),
    }.where((p) => p != digitado).take(maximo).toList();
  }

  /// Todas as letras, das mais para as menos prováveis depois de [inicio], que é
  /// o começo da palavra atual. As que nunca aparecem ficam no fim, na ordem
  /// comum, para a pessoa ainda poder escrever nomes.
  String letrasDepoisDe(String inicio) {
    final trecho = semAcento(inicio.toLowerCase());
    final pesos = {
      for (final l in letrasPorFrequencia.toLowerCase().split(''))
        l: dicionario.pesoDe('$trecho$l'),
    };
    _usos.forEach((palavra, vezes) {
      final chave = semAcento(palavra);
      if (chave.length <= trecho.length || !chave.startsWith(trecho)) return;
      pesos.update(
        chave[trecho.length],
        (p) => p + vezes * _pesoDoUso * dicionario.pesoTotal,
        ifAbsent: () => 0,
      );
    });
    final ordem = letrasPorFrequencia.toLowerCase();
    final letras = ordem.split('')
      ..sort((a, b) {
        final porPeso = pesos[b]!.compareTo(pesos[a]!);
        return porPeso != 0
            ? porPeso
            : ordem.indexOf(a).compareTo(ordem.indexOf(b));
      });
    return letras.join().toUpperCase();
  }

  void aprender(String frase) {
    for (final palavra in frase.toLowerCase().split(RegExp(r'\s+'))) {
      // Sem acento e já conhecida com acento: conta para a forma certa.
      final certa = dicionario.formaCerta(palavra) ?? palavra;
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

  void esquecer(String palavra) => _usos.remove(palavra);

  void esquecerTodas() => _usos.clear();
}
