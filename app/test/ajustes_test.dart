import 'package:falafael/nucleo/sessao.dart';

import 'dart:convert';

import 'package:falafael/casca/voz.dart';
import 'package:falafael/nucleo/ajustes.dart';
import 'package:falafael/nucleo/calibracao.dart';
import 'package:falafael/nucleo/leitura_facial.dart';
import 'package:falafael/nucleo/registro.dart';
import 'package:falafael/nucleo/sinais.dart';
import 'package:falafael/nucleo/varredura.dart';
import 'package:falafael/nucleo/voz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

typedef _Rosto = LeituraFacial Function(Sinal? sinal, int ms);

Calibracao _calibrar(_Rosto fazer) {
  final calibracao = Calibracao(regrasIniciais);
  _continuar(calibracao, fazer);
  return calibracao;
}

void _continuar(Calibracao calibracao, _Rosto fazer) {
  for (var ms = 0; calibracao.fase != FaseDaCalibracao.fim; ms += 33) {
    if (ms > 200000) fail('A calibração não terminou.');
    final gravando = calibracao.fase == FaseDaCalibracao.gravar;
    calibracao.processar(
      fazer(gravando ? calibracao.sinal : null, ms),
      Duration(milliseconds: ms),
    );
  }
}

void main() {
  group('ajustes', () {
    test('voltam iguais depois de guardados', () {
      final ajustes = const Ajustes()
          .comTempos(
            passo: const Duration(milliseconds: 750),
            falarLetras: false,
          )
          .comExpressao(Sinal.nao, Expressao.fecharOlhos)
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
        regrasPadrao,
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

    test('quem vem da versão 2 mantém o TALVEZ calibrado e ganha o ESPAÇO', () {
      final novo = const Ajustes()
          .comLimiar(Sinal.voltar, 0.22)
          .comAtalho(DestinoDoAtalho.desligado);
      final json = novo.paraJson();
      expect(Ajustes.deJson(json).atalho, DestinoDoAtalho.desligado);
      final regras = json['regras'] as Map<String, dynamic>;
      regras['talvez'] = regras.remove('voltar');
      final lidos = Ajustes.deJson({...json, 'versao': 2});
      expect(lidos.regras[Sinal.voltar]!.limiar, closeTo(0.22, 0.001));
      expect(lidos.atalho, DestinoDoAtalho.espaco);
      expect(lidos.regras[Sinal.atalho]!.expressao, Expressao.sorrir);
      expect(lidos.nomeDo(Sinal.atalho), 'ESPAÇO');
    });

    test('uma expressão já usada é trocada com o outro comando', () {
      final antes = const Ajustes().comLimiar(Sinal.voltar, 0.22);
      final depois = antes.comExpressao(Sinal.falar, Expressao.abrirBoca);
      final falar = depois.regras[Sinal.falar]!;
      expect(falar.expressao, Expressao.abrirBoca);
      expect(falar.limiar, closeTo(0.22, 0.001), reason: 'segue a expressão');
      expect(depois.regras[Sinal.voltar]!.expressao, Expressao.franzirTesta);
      expect(depois.regras.keys, Sinal.values);
      final livre = depois.comExpressao(Sinal.sim, Expressao.fecharOlhos);
      expect(livre.regras[Sinal.sim]!.expressao, Expressao.fecharOlhos);
      expect(livre.quemUsa(Expressao.levantarSobrancelhas), isNull);
    });

    test('o FALAR pode ser desligado e continua assim depois de guardado', () {
      final sem = const Ajustes().comFalar(false);
      expect(sem.falarPorGesto, isFalse);
      expect(Ajustes.deJson(sem.paraJson()).falarPorGesto, isFalse);
      expect(sem.comFalar(true).regras.keys, Sinal.values);
      expect(Ajustes.deJson(const {}).falarPorGesto, isTrue);
    });

    test('o limiar respeita os limites e fica acima da soltura', () {
      for (final limiar in [-1.0, 0.1, 0.5, 2.0]) {
        final r = const Ajustes()
            .comLimiar(Sinal.sim, limiar)
            .regras[Sinal.sim]!;
        expect(r.limiar, inInclusiveRange(0.03, 0.95));
        expect(r.soltura, lessThan(r.limiar));
      }
    });

    test('o atalho ganha uma expressão livre e volta depois de guardado', () {
      final ajustes = const Ajustes()
          .comAtalho(DestinoDoAtalho.desligado)
          .comRegra(
            Sinal.sim,
            regrasIniciais[Sinal.sim]!.copiar(expressao: Expressao.sorrir),
          )
          .comGrupos(true)
          .comCriterio(CriterioDasLetras.vogaisEConsoantes)
          .comAtalho(DestinoDoAtalho.vogais);
      expect(
        ajustes.regras.values.map((r) => r.expressao).toSet(),
        hasLength(5),
      );
      final lidos = Ajustes.deJson(
        jsonDecode(jsonEncode(ajustes.paraJson())) as Map<String, dynamic>,
      );
      expect(lidos.paraJson(), ajustes.paraJson());
      expect(lidos.porGrupos, isTrue);
      expect(lidos.criterio, CriterioDasLetras.vogaisEConsoantes);
      expect(lidos.atalho, DestinoDoAtalho.vogais);
      expect(
        lidos.comAtalho(DestinoDoAtalho.desligado).comFalar(false).regras.keys,
        regrasIniciais.keys,
      );
    });
  });

  group('calibração', () {
    test(
      'com todos os comandos, são seis etapas e a troca de expressão termina',
      () {
        final ajustes = const Ajustes().comAtalho(DestinoDoAtalho.menu);
        final calibracao = Calibracao(ajustes.regras);
        expect(calibracao.etapas, [null, ...Sinal.values]);
        for (var i = 0; i < 12; i++) {
          final sinal = Sinal.values[i % 5];
          calibracao.trocarExpressao(sinal);
          final emUso = calibracao.aplicarEm(ajustes).regras.values;
          expect(emUso.map((r) => r.expressao).toSet(), hasLength(5));
        }
      },
    );

    test('o limiar fica entre o repouso e a expressão da pessoa', () {
      final calibracao = _calibrar(
        (sinal, ms) => rosto(
          sobrancelhas: sinal == Sinal.sim ? 0.3 : 0.05,
          // Um movimento rápido por segundo não estraga o repouso.
          bico: sinal == Sinal.nao || ms % 1000 < 90 ? 0.7 : 0.1,
          boca: sinal == Sinal.voltar ? 0.5 : 0.01,
        ),
      );
      final ajustes = calibracao.aplicarEm(const Ajustes());
      for (final sinal in regrasIniciais.keys) {
        final r = calibracao.resultadoDe(sinal)!;
        expect(r.bom, isTrue, reason: sinal.nome);
        expect(r.movimentoFino, isFalse);
        expect(r.sugestao, isNull);
        expect(r.regra!.limiar, greaterThan(r.repouso));
        expect(r.regra!.limiar, lessThan(r.expressao));
        expect(r.regra!.soltura, greaterThan(r.repouso));
      }
      expect(ajustes.regras[Sinal.sim]!.limiar, closeTo(0.1875, 0.01));
      expect(Ajustes.deJson(ajustes.paraJson()).paraJson(), ajustes.paraJson());
    });

    test('movimento fino serve e é reconhecido depois', () {
      LeituraFacial fazer(Sinal? sinal, int ms) => rosto(
        sobrancelhas: sinal == Sinal.sim ? 0.09 : 0.01 + ms % 3 * 0.003,
        bico: sinal == Sinal.nao ? 0.7 : 0,
        boca: sinal == Sinal.voltar ? 0.5 : 0,
      );
      final calibracao = _calibrar(fazer);
      final r = calibracao.resultadoDe(Sinal.sim)!;
      expect(r.bom, isTrue);
      expect(r.movimentoFino, isTrue);
      final ajustes = Ajustes.deJson(
        calibracao.aplicarEm(const Ajustes()).paraJson(),
      );
      final detector = DetectorDeSinais(ajustes.regras);
      final vistos = [
        for (var ms = 0; ms < 6000; ms += 33)
          ?detector
              .processar(
                fazer(ms > 3000 ? Sinal.sim : null, ms),
                Duration(milliseconds: ms),
              )
              ?.sinal,
      ];
      expect(vistos, [Sinal.sim]);
    });

    test('tremor do rosto parado não passa por movimento fino', () {
      final calibracao = _calibrar(
        (sinal, ms) => rosto(
          sobrancelhas: sinal == Sinal.sim ? 0.27 : (ms ~/ 33 % 5) * 0.05,
          bico: sinal == Sinal.nao ? 0.7 : 0,
          boca: sinal == Sinal.voltar ? 0.5 : 0,
        ),
      );
      expect(calibracao.resultadoDe(Sinal.sim)!.regra, isNull);
    });

    test('expressão igual ao repouso mantém a regra anterior', () {
      final calibracao = _calibrar(
        (sinal, _) => rosto(
          bico: sinal == Sinal.nao ? 0.7 : 0.1,
          boca: sinal == Sinal.voltar ? 0.5 : 0,
        ),
      );
      final r = calibracao.resultadoDe(Sinal.sim)!;
      expect(r.regra, isNull);
      expect(r.sugestao, isNull);
      expect(
        calibracao.aplicarEm(const Ajustes()).regras[Sinal.sim],
        same(regrasIniciais[Sinal.sim]),
      );
    });

    test('sugere a expressão que mudou mais e a usa sem gravar de novo', () {
      final calibracao = _calibrar(
        (sinal, _) => rosto(
          testa: sinal == Sinal.sim ? 0.6 : 0.1,
          bico: sinal == Sinal.nao ? 0.7 : 0,
          boca: sinal == Sinal.voltar ? 0.5 : 0,
        ),
      );
      expect(
        calibracao.resultadoDe(Sinal.sim)!.sugestao,
        Expressao.franzirTesta,
      );
      calibracao.aceitarSugestao(Sinal.sim);
      expect(calibracao.fase, FaseDaCalibracao.fim);
      final r = calibracao.resultadoDe(Sinal.sim)!;
      expect(r.bom, isTrue);
      expect(r.regra!.expressao, Expressao.franzirTesta);
    });

    test('dois sinais nunca ficam com a mesma expressão', () {
      final calibracao = _calibrar((_, _) => rosto());
      for (var i = 0; i < 20; i++) {
        final sinal = Sinal.values[i % 3];
        calibracao.trocarExpressao(sinal);
        _continuar(calibracao, (_, _) => rosto(testa: 0.1));
        final usadas = {
          for (final s in regrasIniciais.keys)
            calibracao.resultadoDe(s)!.expressaoUsada,
        };
        expect(usadas, hasLength(3));
        // Se este não der certo, ele volta à expressão que tinha.
        for (final outro in regrasIniciais.keys) {
          if (outro == sinal) continue;
          expect(
            calibracao.resultadoDe(sinal)!.expressaoUsada,
            isNot(regrasIniciais[outro]!.expressao),
          );
        }
      }
    });

    test('avisa quando uma expressão também dispara outra', () {
      final calibracao = _calibrar(
        (sinal, _) => rosto(
          sobrancelhas: sinal == Sinal.sim || sinal == Sinal.voltar ? 0.8 : 0,
          bico: sinal == Sinal.nao ? 0.7 : 0.1,
          boca: sinal == Sinal.voltar ? 0.5 : 0,
        ),
      );
      expect(calibracao.resultadoDe(Sinal.voltar)!.confundeCom, [Sinal.sim]);
      expect(calibracao.resultadoDe(Sinal.sim)!.bom, isTrue);
    });

    test('refazer uma etapa mantém as outras e volta ao resumo', () {
      LeituraFacial fazer(Sinal? sinal, int _) => rosto(
        sobrancelhas: sinal == Sinal.sim ? 0.8 : 0,
        bico: sinal == Sinal.nao ? 0.7 : 0,
        boca: sinal == Sinal.voltar ? 0.5 : 0,
      );
      final calibracao = _calibrar(
        (s, ms) => fazer(s == Sinal.nao ? null : s, ms),
      );
      expect(calibracao.resultadoDe(Sinal.nao)!.bom, isFalse);
      calibracao.refazer(Sinal.nao);
      expect(calibracao.sinal, Sinal.nao);
      _continuar(calibracao, fazer);
      for (final s in regrasIniciais.keys) {
        expect(calibracao.resultadoDe(s)!.bom, isTrue, reason: s.nome);
      }
    });

    test('perder o rosto recomeça só a gravação atual', () {
      final calibracao = Calibracao(regrasIniciais);
      var ms = 0;
      void passar(int total, LeituraFacial leitura) {
        for (final fim = ms + total; ms < fim; ms += 33) {
          calibracao.processar(leitura, Duration(milliseconds: ms));
        }
      }

      passar(6200, rosto());
      expect(calibracao.fase, FaseDaCalibracao.conferir);
      passar(3100, rosto());
      expect(calibracao.indice, 1);
      passar(9500, rosto());
      expect(calibracao.gravadas, 1);
      expect(calibracao.fase, FaseDaCalibracao.gravar);
      passar(100, semRosto);
      expect(calibracao.fase, FaseDaCalibracao.preparar);
      expect((calibracao.indice, calibracao.gravadas), (1, 1));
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

  group('voz', () {
    Map<String, String> v(String l, {String? genero, String? rede}) => {
      'name': l,
      'locale': l,
      'gender': ?genero,
      'network_required': ?rede,
    };

    test('prefere o português do Brasil e ignora as que usam internet', () {
      List<String> nomes(List<Object?> lista) => [
        for (final v in lerVozes(lista)) v.nome,
      ];
      expect(nomes([v('en-US'), v('pt-PT'), v('pt_BR')]), ['pt_BR', 'pt-PT']);
      expect(nomes([v('pt-PT'), v('pt-BR', rede: '1')]), ['pt-PT']);
      expect(nomes([v('en-US'), 3]), isEmpty);
    });

    test('avisa quando falta voz masculina ou feminina', () {
      final maria = v('pt-BR', genero: 'female');
      final daniel = v('pt-BR', genero: 'male');
      expect(faltaVoz(lerVozes([maria])), contains('voz masculina em'));
      expect(faltaVoz(lerVozes([maria, daniel])), isNull);
      expect(faltaVoz(lerVozes([v('pt-BR')])), isNull);
    });

    test('ajustes respeitam os limites e voltam iguais', () {
      var voz = const AjustesDaVoz(nome: 'Microsoft Daniel');
      for (var i = 0; i < 20; i++) {
        voz = voz.copiar(volume: voz.volume - 0.1, tom: voz.tom + 0.1);
      }
      expect((voz.volume, voz.tom), (0.1, 1.5));
      final ajustes = const Ajustes().comVoz(voz).comSugestoes(false);
      final lidos = Ajustes.deJson(
        jsonDecode(jsonEncode(ajustes.paraJson())) as Map<String, dynamic>,
      );
      expect(lidos.voz.paraJson(), voz.paraJson());
      expect(AjustesDaVoz.deJson({'volume': 0, 'tom': 'x'}).volume, 1);
    });
  });
}
