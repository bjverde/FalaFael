import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../nucleo/voz.dart';

/// Fala textos em voz alta.
abstract class Voz {
  /// Problema que a pessoa precisa conhecer, ou `null` se está tudo certo.
  String? get aviso;

  /// Vozes em português que funcionam sem internet.
  List<VozInstalada> get vozes;

  /// Vale a partir da próxima fala.
  set ajustes(AjustesDaVoz novos);

  Future<void> preparar();

  /// Fala o texto, interrompendo o que estiver sendo falado. Com [alto], ignora
  /// o volume escolhido e usa o máximo.
  Future<void> falar(String texto, {bool alto = false});
}

/// A voz do próprio aparelho, que funciona sem internet.
class VozDoAparelho implements Voz {
  final _tts = FlutterTts();
  String? _aviso;
  bool _disponivel = false;
  bool _falando = false;
  bool _ocupada = false;
  (String, bool)? _proximo;
  AjustesDaVoz _ajustes = const AjustesDaVoz();
  AjustesDaVoz? _aplicados;

  @override
  List<VozInstalada> vozes = const [];

  @override
  String? get aviso => _aviso;

  @override
  set ajustes(AjustesDaVoz novos) => _ajustes = novos;

  @override
  Future<void> preparar() async {
    try {
      _tts.setCompletionHandler(() => _falando = false);
      vozes = lerVozes(await _tts.getVoices as List? ?? const []);
      if (vozes.isEmpty) {
        _aviso =
            'Não há voz em português neste aparelho. Instale uma nas '
            'configurações de voz do sistema.';
      }
      _disponivel = true;
    } catch (e) {
      debugPrint('Voz indisponível: $e');
      _aviso = 'A voz não está disponível neste aparelho.';
    }
  }

  Future<void> _aplicar() async {
    final novos = _ajustes;
    if (identical(novos, _aplicados)) return;
    // A voz escolhida pode ter sido desinstalada.
    final voz =
        vozes.where((v) => v.nome == novos.nome).firstOrNull ??
        vozes.firstOrNull;
    if (voz != null) {
      await _tts.setVoice({'name': voz.nome, 'locale': voz.idioma});
    }
    await _tts.setPitch(novos.tom);
    // No pacote, 0,5 é a velocidade normal.
    await _tts.setSpeechRate(novos.velocidade / 2);
    _aplicados = novos;
  }

  @override
  Future<void> falar(String texto, {bool alto = false}) async {
    if (!_disponivel) return;
    // Só o pedido mais novo interessa: os que esperavam são descartados.
    _proximo = (texto, alto);
    if (_ocupada) return;
    _ocupada = true;
    try {
      while (_proximo != null) {
        final (agora, noMaximo) = _proximo!;
        _proximo = null;
        // No Windows, um pedido feito durante outra fala é ignorado.
        if (_falando) await _tts.stop();
        await _aplicar();
        await _tts.setVolume(noMaximo ? 1 : _ajustes.volume);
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

/// Lê a lista do pacote, sem as vozes que dependem de internet.
List<VozInstalada> lerVozes(List<Object?> lista) => vozesEmPortugues([
  for (final v in lista)
    if (v is Map && v['network_required'] != '1')
      VozInstalada(
        nome: '${v['name']}',
        idioma: '${v['locale']}',
        genero: switch (v['gender']) {
          'male' => GeneroDaVoz.masculina,
          'female' => GeneroDaVoz.feminina,
          _ => GeneroDaVoz.desconhecido,
        },
      ),
]);
