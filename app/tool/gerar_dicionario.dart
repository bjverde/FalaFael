// Gera assets/dicionario/pt_br.txt.gz a partir do dicionário do teclado do
// Android (AOSP, licença Apache 2.0). O app não usa este script; ele só serve
// para refazer o arquivo. Rode dentro de app/ (arquivo em UTF-8, sem BOM):
//
//   dart run tool/gerar_dicionario.dart pt_BR_wordlist.combined.gz
//
// Origem do arquivo de entrada, na pasta dictionaries/ de:
// https://android.googlesource.com/platform/packages/inputmethods/LatinIME/
import 'dart:convert';
import 'dart:io';

import 'package:falafael/nucleo/dicionario.dart';

final _linha = RegExp(r'^ word=([^,]+),f=(\d+),flags=([^,]*)');
final _palavra = RegExp(r'^[a-zà-ÿ]+$');
const _deUmaLetra = {'a', 'e', 'o', 'é', 'à'};

void main(List<String> argumentos) {
  final entrada = File(argumentos.single).readAsBytesSync();
  final linhas = const LineSplitter().convert(
    utf8.decode(gzip.decode(entrada)),
  );

  // Já vem da mais para a menos comum. O número do arquivo é uma escala
  // logarítmica de base não informada, então o peso sai da posição, pela lei de
  // Zipf: a palavra na posição n é usada cerca de 1/n vezes.
  final pesos = <String, double>{};
  var posicao = 0;
  for (final linha in linhas) {
    final achado = _linha.firstMatch(linha);
    if (achado == null) continue;
    posicao++;
    final palavra = achado[1]!.toLowerCase();
    if (achado[3] == 'abbreviation' ||
        !_palavra.hasMatch(palavra) ||
        palavra.length == 1 && !_deUmaLetra.contains(palavra)) {
      continue;
    }
    pesos.update(
      palavra,
      (p) => p + 1e8 / (posicao + 2.7),
      ifAbsent: () => 1e8 / (posicao + 2.7),
    );
  }

  // "agua" é quase sempre "água" sem o acento; "esta" e "está" são duas.
  final maior = <String, double>{};
  pesos.forEach((palavra, peso) {
    final chave = semAcento(palavra);
    if (peso > (maior[chave] ?? 0)) maior[chave] = peso;
  });
  pesos.removeWhere((p, peso) => peso * 20 < maior[semAcento(p)]!);

  final palavras = pesos.keys.toList()..sort();
  final saida = StringBuffer(
    '# Derivado de pt_BR_wordlist.combined (versão 54), do teclado do Android.\n'
    '# Copyright (C) The Android Open Source Project. Licença Apache 2.0.\n'
    '# Alterado por tool/gerar_dicionario.dart: palavra e peso.\n',
  );
  for (final p in palavras) {
    saida.write('$p ${pesos[p]!.round()}\n');
  }
  final bytes = GZipCodec(level: 9).encode(utf8.encode(saida.toString()));
  File('assets/dicionario/pt_br.txt.gz').writeAsBytesSync(bytes);
  stdout.writeln('${palavras.length} palavras, ${bytes.length} bytes');
}
