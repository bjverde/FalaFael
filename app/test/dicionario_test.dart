import 'dart:convert';
import 'dart:io';
import 'dart:math';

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

  test('compara a espera de cada modo de escolher letras', () {
    const frase =
        'QUERO IR AO BANHEIRO ESTOU COM MUITA SEDE ME AJUDA A SENTAR '
        'LIGA A TELEVISAO OBRIGADO POR TUDO BOA NOITE';

    /// Passos até escolher [letra] na lista: a primeira opção dura dois.
    int passos(List<Opcao> opcoes, bool Function(Opcao) tem) =>
        opcoes.indexWhere(tem) + 2;

    /// Média de passos por letra, sem contar as palavras sugeridas.
    double media({
      required bool prever,
      bool grupos = false,
      bool vogais = false,
    }) {
      var total = 0;
      var letras = 0;
      for (final palavra in frase.split(' ')) {
        for (var i = 0; i < palavra.length; i++) {
          final letra = palavra[i];
          final ordem = prever
              ? v.letrasDepoisDe(palavra.substring(0, i))
              : letrasPorFrequencia;
          final lista = opcoesPara(
            'A${palavra.substring(0, i)}',
            ordemDasLetras: ordem,
            porGrupos: grupos,
          );
          var custo = grupos
              ? passos(
                      lista,
                      (o) =>
                          o.rotulo.split(' ').contains(letra) &&
                          o.acao == Acao.grupo,
                    ) +
                    passos(
                      opcoesDoGrupo(
                        gruposDe(ordem).firstWhere((g) => g.contains(letra)),
                      ),
                      (o) => o.rotulo == letra,
                    )
              : passos(lista, (o) => o.rotulo == letra);
          final asVogais = ordem.replaceAll(RegExp('[^AEIOU]'), '');
          if (vogais && asVogais.contains(letra)) {
            custo = min(custo, asVogais.indexOf(letra) + 2);
          }
          total += custo;
          letras++;
        }
      }
      return total / letras;
    }

    final fixa = media(prever: false);
    final fixaEmGrupos = media(prever: false, grupos: true);
    final fixaComVogais = media(prever: false, vogais: true);
    final prevista = media(prever: true);
    final previstaEmGrupos = media(prever: true, grupos: true);
    final previstaComVogais = media(prever: true, vogais: true);
    final resumo =
        'fixa: $fixa, grupos $fixaEmGrupos, vogais $fixaComVogais; '
        'prevista: $prevista, grupos $previstaEmGrupos, '
        'vogais $previstaComVogais';
    printOnFailure(resumo);
    expect(fixaEmGrupos, lessThan(fixa), reason: resumo);
    expect(fixaComVogais, lessThan(fixa), reason: resumo);
    // Com a previsão, o segundo passo não compensa.
    expect(prevista, lessThan(previstaEmGrupos), reason: resumo);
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
