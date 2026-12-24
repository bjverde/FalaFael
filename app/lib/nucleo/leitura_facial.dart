/// Núcleo: Dart puro, sem Flutter, câmera ou MediaPipe.
library;

/// O que foi lido do rosto em um quadro da câmera.
class LeituraFacial {
  const LeituraFacial({
    required this.rostoDetectado,
    required this.valores,
    required this.latencia,
  });

  final bool rostoDetectado;

  /// Pontuação de 0 a 1 de cada expressão, pelo nome dado pelo MediaPipe
  /// (ex.: `jawOpen`). Esquerda e direita são as da pessoa filmada.
  final Map<String, double> valores;

  /// Tempo entre a chegada do quadro e o resultado.
  final Duration latencia;
}

/// Expressões que podem ser ligadas a um sinal. O valor de cada uma é a média
/// de uma ou mais blendshapes.
enum Expressao {
  levantarSobrancelhas('Levantar as sobrancelhas', [
    'browInnerUp',
    'browOuterUpLeft',
    'browOuterUpRight',
  ]),
  franzirTesta('Franzir a testa', ['browDownLeft', 'browDownRight']),
  fecharOlhos('Fechar os olhos', ['eyeBlinkLeft', 'eyeBlinkRight']),
  abrirBoca('Abrir a boca', ['jawOpen']),
  sorrir('Sorrir', ['mouthSmileLeft', 'mouthSmileRight']),
  fazerBico('Fazer bico', ['mouthPucker']);

  const Expressao(this.descricao, this.blendshapes);

  final String descricao;
  final List<String> blendshapes;

  double valorEm(Map<String, double> valores) {
    var soma = 0.0;
    for (final nome in blendshapes) {
      soma += valores[nome] ?? 0;
    }
    return soma / blendshapes.length;
  }
}

/// Guarda o maior valor visto de cada expressão, para ajudar a escolher
/// os limiares na próxima etapa.
class Picos {
  final Map<String, double> _porBlendshape = {};
  final Map<Expressao, double> _porExpressao = {};

  void registrar(LeituraFacial leitura) {
    if (!leitura.rostoDetectado) return;
    leitura.valores.forEach((nome, v) => _guardar(_porBlendshape, nome, v));
    for (final e in Expressao.values) {
      _guardar(_porExpressao, e, e.valorEm(leitura.valores));
    }
  }

  double daBlendshape(String nome) => _porBlendshape[nome] ?? 0;
  double daExpressao(Expressao e) => _porExpressao[e] ?? 0;

  void zerar() {
    _porBlendshape.clear();
    _porExpressao.clear();
  }

  static void _guardar<T>(Map<T, double> mapa, T chave, double valor) {
    if (valor > (mapa[chave] ?? 0)) mapa[chave] = valor;
  }
}
