import 'package:falafael/nucleo/leitura_facial.dart';
import 'package:flutter_test/flutter_test.dart';

LeituraFacial _leitura(Map<String, double> valores, {bool rosto = true}) =>
    LeituraFacial(
      rostoDetectado: rosto,
      valores: valores,
      latencia: Duration.zero,
    );

void main() {
  test('expressão usa a média das suas blendshapes', () {
    final sim = Expressao.levantarSobrancelhas;
    expect(
      sim.valorEm({
        'browInnerUp': 0.9,
        'browOuterUpLeft': 0.6,
        'browOuterUpRight': 0.3,
      }),
      closeTo(0.6, 1e-9),
    );
    expect(sim.valorEm(const {}), 0);
  });

  test('picos guardam o maior valor, ignoram rosto perdido e zeram', () {
    final picos = Picos()
      ..registrar(_leitura({'jawOpen': 0.7}))
      ..registrar(_leitura({'jawOpen': 0.2}))
      ..registrar(_leitura({'jawOpen': 1}, rosto: false));
    expect(picos.daBlendshape('jawOpen'), 0.7);
    expect(picos.daExpressao(Expressao.abrirBoca), 0.7);
    picos.zerar();
    expect(picos.daBlendshape('jawOpen'), 0);
  });
}
