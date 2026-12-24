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

  test('segurar o SIM ativa; segurar o TALVEZ desativa', () {
    final s = uso.sessao;
    s.mantido(Sinal.sim, const Duration(milliseconds: 1900), uso.agora);
    s.mantido(Sinal.talvez, const Duration(seconds: 3), uso.agora);
    expect(s.ativa, isFalse);
    s.mantido(Sinal.sim, const Duration(seconds: 2), uso.agora);
    expect(s.ativa, isTrue);
    expect(uso.sons, [Som.ativar]);
    s.mantido(Sinal.sim, const Duration(seconds: 5), uso.agora);
    expect(s.ativa, isTrue);
    s.mantido(Sinal.talvez, const Duration(seconds: 2), uso.agora);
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
    uso.sinal(Sinal.talvez);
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

  test('TALVEZ volta ao começo da varredura', () {
    uso.sessao.ativar(uso.agora);
    uso.passar(const Duration(seconds: 8));
    expect(uso.sessao.indice, greaterThan(2));
    uso.sinal(Sinal.talvez);
    expect(uso.sessao.indice, 0);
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
    expect(opcoesPara('').every((o) => o.acao == Acao.letra), isTrue);
    expect(opcoesPara('OI ').where((o) => o.acao == Acao.espaco), isEmpty);
  });
}
