import 'package:falafael/nucleo/dicionario.dart';
import 'package:falafael/nucleo/palavras.dart';
import 'package:falafael/nucleo/palavras_iniciais.dart';
import 'package:falafael/nucleo/sessao.dart';
import 'package:falafael/nucleo/sinais.dart';
import 'package:falafael/nucleo/varredura.dart';
import 'package:flutter_test/flutter_test.dart';

class _Uso {
  _Uso() {
    sessao = Sessao(aoEmitir: efeitos.add);
  }

  late final Sessao sessao;
  final efeitos = <Efeito>[];
  Duration agora = Duration.zero;

  List<String> get falas => [
    for (final e in efeitos)
      if (e is Falar) e.texto,
  ];
  List<Som> get sons => [
    for (final e in efeitos)
      if (e is Tocar) e.som,
  ];

  void passar(Duration tempo, {bool rostoPerdido = false}) {
    const quadro = Duration(milliseconds: 50);
    for (final fim = agora + tempo; agora < fim;) {
      agora += quadro;
      sessao.tique(agora, rostoPerdido: rostoPerdido);
    }
  }

  void sinal(Sinal s) => sessao.sinal(s, agora);

  /// Espera a opção aparecer e a escolhe com o SIM.
  void escolher(String rotulo) {
    for (var i = 0; sessao.opcaoAtual.rotulo != rotulo; i++) {
      if (i > 2000) fail('A opção $rotulo não apareceu.');
      passar(const Duration(milliseconds: 50));
    }
    sinal(Sinal.sim);
  }
}

void main() {
  late _Uso uso;
  setUp(() => uso = _Uso());

  test('em espera, sinais são ignorados', () {
    uso.sinal(Sinal.sim);
    uso.passar(const Duration(seconds: 10));
    expect(uso.sessao.estado, EstadoDaSessao.espera);
    expect(uso.sessao.frase, '');
    expect(uso.efeitos, isEmpty);
  });

  test('segurar o SIM ativa; segurar o VOLTAR desativa', () {
    final s = uso.sessao;
    s.mantido(Sinal.sim, const Duration(milliseconds: 1900), uso.agora);
    s.mantido(Sinal.voltar, const Duration(seconds: 3), uso.agora);
    expect(s.ativa, isFalse);
    s.mantido(Sinal.sim, const Duration(seconds: 2), uso.agora);
    expect(s.ativa, isTrue);
    expect(uso.sons, [Som.ativar]);
    s.mantido(Sinal.sim, const Duration(seconds: 5), uso.agora);
    expect(s.ativa, isTrue);
    s.mantido(Sinal.voltar, const Duration(seconds: 2), uso.agora);
    expect(s.ativa, isFalse);
    expect(uso.sons, [Som.ativar, Som.desativar]);
  });

  test('sem uso, volta a dormir e guarda a frase', () {
    uso.sessao.ativar(uso.agora);
    uso.escolher('O');
    uso.passar(const Duration(seconds: 119));
    expect(uso.sessao.ativa, isTrue);
    uso.passar(const Duration(seconds: 2));
    expect(uso.sessao.estado, EstadoDaSessao.espera);
    uso.sessao.ativar(uso.agora);
    expect(uso.sessao.frase, 'O');
  });

  test('soletra, fala e mostra a frase', () {
    uso.sessao.ativar(uso.agora);
    for (final o in ['O', 'I', 'ESPAÇO', 'M', 'A', 'E', 'FALAR']) {
      uso.escolher(o);
    }
    expect(uso.sessao.estado, EstadoDaSessao.frase);
    expect(uso.sessao.frase, 'OI MAE');
    expect(uso.falas.last, 'oi mae');

    final antes = uso.falas.length;
    uso.passar(const Duration(seconds: 10));
    expect(uso.falas.length, antes, reason: 'a varredura fica parada');
    uso.sinal(Sinal.sim);
    expect(uso.falas.length, antes + 1);
    uso.sinal(Sinal.voltar);
    expect(uso.sessao.estado, EstadoDaSessao.soletrando);
    expect(uso.sessao.frase, 'OI MAE');
    uso.escolher('FALAR');
    uso.sinal(Sinal.nao);
    expect(uso.sessao.frase, '');
    expect(uso.sessao.estado, EstadoDaSessao.soletrando);
  });

  test('NÃO e APAGAR tiram a última letra; frase vazia não quebra', () {
    uso.sessao.ativar(uso.agora);
    uso.sinal(Sinal.nao);
    uso.escolher('E');
    uso.escolher('U');
    uso.sinal(Sinal.nao);
    expect(uso.sessao.frase, 'E');
    uso.escolher('APAGAR');
    expect(uso.sessao.frase, '');
  });

  group('frases prontas', () {
    setUp(() {
      uso.sessao
        ..frasesProntas = ['Estou com sede', 'Não']
        ..ativar(uso.agora);
    });

    test('são a primeira opção e falam sem soletrar', () {
      expect(uso.sessao.opcaoAtual.rotulo, 'FRASES');
      uso.sinal(Sinal.sim);
      expect(uso.sessao.foraDasLetras, isTrue);
      uso.escolher('NÃO');
      expect(uso.sessao.estado, EstadoDaSessao.frase);
      expect(uso.falas.last, 'não');
      uso.sinal(Sinal.nao);
      expect(uso.sessao.frase, '');
      expect(uso.sessao.opcaoAtual.rotulo, 'FRASES');
    });

    test('NÃO e VOLTAR saem da lista sem falar', () {
      uso.sinal(Sinal.sim);
      uso.sinal(Sinal.nao);
      expect(uso.sessao.foraDasLetras, isFalse);
      uso.escolher('FRASES');
      uso.escolher('VOLTAR');
      expect(uso.sessao.foraDasLetras, isFalse);
      expect(uso.sessao.estado, EstadoDaSessao.soletrando);
    });

    test('cada frase fica o dobro do tempo de uma letra', () {
      uso.sinal(Sinal.sim);
      uso.passar(const Duration(milliseconds: 4500));
      expect(uso.sessao.indice, 1);
      uso.passar(const Duration(milliseconds: 2900));
      expect(uso.sessao.indice, 1);
      uso.passar(const Duration(milliseconds: 100));
      expect(uso.sessao.indice, 2);
    });

    test('somem depois que a frase começa', () {
      uso.escolher('O');
      expect(uso.sessao.opcoes.where((o) => o.acao == Acao.frases), isEmpty);
    });
  });

  group('sugestões', () {
    test('completam a palavra, com acento, e o NÃO desfaz de uma vez', () {
      uso.sessao.ativar(uso.agora);
      for (final o in ['O', 'I', 'ESPAÇO', 'A', 'G']) {
        uso.escolher(o);
      }
      expect(uso.sessao.opcaoAtual.acao, Acao.palavra);
      uso.escolher('ÁGUA');
      expect(uso.sessao.frase, 'OI ÁGUA ');
      uso.sinal(Sinal.nao);
      expect(uso.sessao.frase, 'OI AG');
      uso.escolher('ÁGUA');
      uso.escolher('S');
      uso.sinal(Sinal.nao);
      uso.sinal(Sinal.nao);
      expect(uso.sessao.frase, 'OI ÁGUA');
    });

    test('podem ser desligadas', () {
      uso.sessao
        ..sugerirPalavras = false
        ..ativar(uso.agora);
      uso.escolher('A');
      uso.escolher('G');
      expect(uso.sessao.opcoes.where((o) => o.acao == Acao.palavra), isEmpty);
    });

    test('aprendem com as frases faladas', () {
      var avisos = 0;
      uso.sessao
        ..aoAprender = (() => avisos++)
        ..ativar(uso.agora);
      for (final o in ['A', 'G', 'O', 'FALAR']) {
        uso.escolher(o);
      }
      expect(avisos, 1);
      expect(uso.sessao.vocabulario.sugerir('ag').first, 'ago');
    });

    test('vocabulário ignora acento, conta a forma certa e tem limite', () {
      final v = Vocabulario()..aprender('voce voce CAFÉ x 123');
      expect(v.usos, {'você': 2, 'café': 1});
      expect(v.sugerir('VO').first, 'você');
      expect(v.sugerir('v'), isEmpty);
      expect(v.sugerir('zzz'), isEmpty);
      String nome(int i) => String.fromCharCodes([
        for (final n in [i ~/ 676, i ~/ 26 % 26, i % 26]) 97 + n,
      ]);
      for (var i = 0; i < 600; i++) {
        v.aprender('q${nome(i)}');
      }
      expect(v.usos, hasLength(Vocabulario.maximoAprendido));
      expect(v.usos['você'], 2, reason: 'as mais usadas ficam');
      v.esquecerTodas();
      expect(v.usos, isEmpty);
    });

    test('as letras mais prováveis vêm primeiro, e todas continuam lá', () {
      final v = Vocabulario(
        {},
        Dicionario({'água': 50, 'agora': 30, 'azul': 9}),
      );
      expect(v.letrasDepoisDe('a'), startsWith('GZAE'));
      expect(v.letrasDepoisDe('AG'), startsWith('UOA'));
      expect(v.letrasDepoisDe('ág'), startsWith('UOA'));
      expect(v.letrasDepoisDe('xx'), letrasPorFrequencia);
      expect(v.letrasDepoisDe('a').split('').toSet(), hasLength(26));
      for (var i = 0; i < 1000; i++) {
        v.aprender('azedo');
      }
      expect(v.letrasDepoisDe('a'), startsWith('ZG'), reason: 'aprende');
    });

    test('a ordem das letras pode ficar fixa', () {
      uso.sessao
        ..preverLetras = false
        ..ativar(uso.agora);
      uso.escolher('Q');
      expect(uso.sessao.opcoes.first.rotulo, 'A');
      uso.sessao.desativar();
      uso.sessao
        ..preverLetras = true
        ..ativar(uso.agora);
      expect(uso.sessao.opcoes.first.rotulo, 'U');
    });

    test('o dicionário lê o texto e acha a forma com acento', () {
      final d = Dicionario.deTexto('# nota\nesta 5\nestá 9\nruim x\n\nestou 7');
      expect(d.tamanho, 3);
      expect(d.formaCerta('esta'), 'esta');
      expect(Dicionario({'está': 9}).formaCerta('esta'), 'está');
      expect(d.formaCerta('est'), isNull);
      expect(d.comecamCom('est', maximo: 2), ['está', 'estou']);
      expect(d.pesoDe('est'), 21);
    });

    test('a lista inicial não tem palavra repetida nem maiúscula', () {
      expect(palavrasIniciais.toSet(), hasLength(palavrasIniciais.length));
      expect(
        palavrasIniciais.where((p) => p != p.toLowerCase() || p.contains(' ')),
        isEmpty,
      );
    });
  });

  test('VOLTAR apaga a última letra, mesmo depois de a varredura andar', () {
    final s = uso.sessao..ativar(uso.agora);
    expect(s.voltarApaga, isTrue);
    uso.sinal(Sinal.voltar);
    expect(s.frase, '', reason: 'sem nada escrito, só recomeça');
    uso
      ..escolher('O')
      ..escolher('I')
      ..passar(const Duration(seconds: 8))
      ..sinal(Sinal.voltar);
    expect(s.frase, 'O');
    expect(s.indice, 0);
    expect(s.ultimoApagou, isTrue);

    uso.escolher('MENU');
    expect(s.voltarApaga, isFalse);
    uso.sinal(Sinal.voltar);
    expect(s.foraDasLetras, isFalse);
    expect(s.ultimoApagou, isFalse);
    expect(s.frase, 'O');
  });

  test('segurar o VOLTAR desativa sem perder a letra nem a palavra', () {
    final s = uso.sessao..ativar(uso.agora);
    void segurar() {
      uso.sinal(Sinal.voltar);
      s.mantido(Sinal.voltar, const Duration(milliseconds: 600), uso.agora);
      s.mantido(Sinal.voltar, const Duration(seconds: 2), uso.agora);
      expect(s.ativa, isFalse);
      s.mantido(Sinal.voltar, Duration.zero, uso.agora);
      s.ativar(uso.agora);
    }

    uso
      ..escolher('A')
      ..escolher('G');
    segurar();
    expect(s.frase, 'AG');
    uso.escolher('ÁGUA');
    segurar();
    expect(s.frase, 'ÁGUA ');
    uso.sinal(Sinal.voltar);
    expect(s.frase, 'AG', reason: 'a palavra ainda se desfaz de uma vez');

    // Solto antes do tempo, o que foi apagado não volta.
    s.mantido(Sinal.voltar, Duration.zero, uso.agora);
    s.mantido(Sinal.voltar, const Duration(seconds: 2), uso.agora);
    expect(s.frase, 'AG');
  });

  test('FALAR fala na hora, também do menu, e repete depois', () {
    final s = uso.sessao..ativar(uso.agora);
    uso.sinal(Sinal.falar);
    expect(s.estado, EstadoDaSessao.soletrando, reason: 'nada escrito');
    var avisos = 0;
    s.aoAprender = () => avisos++;
    uso
      ..escolher('O')
      ..escolher('I')
      ..escolher('MENU')
      ..sinal(Sinal.falar);
    expect(s.estado, EstadoDaSessao.frase);
    expect(uso.falas.last, 'oi');
    expect(avisos, 1);
    final antes = uso.falas.length;
    uso.sinal(Sinal.falar);
    expect(uso.falas.length, antes + 1);
    uso.sinal(Sinal.voltar);
    expect(s.frase, 'OI');
    expect(s.foraDasLetras, isFalse);
  });

  test('vogais e consoantes: vogais primeiro, uma a uma ou no grupo', () {
    final s = uso.sessao
      ..preverLetras = false
      ..criterio = CriterioDasLetras.vogaisEConsoantes
      ..ativar(uso.agora);
    final letras = s.opcoes
        .where((o) => o.acao == Acao.letra)
        .map((o) => o.rotulo)
        .join();
    expect(letras, 'AEOIUSRNDMTCLPVGHQBFZJXKWY');
    s
      ..desativar()
      ..porGrupos = true
      ..ativar(uso.agora);
    expect(
      [
        for (final o in s.opcoes)
          if (o.acao == Acao.grupo) o.rotulo,
      ],
      ['A E O I U', 'S R N D M', 'T C L P V', 'G H Q B F', 'Z J X K W Y'],
    );

    // Com a previsão, a ordem muda, mas as vogais continuam juntas.
    s
      ..preverLetras = true
      ..desativar()
      ..ativar(uso.agora);
    uso
      ..escolher(s.opcoes.firstWhere((o) => o.acao == Acao.grupo).rotulo)
      ..escolher('A');
    final primeiro = s.opcoes.firstWhere((o) => o.acao == Acao.grupo).rotulo;
    expect(primeiro.split(' ').toSet(), {'A', 'E', 'I', 'O', 'U'});
  });

  test('NÃO volta uma opção e, na primeira, desfaz a escolha', () {
    uso.sessao.ativar(uso.agora);
    uso.escolher('E');
    uso.passar(const Duration(milliseconds: 4600));
    expect(uso.sessao.indice, 2);
    uso.sinal(Sinal.nao);
    expect(uso.sessao.indice, 1);
    expect(uso.falas.last, uso.sessao.opcaoAtual.pronuncia);
    uso.passar(const Duration(milliseconds: 2900));
    expect(uso.sessao.indice, 1, reason: 'dá tempo de escolher');
    uso.sinal(Sinal.nao);
    expect(uso.sessao.frase, 'E');
    expect(uso.sessao.naoDesfaz, isTrue);
    uso.sinal(Sinal.nao);
    expect(uso.sessao.frase, '');
  });

  group('grupos e atalho', () {
    test('escolhe o grupo e depois a letra', () {
      final s = uso.sessao
        ..preverLetras = false
        ..porGrupos = true;
      s.ativar(uso.agora);
      expect(s.opcaoAtual.acao, Acao.grupo);
      final grupo = s.opcaoAtual.rotulo;
      uso.sinal(Sinal.sim);
      expect(s.frase, '');
      expect(s.opcoes.map((o) => o.rotulo), [...grupo.split(' '), 'VOLTAR']);
      uso.escolher(grupo.split(' ')[1]);
      expect(s.frase, grupo.split(' ')[1]);
      expect(s.opcoes.map((o) => o.acao), contains(Acao.grupo));

      // O NÃO, na primeira letra, sai do grupo sem apagar.
      uso
        ..escolher(grupo)
        ..sinal(Sinal.nao);
      expect(s.foraDasLetras, isFalse);
      expect(s.frase, hasLength(1));
    });

    test('os grupos têm todas as letras, na mesma ordem', () {
      for (final total in [1, 5, 6, 11, 26]) {
        final letras = letrasPorFrequencia.substring(0, total);
        final grupos = gruposDe(letras);
        expect(grupos.join(), letras);
        expect(grupos.length == 1 || grupos.last.length > 1, isTrue);
      }
    });

    test('o atalho leva a cada destino sem mudar a frase', () {
      final s = uso.sessao;
      s.frasesProntas = ['ESTOU COM SEDE'];
      s.ativar(uso.agora);
      uso.escolher('O');

      uso.sinal(Sinal.atalho);
      expect(s.ultimoSinal, Sinal.sim);
      for (final (destino, acao) in [
        (DestinoDoAtalho.vogais, Acao.letra),
        (DestinoDoAtalho.falar, Acao.falar),
        (DestinoDoAtalho.frases, Acao.frasePronta),
        (DestinoDoAtalho.menu, Acao.pedirAjuda),
      ]) {
        s.atalho = destino;
        uso.sinal(Sinal.atalho);
        expect(s.opcaoAtual.acao, acao, reason: destino.nome);
        expect(s.frase, 'O');
      }

      s.atalho = DestinoDoAtalho.vogais;
      uso.sinal(Sinal.atalho);
      expect(
        s.opcoes.map((o) => o.rotulo),
        unorderedEquals(['A', 'E', 'I', 'O', 'U', 'VOLTAR']),
      );
      uso.escolher('I');
      expect(s.frase, 'OI');
      expect(s.foraDasLetras, isFalse);
    });

    test('o atalho para ESPAÇO separa as palavras sem o SIM', () {
      final s = uso.sessao..atalho = DestinoDoAtalho.espaco;
      s.ativar(uso.agora);
      uso.sinal(Sinal.atalho);
      expect(s.frase, '');
      uso
        ..escolher('O')
        ..passar(const Duration(seconds: 5))
        ..sinal(Sinal.atalho);
      expect(s.frase, 'O ');
      expect(s.indice, 0);
      uso.sinal(Sinal.atalho);
      expect(s.frase, 'O ');
      uso.sinal(Sinal.nao);
      expect(s.frase, 'O');

      // No menu, também volta às letras.
      uso
        ..escolher('MENU')
        ..sinal(Sinal.atalho);
      expect(s.frase, 'O ');
      expect(s.foraDasLetras, isFalse);
    });

    test('o atalho para FALAR, sem frase, vai ao começo', () {
      final s = uso.sessao..atalho = DestinoDoAtalho.falar;
      s.ativar(uso.agora);
      uso
        ..passar(const Duration(seconds: 8))
        ..sinal(Sinal.atalho);
      expect(s.indice, 0);
    });
  });

  test('o menu pede ajuda, desativa e volta sem mexer na frase', () {
    uso.sessao.ativar(uso.agora);
    uso.escolher('O');
    uso.escolher('MENU');
    expect(uso.sessao.foraDasLetras, isTrue);
    uso.sinal(Sinal.nao);
    expect(uso.sessao.foraDasLetras, isFalse);
    uso.escolher('MENU');
    uso.escolher('PEDIR AJUDA');
    expect(uso.sessao.estado, EstadoDaSessao.emergencia);
    uso.sessao.encerrarEmergencia(uso.agora);
    expect(uso.sessao.foraDasLetras, isFalse);
    uso.escolher('MENU');
    uso.escolher('DESATIVAR');
    expect(uso.sessao.estado, EstadoDaSessao.espera);
    expect(uso.sessao.frase, 'O');
  });

  test('cada opção dura um passo, e a primeira dura dois', () {
    uso.sessao.ativar(uso.agora);
    uso.passar(const Duration(milliseconds: 2900));
    expect(uso.sessao.indice, 0);
    uso.passar(const Duration(milliseconds: 100));
    expect(uso.sessao.indice, 1);
    uso.passar(const Duration(milliseconds: 1500));
    expect(uso.sessao.indice, 2);
  });

  test('rosto perdido segura a varredura', () {
    uso.sessao.ativar(uso.agora);
    uso.passar(const Duration(seconds: 20), rostoPerdido: true);
    expect(uso.sessao.indice, 0);
  });

  test('falar as letras pode ser desligado', () {
    uso.sessao.tempos = const TemposDaSessao(falarLetras: false);
    uso.sessao.ativar(uso.agora);
    uso.passar(const Duration(seconds: 10));
    expect(uso.falas, isEmpty);
  });

  test('emergência repete o pedido até parar e volta ao que era', () {
    uso.sessao.ativar(uso.agora);
    uso.escolher('A');
    uso.efeitos.clear();
    uso.sessao.pedirAjuda(uso.agora);
    uso.passar(const Duration(seconds: 200));
    expect(uso.sessao.estado, EstadoDaSessao.emergencia);
    expect(uso.falas.toSet(), {Sessao.pedidoDeAjuda});
    expect(uso.falas.length, greaterThan(40));
    uso.sessao.encerrarEmergencia(uso.agora);
    expect(uso.sessao.estado, EstadoDaSessao.soletrando);
    expect(uso.sessao.frase, 'A');
  });

  test('a varredura tem todas as letras, sem repetir', () {
    expect(letrasPorFrequencia.split('').toSet(), hasLength(26));
    expect(opcoesPara('').where((o) => o.acao == Acao.letra), hasLength(26));
    expect(opcoesPara('OI ').where((o) => o.acao == Acao.espaco), isEmpty);
  });
}
