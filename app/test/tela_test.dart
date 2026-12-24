import 'package:falafael/casca/leitor_facial.dart';
import 'package:falafael/nucleo/leitura_facial.dart';
import 'package:falafael/tela/tela_painel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _LeitorFalso extends LeitorFacial {
  @override
  EstadoLeitor estado = EstadoLeitor.iniciando;
  @override
  String? mensagemDeErro;
  @override
  LeituraFacial? leitura;
  @override
  double leiturasPorSegundo = 30;
  @override
  bool temOutraCamera = false;
  int inicios = 0;

  @override
  Future<void> iniciar() async => inicios++;
  @override
  Future<void> trocarCamera() async {}
  @override
  Widget construirImagem(BuildContext context) => const SizedBox();

  void emitir(LeituraFacial? nova, [EstadoLeitor e = EstadoLeitor.lendo]) {
    estado = e;
    leitura = nova;
    notifyListeners();
  }
}

LeituraFacial _boca(double v, {bool rosto = true}) => LeituraFacial(
  rostoDetectado: rosto,
  valores: rosto ? {'jawOpen': v} : const {},
  latencia: const Duration(milliseconds: 20),
);

void main() {
  late _LeitorFalso leitor;

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    leitor = _LeitorFalso();
    await tester.pumpWidget(MaterialApp(home: TelaPainel(leitor: leitor)));
  }

  testWidgets('mostra valor atual, pico e rosto perdido', (tester) async {
    await abrir(tester);
    expect(find.text('Abrindo a câmera...'), findsOneWidget);

    leitor.emitir(_boca(0.8));
    await tester.pump();
    leitor.emitir(_boca(0.25));
    await tester.pump();
    expect(find.text('Rosto detectado'), findsOneWidget);
    expect(find.text('25'), findsWidgets);
    expect(find.text('Maior valor: 80'), findsOneWidget);

    leitor.emitir(_boca(0, rosto: false));
    await tester.pump();
    expect(find.text('Rosto perdido'), findsOneWidget);
    expect(find.text('Maior valor: 80'), findsOneWidget);

    await tester.tap(find.text('Zerar picos'));
    await tester.pump();
    expect(find.text('Maior valor: 80'), findsNothing);
  });

  testWidgets('erro mostra a causa e permite tentar de novo', (tester) async {
    await abrir(tester);
    leitor.mensagemDeErro = 'Nenhuma câmera encontrada.';
    leitor.emitir(null, EstadoLeitor.erro);
    await tester.pump();
    expect(find.text('Nenhuma câmera encontrada.'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));
    expect(leitor.inicios, 2);
  });
}
