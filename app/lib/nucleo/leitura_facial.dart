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

/// Uma expressão candidata a sinal: a média de uma ou mais blendshapes.
class ExpressaoCandidata {
  const ExpressaoCandidata(this.sinal, this.descricao, this.blendshapes);

  final String sinal;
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

/// Vocabulário provisório da POC. "NÃO" tem duas opções para comparar.
const candidatas = [
  ExpressaoCandidata('SIM', 'Levantar as sobrancelhas', [
    'browInnerUp',
    'browOuterUpLeft',
    'browOuterUpRight',
  ]),
  ExpressaoCandidata('NÃO (opção 1)', 'Franzir a testa', [
    'browDownLeft',
    'browDownRight',
  ]),
  ExpressaoCandidata('NÃO (opção 2)', 'Fechar os olhos', [
    'eyeBlinkLeft',
    'eyeBlinkRight',
  ]),
  ExpressaoCandidata('TALVEZ', 'Abrir a boca', ['jawOpen']),
];

/// Guarda o maior valor visto de cada expressão, para ajudar a escolher
/// os limiares na próxima etapa.
class Picos {
  final Map<String, double> _porBlendshape = {};
  final Map<String, double> _porCandidata = {};

  void registrar(LeituraFacial leitura) {
    if (!leitura.rostoDetectado) return;
    leitura.valores.forEach((nome, v) => _guardar(_porBlendshape, nome, v));
    for (final c in candidatas) {
      _guardar(_porCandidata, c.sinal, c.valorEm(leitura.valores));
    }
  }

  double daBlendshape(String nome) => _porBlendshape[nome] ?? 0;
  double daCandidata(ExpressaoCandidata c) => _porCandidata[c.sinal] ?? 0;

  void zerar() {
    _porBlendshape.clear();
    _porCandidata.clear();
  }

  static void _guardar(Map<String, double> mapa, String nome, double valor) {
    if (valor > (mapa[nome] ?? 0)) mapa[nome] = valor;
  }
}
