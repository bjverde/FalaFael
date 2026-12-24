import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:camera_desktop/camera_desktop.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/widgets.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../nucleo/leitura_facial.dart';
import 'leitor_facial.dart';

/// Webcam (`camera_desktop`) ligada ao Face Landmarker do MediaPipe.
/// Tudo roda no próprio computador e nenhuma imagem é gravada.
class LeitorMediaPipe extends LeitorFacial {
  CameraController? _camera;
  FaceLandmarker? _reconhecedor;
  StreamSubscription<FaceLandmarkerResult>? _resultados;
  List<CameraDescription> _cameras = const [];
  int _indice = 0;
  bool _ocupado = false;
  bool _descartado = false;

  final Stopwatch _relogio = Stopwatch();
  int _ultimoCarimbo = -1;
  final List<int> _chegadas = [];

  EstadoLeitor _estado = EstadoLeitor.iniciando;
  String? _erro;
  LeituraFacial? _leitura;

  @override
  EstadoLeitor get estado => _estado;
  @override
  String? get mensagemDeErro => _erro;
  @override
  LeituraFacial? get leitura => _leitura;
  @override
  bool get temOutraCamera => _cameras.length > 1;

  @override
  double get leiturasPorSegundo {
    if (_chegadas.length < 2) return 0;
    final intervalo = _chegadas.last - _chegadas.first;
    return intervalo == 0 ? 0 : (_chegadas.length - 1) * 1000 / intervalo;
  }

  @override
  Future<void> iniciar() async {
    if (_ocupado || _descartado) return;
    _ocupado = true;
    _estado = EstadoLeitor.iniciando;
    _erro = null;
    _avisar();
    try {
      await _encerrar();
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        throw const _Falha(
          'Nenhuma câmera encontrada. Conecte a webcam e tente de novo.',
        );
      }
      if (_indice >= _cameras.length) _indice = 0;
      await _abrirReconhecedor();
      await _abrirCamera(_cameras[_indice]);
      _estado = EstadoLeitor.lendo;
    } catch (e) {
      await _encerrar();
      _estado = EstadoLeitor.erro;
      _erro = _explicar(e);
    } finally {
      _ocupado = false;
    }
    if (_descartado) {
      await _encerrar();
      return;
    }
    _avisar();
  }

  @override
  Future<void> trocarCamera() async {
    if (_ocupado || !temOutraCamera) return;
    _indice = (_indice + 1) % _cameras.length;
    await iniciar();
  }

  Future<void> _abrirReconhecedor() async {
    final reconhecedor = await FaceLandmarker.create(
      FaceLandmarkerOptions(
        model: VisionModels.faceLandmarker,
        runningMode: RunningMode.liveStream,
        numFaces: 1,
        outputFaceBlendshapes: true,
      ),
    );
    _reconhecedor = reconhecedor;
    _relogio
      ..reset()
      ..start();
    _ultimoCarimbo = -1;
    _chegadas.clear();
    _resultados = reconhecedor.results.listen(
      _aoReceberResultado,
      onError: _aoFalhar,
    );
  }

  Future<void> _abrirCamera(CameraDescription descricao) async {
    // O camera_desktop espelha os quadros por padrão desde a versão 3.0.0.
    // Espelhar trocaria os lados esquerdo e direito das expressões.
    final plataforma = CameraPlatform.instance;
    if (plataforma is CameraDesktopPlugin) {
      plataforma.setCameraSettings(
        descricao,
        const CameraDesktopSettings(mirror: false),
      );
    }
    final camera = CameraController(
      descricao,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.bgra8888,
    );
    _camera = camera;
    await camera.initialize();
    camera.addListener(_aoMudarCamera);
    await camera.startImageStream(_aoReceberQuadro);
  }

  void _aoReceberQuadro(CameraImage quadro) {
    final reconhecedor = _reconhecedor;
    if (reconhecedor == null || _estado == EstadoLeitor.erro) return;
    final plano = quadro.planes.first;
    final agora = _relogio.elapsedMilliseconds;
    // O MediaPipe exige carimbos de tempo sempre crescentes.
    _ultimoCarimbo = agora > _ultimoCarimbo ? agora : _ultimoCarimbo + 1;
    try {
      reconhecedor.detectAsync(
        VisionImage.fromPixels(
          pixels: Uint8List.sublistView(
            plano.bytes,
            0,
            plano.bytesPerRow * quadro.height,
          ),
          width: quadro.width,
          height: quadro.height,
          bytesPerRow: plano.bytesPerRow,
          format: VisionPixelFormat.bgra,
        ),
        timestampMilliseconds: _ultimoCarimbo,
      );
    } catch (e) {
      _aoFalhar(e);
    }
  }

  void _aoReceberResultado(FaceLandmarkerResult resultado) {
    final agora = _relogio.elapsedMilliseconds;
    _chegadas.add(agora);
    if (_chegadas.length > 30) _chegadas.removeAt(0);
    _leitura = converterResultado(
      resultado,
      Duration(
        milliseconds: agora - (resultado.timestampMilliseconds ?? agora),
      ),
    );
    _avisar();
  }

  void _aoMudarCamera() {
    final valor = _camera?.value;
    if (valor != null && valor.hasError) {
      _aoFalhar(_Falha('A câmera parou: ${valor.errorDescription}'));
    }
  }

  void _aoFalhar(Object erro) {
    if (_estado == EstadoLeitor.erro) return;
    _estado = EstadoLeitor.erro;
    _erro = _explicar(erro);
    _leitura = null;
    _avisar();
  }

  Future<void> _encerrar() async {
    final camera = _camera;
    final reconhecedor = _reconhecedor;
    final resultados = _resultados;
    _camera = null;
    _reconhecedor = null;
    _resultados = null;
    _leitura = null;
    camera?.removeListener(_aoMudarCamera);
    try {
      await camera?.dispose();
    } catch (_) {
      // A câmera pode já ter sido desconectada.
    }
    await resultados?.cancel();
    await reconhecedor?.dispose();
  }

  void _avisar() {
    if (!_descartado) notifyListeners();
  }

  @override
  Widget construirImagem(BuildContext context) {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return Transform.flip(flipX: true, child: CameraPreview(camera));
  }

  @override
  void dispose() {
    _descartado = true;
    if (!_ocupado) unawaited(_encerrar());
    super.dispose();
  }

  static String _explicar(Object erro) => switch (erro) {
    _Falha(:final mensagem) => mensagem,
    CameraException(:final code, :final description) =>
      'Não consegui abrir a câmera. Veja se outro programa está usando a '
          'webcam e se o Windows permite que aplicativos da área de trabalho '
          'acessem a câmera.\n\nDetalhe: $code ${description ?? ''}',
    _ => 'O reconhecimento facial falhou.\n\nDetalhe: $erro',
  };
}

/// Converte o resultado do MediaPipe para o formato do núcleo.
LeituraFacial converterResultado(
  FaceLandmarkerResult resultado,
  Duration latencia,
) {
  final rostos = resultado.faceBlendshapes;
  return LeituraFacial(
    rostoDetectado: rostos.isNotEmpty,
    valores: {
      if (rostos.isNotEmpty)
        for (final c in rostos.first)
          // `_neutral` não é uma expressão.
          if (c.categoryName case final nome? when nome != '_neutral')
            nome: c.score.clamp(0.0, 1.0),
    },
    latencia: latencia,
  );
}

class _Falha implements Exception {
  const _Falha(this.mensagem);
  final String mensagem;
}
