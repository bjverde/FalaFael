import 'package:flutter/widgets.dart';

import '../nucleo/leitura_facial.dart';

enum EstadoLeitor { iniciando, lendo, erro }

/// De onde vêm as leituras do rosto. A tela só conhece esta classe, então
/// trocar a câmera ou o reconhecedor não mexe nela.
abstract class LeitorFacial extends ChangeNotifier {
  EstadoLeitor get estado;
  String? get mensagemDeErro;
  LeituraFacial? get leitura;
  double get leiturasPorSegundo;
  bool get temOutraCamera;

  Future<void> iniciar();
  Future<void> trocarCamera();

  /// Imagem ao vivo, espelhada só para exibição.
  Widget construirImagem(BuildContext context);
}
