import 'package:falafael/nucleo/leitura_facial.dart';
import 'package:falafael/nucleo/sinais.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rosto simulado, com uma leitura a cada 33 ms.
class _Rosto {
  final detector = DetectorDeSinais();
  int agora = 0;

  List<Sinal> fazer(
    int ms, {
    double sobrancelhas = 0,
    double olhos = 0,
    double boca = 0,
    bool visivel = true,
  }) {
    final sinais = <Sinal>[];
    for (final fim = agora + ms; agora < fim; agora += 33) {
      final evento = detector.processar(
        LeituraFacial(
          rostoDetectado: visivel,
          valores: {
            'browInnerUp': sobrancelhas,
            'browOuterUpLeft': sobrancelhas,
            'browOuterUpRight': sobrancelhas,
            'eyeBlinkLeft': olhos,
            'eyeBlinkRight': olhos,
            'jawOpen': boca,
          },
          latencia: Duration.zero,
        ),
        Duration(milliseconds: agora),
      );
      if (evento != null) sinais.add(evento.sinal);
    }
    return sinais;
  }
}

void main() {
  late _Rosto rosto;
  setUp(() => rosto = _Rosto()..fazer(500));

  test('expressão mantida dispara uma vez, e de novo após relaxar', () {
    expect(rosto.fazer(3000, sobrancelhas: 0.8), [Sinal.sim]);
    expect(rosto.fazer(500), isEmpty);
    expect(rosto.fazer(1000, sobrancelhas: 0.8), [Sinal.sim]);
  });

  test('expressão curta não dispara, nem piscadas naturais', () {
    expect(rosto.fazer(300, sobrancelhas: 0.8), isEmpty);
    rosto.fazer(500);
    for (var i = 0; i < 10; i++) {
      expect(rosto.fazer(200, olhos: 1), isEmpty);
      expect(rosto.fazer(300), isEmpty);
    }
  });

  test('oscilar entre a soltura e o limiar não repete o sinal', () {
    expect(rosto.fazer(1000, sobrancelhas: 0.8), [Sinal.sim]);
    for (var i = 0; i < 5; i++) {
      expect(rosto.fazer(400, sobrancelhas: 0.35), isEmpty);
      expect(rosto.fazer(1000, sobrancelhas: 0.8), isEmpty);
    }
  });

  test('perder o rosto zera a contagem e não repete o sinal', () {
    expect(rosto.fazer(400, sobrancelhas: 0.8), isEmpty);
    rosto.fazer(200, visivel: false);
    expect(rosto.fazer(400, sobrancelhas: 0.8), isEmpty);
    expect(rosto.fazer(400, sobrancelhas: 0.8), [Sinal.sim]);
    rosto.fazer(200, visivel: false);
    expect(rosto.fazer(1000, sobrancelhas: 0.8), isEmpty);
  });

  test('câmera travada não conta como expressão mantida', () {
    rosto.fazer(100, sobrancelhas: 0.8);
    rosto.agora += 5000;
    expect(rosto.fazer(100, sobrancelhas: 0.8), isEmpty);
  });

  test('com duas expressões, vale a mais forte', () {
    expect(rosto.fazer(1500, sobrancelhas: 0.5, boca: 0.9), [Sinal.talvez]);
  });

  test('mantidoPor mede a duração atual', () {
    rosto.fazer(2100, sobrancelhas: 0.8);
    expect(
      rosto.detector.mantidoPor(Sinal.sim).inMilliseconds,
      inInclusiveRange(1900, 2100),
    );
    rosto.fazer(500);
    expect(rosto.detector.mantidoPor(Sinal.sim), Duration.zero);
  });
}
