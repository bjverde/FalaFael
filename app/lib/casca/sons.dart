import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../nucleo/sessao.dart';

abstract class Sons {
  Future<void> tocar(Som som);
}

/// Avisos sonoros curtos, incluídos no app.
class SonsDoApp implements Sons {
  final _tocadores = <Som, AudioPlayer>{};

  @override
  Future<void> tocar(Som som) async {
    try {
      final tocador = _tocadores[som] ??= AudioPlayer();
      await tocador.stop();
      await tocador.play(AssetSource('sons/${som.name}.wav'));
    } catch (e) {
      debugPrint('Falha ao tocar ${som.name}: $e');
    }
  }
}
