import 'dart:convert';

import 'package:falafael/casca/voz.dart';
import 'package:falafael/nucleo/ajustes.dart';
import 'package:falafael/nucleo/calibracao.dart';
import 'package:falafael/nucleo/leitura_facial.dart';
import 'package:falafael/nucleo/registro.dart';
import 'package:falafael/nucleo/sinais.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

Calibracao _calibrar(LeituraFacial Function(Sinal? sinal, int ms) fazer) {
  final calibracao = Calibracao(regrasIniciais);
  for (var ms = 0; calibracao.fase != FaseDaCalibracao.fim; ms += 33) {
    if (ms > 200000) fail('A calibração não terminou.');
    final gravando = calibracao.fase == FaseDaCalibracao.gravar;
    calibracao.processar(
      fazer(gravando ? calibracao.etapa.sinal : null, ms),
      Duration(milliseconds: ms),
    );
  }
  return calibracao;
}

void main() {
  group('ajustes', () {
    test('voltam iguais depois de guardados', () {
      final ajustes = const Ajustes()
          .comTempos(
            passo: const Duration(milliseconds: 750),
            falarLetras: false,
          )
          .comProximaExpressao(Sinal.nao)
          .comLimiar(Sinal.sim, 0.6)
          .comFrases([' Oi ', 'oi', '', 'Tudo bem?', 'x' * 200])
          .comSugestoes(false);
      expect(ajustes.frases, ['Oi', 'Tudo bem?']);
      final lidos = Ajustes.deJson(
        jsonDecode(jsonEncode(ajustes.paraJson())) as Map<String, dynamic>,
      );
      expect(lidos.paraJson(), ajustes.paraJson());
    });

    test('valores estragados voltam ao inicial', () {
      final lidos = Ajustes.deJson({
        'passo': 0,
        'dormir': 'x',
        'regras': {
          'sim': {'expressao': 'nenhuma', 'limiar': 0.5, 'soltura': 0.3},
          'nao': {'expressao': 'abrirBoca', 'limiar': 0.2, 'soltura': 0.9},
          'talvez': 3,
        },
      });
      expect(lidos.paraJson(), const Ajustes().paraJson());
      final repetida = const Ajustes().comRegra(
        Sinal.nao,
        regrasIniciais[Sinal.sim]!,
      );
      expect(
        Ajustes.deJson(repetida.paraJson()).regras,
        regrasIniciais,
        reason: 'dois sinais não podem usar a mesma expressão',
      );
    });

    test('o NÃO antigo, de fechar os olhos, vira fazer bico', () {
      final antigos = const Ajustes()
          .comRegra(
            Sinal.nao,
            regrasIniciais[Sinal.nao]!.copiar(expressao: Expressao.fecharOlhos),
          )
          .comLimiar(Sinal.sim, 0.24);
      final json = antigos.paraJson();
      expect(
        Ajustes.deJson(json).regras[Sinal.nao]!.expressao,
        Expressao.fecharOlhos,
        reason: 'na versão 2, foi a pessoa que escolheu',
      );
      final lidos = Ajustes.deJson({...json, 'versao': 1});
      expect(lidos.regras[Sinal.nao], same(regrasIniciais[Sinal.nao]));
      expect(lidos.regras[Sinal.sim]!.limiar, closeTo(0.24, 0.001));
    });

    test('trocar a expressão pula as que já estão em uso', () {
      var ajustes = const Ajustes();
      final vistas = <Expressao>{};
      for (var i = 0; i < 4; i++) {
        ajustes = ajustes.comProximaExpressao(Sinal.sim);
        vistas.add(ajustes.regras[Sinal.sim]!.expressao);
      }
      expect(vistas, hasLength(4));
      expect(vistas, isNot(contains(Expressao.abrirBoca)));
      expect(vistas, isNot(contains(Expressao.fazerBico)));
    });

    test('o limiar respeita os limites e fica acima da soltura', () {
      for (final limiar in [-1.0, 0.1, 0.5, 2.0]) {
        final r = const Ajustes()
            .comLimiar(Sinal.sim, limiar)
            .regras[Sinal.sim]!;
        expect(r.limiar, inInclusiveRange(0.1, 0.95));
        expect(r.soltura, lessThan(r.limiar));
      }
    });
  });

  group('calibração', () {
    test('o limiar fica entre o repouso e a expressão da pessoa', () {
      final calibracao = _calibrar(
        (sinal, ms) => rosto(
          sobrancelhas: sinal == Sinal.sim ? 0.3 : 0.05,
          // Uma piscada por segundo não estraga o repouso.
          bico: sinal == Sinal.nao || ms % 1000 < 90 ? 0.7 : 0.1,
          boca: sinal == Sinal.talvez ? 0.5 : 0.01,
        ),
      );
      final ajustes = calibracao.aplicarEm(const Ajustes());
      for (final r in calibracao.resultados!) {
        expect(r.regra, isNotNull, reason: r.sinal.nome);
        expect(r.confundeCom, isEmpty);
        expect(r.regra!.limiar, greaterThan(r.repouso));
        expect(r.regra!.limiar, lessThan(r.expressao));
        expect(r.regra!.soltura, greaterThan(r.repouso));
      }
      expect(ajustes.regras[Sinal.sim]!.limiar, closeTo(0.1875, 0.01));
      expect(Ajustes.deJson(ajustes.paraJson()).paraJson(), ajustes.paraJson());
    });

    test('expressão igual ao repouso mantém a regra anterior', () {
      final calibracao = _calibrar(
        (sinal, _) => rosto(
          bico: sinal == Sinal.nao ? 0.7 : 0.1,
          boca: sinal == Sinal.talvez ? 0.5 : 0,
        ),
      );
      expect(calibracao.resultados!.first.regra, isNull);
      expect(
        calibracao.aplicarEm(const Ajustes()).regras[Sinal.sim],
        same(regrasIniciais[Sinal.sim]),
      );
    });

    test('avisa quando uma expressão também dispara outra', () {
      final calibracao = _calibrar(
        (sinal, _) => rosto(
          sobrancelhas: sinal == Sinal.sim || sinal == Sinal.talvez ? 0.8 : 0,
          bico: sinal == Sinal.nao ? 0.7 : 0.1,
          boca: sinal == Sinal.talvez ? 0.5 : 0,
        ),
      );
      expect(calibracao.resultados!.last.confundeCom, [Sinal.sim]);
    });

    test('perder o rosto recomeça só a etapa atual', () {
      final calibracao = Calibracao(regrasIniciais);
      var ms = 0;
      void passar(int total, LeituraFacial leitura) {
        for (final fim = ms + total; ms < fim; ms += 33) {
          calibracao.processar(leitura, Duration(milliseconds: ms));
        }
      }

      passar(6200, rosto());
      expect(calibracao.indice, 1);
      passar(4000, rosto());
      expect(calibracao.fase, FaseDaCalibracao.gravar);
      passar(100, semRosto);
      expect(calibracao.fase, FaseDaCalibracao.preparar);
      expect(calibracao.indice, 1);
    });
  });

  test('registro sai com data, vírgula decimal e tipo', () {
    final anotacao = Anotacao(
      momento: DateTime(2026, 12, 24, 9, 5, 7),
      tipo: TipoDeRegistro.sinal,
      sinal: Sinal.sim,
      regra: regrasIniciais[Sinal.sim]!,
      valor: 0.51234,
      emTeste: true,
    );
    expect(
      anotacao.comoFalsoPositivo().paraCsv(),
      '2026-12-24;09:05:07;falso positivo;SIM;Levantar as sobrancelhas;'
      '0,512;0,400;500;medição',
    );
    expect(
      anotacao.paraCsv().split(';'),
      hasLength(Anotacao.cabecalho.split(';').length),
    );
  });

  test('voz prefere o português do Brasil', () {
    Map<String, String> v(String l) => {'name': l, 'locale': l};
    expect(escolherVoz([v('en-US'), v('pt-PT'), v('pt_BR')])!['name'], 'pt_BR');
    expect(escolherVoz([v('en-US'), v('pt-PT')])!['name'], 'pt-PT');
    expect(escolherVoz([v('en-US')]), isNull);
  });
}
