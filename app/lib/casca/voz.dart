import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Fala textos em voz alta.
abstract class Voz {
  /// Problema que a pessoa precisa conhecer, ou `null` se está tudo certo.
  String? get aviso;

  Future<void> preparar();

  /// Fala o texto, interrompendo o que estiver sendo falado.
  Future<void> falar(String texto);
}

/// A voz do próprio aparelho, que funciona sem internet.
class VozDoAparelho implements Voz {
  final _tts = FlutterTts();
  String? _aviso;
  bool _disponivel = false;
  bool _falando = false;
  bool _ocupada = false;
  String? _proximo;

  @override
  String? get aviso => _aviso;

  @override
  Future<void> preparar() async {
    try {
      _tts.setCompletionHandler(() => _falando = false);
      final vozes = [
        for (final v in (await _tts.getVoices as List? ?? const []))
          if (v is Map) {'name': '${v['name']}', 'locale': '${v['locale']}'},
      ];
      final voz = escolherVoz(vozes);
      if (voz == null) {
        _aviso =
            'Não há voz em português neste aparelho. Instale uma nas '
            'configurações de voz do sistema.';
      } else {
        await _tts.setVoice(voz);
      }
      await _tts.setVolume(1);
      await _tts.setSpeechRate(0.5);
      _disponivel = true;
    } catch (e) {
      debugPrint('Voz indisponível: $e');
      _aviso = 'A voz não está disponível neste aparelho.';
    }
  }

  @override
  Future<void> falar(String texto) async {
    if (!_disponivel) return;
    // Só o pedido mais novo interessa: os que esperavam são descartados.
    _proximo = texto;
    if (_ocupada) return;
    _ocupada = true;
    try {
      while (_proximo != null) {
        final agora = _proximo!;
        _proximo = null;
        // No Windows, um pedido feito durante outra fala é ignorado.
        if (_falando) await _tts.stop();
        _falando = true;
        await _tts.speak(agora);
      }
    } catch (e) {
      debugPrint('Falha ao falar: $e');
      _aviso = 'A voz do aparelho falhou.';
    } finally {
      _ocupada = false;
    }
  }
}

/// Prefere o português do Brasil e aceita o de outros países.
Map<String, String>? escolherVoz(List<Map<String, String>> vozes) {
  String idioma(Map<String, String> v) =>
      (v['locale'] ?? '').toLowerCase().replaceAll('_', '-');
  for (final serve in [
    (String i) => i == 'pt-br',
    (String i) => i == 'pt' || i.startsWith('pt-'),
  ]) {
    for (final voz in vozes) {
      if (serve(idioma(voz))) return voz;
    }
  }
  return null;
}
