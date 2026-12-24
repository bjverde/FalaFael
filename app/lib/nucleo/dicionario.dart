/// Dicionário em memória, com o peso de cada palavra na língua.
library;

import 'dart:math';
import 'dart:typed_data';

import 'palavras_iniciais.dart';

/// As palavras ficam em ordem alfabética, sem acento, com os pesos acumulados.
/// Assim, somar o peso de tudo que começa com um trecho são duas buscas
/// binárias, mesmo com centenas de milhares de palavras.
class Dicionario {
  Dicionario(Map<String, int> pesos) {
    final ordenadas = [for (final p in pesos.keys) (semAcento(p), p)]
      ..sort((a, b) {
        final porChave = a.$1.compareTo(b.$1);
        // Com a mesma chave, a mais comum primeiro: "está" antes de "esta".
        return porChave != 0 ? porChave : pesos[b.$2]!.compareTo(pesos[a.$2]!);
      });
    _chaves = [for (final o in ordenadas) o.$1];
    _palavras = [for (final o in ordenadas) o.$2];
    _acumulado = Float64List(ordenadas.length + 1);
    for (var i = 0; i < ordenadas.length; i++) {
      _acumulado[i + 1] = _acumulado[i] + pesos[_palavras[i]]!;
    }
  }

  /// Parte do peso total dada às palavras do dia a dia. O dicionário vem de
  /// textos escritos, em que "você" e "quero" aparecem menos do que na fala.
  static const _parteDoDiaADia = 0.4;

  /// Uma palavra e um peso por linha, separados por espaço. Com [diaADia], as
  /// palavras iniciais ganham peso.
  factory Dicionario.deTexto(String texto, {bool diaADia = false}) {
    final pesos = <String, int>{};
    for (final linha in texto.split('\n')) {
      final meio = linha.indexOf(' ');
      if (meio <= 0 || linha.startsWith('#')) continue;
      final peso = int.tryParse(linha.substring(meio + 1).trim());
      if (peso != null && peso > 0) pesos[linha.substring(0, meio)] = peso;
    }
    if (diaADia) {
      final total = pesos.values.fold(0, (s, p) => s + p);
      final fator =
          total * _parteDoDiaADia / (1 - _parteDoDiaADia) / inicial.pesoTotal;
      _pesosIniciais.forEach(
        (p, peso) => pesos.update(
          p,
          (atual) => atual + (peso * fator).round(),
          ifAbsent: () => (peso * fator).round(),
        ),
      );
    }
    return Dicionario(pesos);
  }

  static final _pesosIniciais = {
    for (final (i, p) in palavrasIniciais.indexed) p: 100000 ~/ (i + 10),
  };

  /// Só as palavras do dia a dia que vêm com o código.
  static final inicial = Dicionario(_pesosIniciais);

  late final List<String> _chaves;
  late final List<String> _palavras;
  late final Float64List _acumulado;

  int get tamanho => _palavras.length;
  double get pesoTotal => _acumulado.last;

  /// Primeira posição em que a chave não vem antes de [chave].
  int _posicao(String chave) {
    var inicio = 0;
    var fim = _chaves.length;
    while (inicio < fim) {
      final meio = (inicio + fim) >> 1;
      if (_chaves[meio].compareTo(chave) < 0) {
        inicio = meio + 1;
      } else {
        fim = meio;
      }
    }
    return inicio;
  }

  /// Posições das palavras que começam com [trecho], já sem acento.
  (int, int) _faixa(String trecho) =>
      (_posicao(trecho), _posicao('$trecho\u{10FFFF}'));

  double _peso(int i) => _acumulado[i + 1] - _acumulado[i];

  /// Peso de todas as palavras que começam com [trecho].
  double pesoDe(String trecho) {
    final (inicio, fim) = _faixa(trecho);
    return _acumulado[fim] - _acumulado[inicio];
  }

  /// As palavras mais comuns que começam com [trecho].
  List<String> comecamCom(String trecho, {int maximo = 5}) {
    final (inicio, fim) = _faixa(trecho);
    final melhores = <int>[];
    for (var i = inicio; i < fim; i++) {
      if (melhores.length == maximo && _peso(i) <= _peso(melhores.last)) {
        continue;
      }
      if (melhores.length == maximo) melhores.removeLast();
      var j = melhores.length;
      while (j > 0 && _peso(melhores[j - 1]) < _peso(i)) {
        j--;
      }
      melhores.insert(min(j, melhores.length), i);
    }
    return [for (final i in melhores) _palavras[i]];
  }

  /// A forma mais comum da palavra, com acento, ou `null` se não a conhece.
  String? formaCerta(String palavra) {
    final chave = semAcento(palavra);
    final i = _posicao(chave);
    if (i == _chaves.length || _chaves[i] != chave) return null;
    for (var j = i; j < _chaves.length && _chaves[j] == chave; j++) {
      if (_palavras[j] == palavra) return palavra;
    }
    return _palavras[i];
  }
}

const _semAcento = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c',
};
final _acentuadas = RegExp('[${_semAcento.keys.join()}]');

String semAcento(String texto) =>
    texto.replaceAllMapped(_acentuadas, (m) => _semAcento[m[0]]!);
