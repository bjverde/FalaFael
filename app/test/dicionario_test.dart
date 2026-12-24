import 'dart:convert';
import 'dart:io';

import 'package:falafael/nucleo/dicionario.dart';
import 'package:falafael/nucleo/palavras.dart';
import 'package:falafael/nucleo/palavras_iniciais.dart';
import 'package:falafael/nucleo/varredura.dart';
import 'package:flutter_test/flutter_test.dart';

/// Confere o arquivo que vai dentro do app.
void main() {
  final bytes = File('assets/dicionario/pt_br.txt.gz').readAsBytesSync();
  final relogio = Stopwatch()..start();
  final memoriaAntes = ProcessInfo.currentRss;
  final dicionario = Dicionario.deTexto(
    utf8.decode(gzip.decode(bytes)),
    diaADia: true,
  );
  final tempoDeAbrir = relogio.elapsedMilliseconds;
  final memoria = (ProcessInfo.currentRss - memoriaAntes) ~/ (1024 * 1024);
  final v = Vocabulario({}, dicionario);

  test('tem o português amplo e todas as palavras do dia a dia', () {
    expect(dicionario.tamanho, greaterThan(100000));
    for (final p in palavrasIniciais) {
      expect(dicionario.comecamCom(semAcento(p), maximo: 1), isNotEmpty);
    }
    expect(dicionario.formaCerta('agua'), 'água');
    expect(dicionario.formaCerta('esta'), 'esta');
    expect(v.sugerir('ban'), contains('banheiro'));
  });

  test('as letras prováveis reduzem a espera', () {
    /// Quantas letras passam até escrever a frase.
    int espera(String frase, String Function(String inicio) ordem) {
      var total = 0;
      for (final palavra in frase.split(' ')) {
        for (var i = 0; i < palavra.length; i++) {
          total += ordem(palavra.substring(0, i)).indexOf(palavra[i]) + 1;
        }
      }
      return total;
    }

    const frase =
        'QUERO IR AO BANHEIRO ESTOU COM MUITA SEDE ME AJUDA A SENTAR '
        'LIGA A TELEVISAO OBRIGADO POR TUDO BOA NOITE';
    final fixa = espera(frase, (_) => letrasPorFrequencia);
    final prevista = espera(frase, v.letrasDepoisDe);
    printOnFailure('fixa: $fixa, prevista: $prevista');
    expect(prevista, lessThan(fixa * 0.6));
  });

  test('a busca é rápida', () {
    relogio
      ..reset()
      ..start();
    for (var i = 0; i < 100; i++) {
      v
        ..letrasDepoisDe('')
        ..letrasDepoisDe('co')
        ..sugerir('co');
    }
    final media = relogio.elapsedMicroseconds / 100;
    printOnFailure('abrir: $tempoDeAbrir ms, $memoria MB; busca: $media µs');
    expect(media, lessThan(50000));
  });
}
