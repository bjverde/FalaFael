import 'dart:convert';

import 'package:falafael/nucleo/perfis.dart';
import 'package:falafael/nucleo/sinais.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

void main() {
  group('lista de perfis', () {
    test('inclui, usa, renomeia e apaga', () {
      var p = Perfis.iniciais.incluir('  Ana ');
      expect(p.lista.map((x) => x.nome), ['Pessoa 1', 'Ana']);
      expect(p.atual.nome, 'Pessoa 1');
      p = p.usar(1).renomear(1, 'Bia');
      expect(p.atual.nome, 'Bia');
      p = p.apagar(1);
      expect(p.atual.nome, 'Pessoa 1');
      expect(p.apagar(0).lista, hasLength(1));
    });

    test('recusa nome vazio ou repetido', () {
      const p = Perfis.iniciais;
      expect(p.incluir('  '), same(p));
      expect(p.incluir('pessoa 1'), same(p));
      expect(p.problemaDoNome('PESSOA 1', exceto: 0), isNull);
    });

    test('volta igual depois de guardada e aguenta dados estragados', () {
      final p = Perfis.iniciais.incluir('Ana').usar(1);
      final lido = Perfis.deJson(
        jsonDecode(jsonEncode(p.paraJson())) as Map<String, dynamic>,
      );
      expect(lido.paraJson(), p.paraJson());
      expect(Perfis.deJson({}).atual.nome, 'Pessoa 1');
      final semAtual = Perfis.deJson({
        'atual': 9,
        'perfis': [
          'x',
          {'id': 3, 'nome': 'Ana'},
        ],
      });
      expect(semAtual.atual.id, 3);
    });
  });

  test('cada pessoa tem os seus ajustes, frases e palavras', () async {
    final c = Conjunto();
    final controle = c.controlador;
    addTearDown(controle.dispose);
    await controle.iniciar();
    controle
      ..mudarAjustes(controle.ajustes.comFrases(['Da primeira']))
      ..agir((s, a) => s.ativar(a))
      ..agir((s, a) => s.vocabulario.aprender('CASTELO'));
    c.armazenamento.palavrasDe[0] = controle.sessao.vocabulario.usos;
    // FRASES e, depois, a primeira frase.
    controle
      ..agir((s, a) => s.sinal(Sinal.sim, a))
      ..agir((s, a) => s.sinal(Sinal.sim, a));
    expect(controle.sessao.frase, isNotEmpty);

    await controle.criarPerfil('Ana');
    expect(controle.perfis.atual.nome, 'Ana');
    expect(controle.ajustes.frases, isNot(contains('Da primeira')));
    expect(controle.sessao.vocabulario.usos, isEmpty);
    expect(controle.sessao.frase, isEmpty);
    expect(controle.sessao.ativa, isFalse);
    controle.mudarAjustes(controle.ajustes.comGrupos(true));

    await controle.usarPerfil(0);
    expect(controle.ajustes.frases, ['Da primeira']);
    expect(controle.ajustes.porGrupos, isFalse);
    expect(controle.sessao.vocabulario.usos, isNotEmpty);

    // Duas mudanças seguidas valem na ordem em que foram pedidas.
    final duas = [controle.usarPerfil(1), controle.apagarPerfil(1)];
    await Future.wait(duas);
    expect(controle.perfis.lista, hasLength(1));
    expect(controle.ajustes.frases, ['Da primeira']);
    expect(c.armazenamento.ajustesDe.keys, [0]);

    // O número volta a ser usado, mas sem os dados de quem saiu.
    c.armazenamento.palavrasDe[1] = {'segredo': 3};
    await controle.criarPerfil('Bia');
    expect(controle.ajustes.porGrupos, isFalse);
    expect(controle.sessao.vocabulario.usos, isEmpty);
    expect(c.armazenamento.perfis.atual.nome, 'Bia');
  });
}
