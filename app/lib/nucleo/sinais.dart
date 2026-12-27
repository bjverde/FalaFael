/// Reconhecimento dos sinais a partir das leituras do rosto.
///
/// A ideia de limiar, tempo de permanência e suavização é a mesma do Project
/// Gameface, do Google; o código foi escrito do zero.
library;

import 'dart:math';

import 'leitura_facial.dart';

enum Sinal {
  sim('SIM'),
  nao('NÃO'),

  /// Volta ao que era antes. Com o app ativo, vale como APAGAR.
  voltar('VOLTAR'),

  /// O quarto sinal. Começa como ESPAÇO; pode ser trocado ou desligado nos
  /// ajustes.
  atalho('ATALHO'),

  /// Fala a frase na hora. Pode ser desligado nos ajustes.
  falar('FALAR');

  const Sinal(this.nome);

  final String nome;
}

/// Quando uma expressão conta como sinal.
class RegraDeSinal {
  const RegraDeSinal({
    required this.expressao,
    required this.limiar,
    required this.soltura,
    required this.permanencia,
  });

  final Expressao expressao;

  /// Valor, de 0 a 1, a partir do qual a expressão começa a contar.
  final double limiar;

  /// Valor abaixo do qual o rosto é considerado relaxado de novo. Fica abaixo
  /// do limiar para que um tremor perto dele não repita o sinal.
  final double soltura;

  /// Tempo que a expressão precisa ser mantida.
  final Duration permanencia;

  RegraDeSinal copiar({
    Expressao? expressao,
    double? limiar,
    double? soltura,
    Duration? permanencia,
  }) => RegraDeSinal(
    expressao: expressao ?? this.expressao,
    limiar: limiar ?? this.limiar,
    soltura: soltura ?? this.soltura,
    permanencia: permanencia ?? this.permanencia,
  );
}

/// Valores de partida, antes da calibração. No primeiro teste com webcam (issue
/// #16), fechar os olhos ficou parecido demais com o rosto parado; franzir a
/// testa também é disparado por um sorriso. Por isso o NÃO é fazer bico.
const regrasIniciais = {
  Sinal.sim: RegraDeSinal(
    expressao: Expressao.levantarSobrancelhas,
    limiar: 0.4,
    soltura: 0.3,
    permanencia: Duration(milliseconds: 500),
  ),
  Sinal.nao: RegraDeSinal(
    expressao: Expressao.fazerBico,
    limiar: 0.5,
    soltura: 0.35,
    permanencia: Duration(milliseconds: 600),
  ),
  Sinal.voltar: RegraDeSinal(
    expressao: Expressao.abrirBoca,
    limiar: 0.4,
    soltura: 0.25,
    permanencia: Duration(milliseconds: 600),
  ),
};

/// Ponto de partida do atalho. Um sorriso sem querer só põe um espaço, que o
/// APAGAR tira, ou muda a varredura de lugar.
const regraDoAtalho = RegraDeSinal(
  expressao: Expressao.sorrir,
  limiar: 0.5,
  soltura: 0.35,
  permanencia: Duration(milliseconds: 600),
);

/// Ponto de partida do FALAR. Um sorriso também mexe a testa, então ele pede mais
/// força e mais tempo que os outros.
const regraDoFalar = RegraDeSinal(
  expressao: Expressao.franzirTesta,
  limiar: 0.6,
  soltura: 0.42,
  permanencia: Duration(milliseconds: 800),
);

/// Os sinais da configuração padrão.
const regrasPadrao = {
  ...regrasIniciais,
  Sinal.atalho: regraDoAtalho,
  Sinal.falar: regraDoFalar,
};

/// Um sinal reconhecido.
class EventoDeSinal {
  const EventoDeSinal(this.sinal, this.valor);

  final Sinal sinal;

  /// Valor suavizado da expressão no momento do disparo, de 0 a 1.
  final double valor;
}

/// Transforma leituras em sinais. Cada expressão mantida dispara uma vez só: é
/// preciso relaxar o rosto para repetir.
class DetectorDeSinais {
  DetectorDeSinais([Map<Sinal, RegraDeSinal> regras = regrasIniciais])
    : _regras = Map.of(regras);

  static const janelaDeSuavizacao = Duration(milliseconds: 150);

  /// Depois de um intervalo maior que este sem leituras, a contagem recomeça.
  static const intervaloMaximo = Duration(milliseconds: 500);

  Map<Sinal, RegraDeSinal> _regras;
  final _estados = {for (final s in Sinal.values) s: _EstadoDoSinal()};
  Duration? _ultimaLeitura;

  Map<Sinal, RegraDeSinal> get regras => _regras;

  set regras(Map<Sinal, RegraDeSinal> novas) {
    _regras = Map.of(novas);
    for (final estado in _estados.values) {
      estado.interromper();
    }
  }

  /// Valor suavizado do sinal na última leitura.
  double valor(Sinal sinal) => _estados[sinal]!.valor;

  /// Há quanto tempo a expressão está sendo mantida.
  Duration mantidoPor(Sinal sinal) {
    final inicio = _estados[sinal]!.inicio;
    final ultima = _ultimaLeitura;
    return inicio == null || ultima == null ? Duration.zero : ultima - inicio;
  }

  /// Interpreta uma leitura feita no instante [agora], que só pode crescer.
  EventoDeSinal? processar(LeituraFacial leitura, Duration agora) {
    final anterior = _ultimaLeitura;
    _ultimaLeitura = agora;
    final houvePausa = anterior != null && agora - anterior > intervaloMaximo;
    if (!leitura.rostoDetectado || houvePausa) {
      for (final estado in _estados.values) {
        estado.interromper();
      }
      if (!leitura.rostoDetectado) return null;
    }

    for (final MapEntry(key: sinal, value: regra) in _regras.entries) {
      _estados[sinal]!.atualizar(
        regra,
        regra.expressao.valorEm(leitura.valores),
        agora,
      );
    }

    // Com duas expressões ao mesmo tempo, vale a mais forte.
    Sinal? maisForte;
    for (final sinal in _regras.keys) {
      if (_estados[sinal]!.inicio == null) continue;
      if (maisForte == null || _forca(sinal) > _forca(maisForte)) {
        maisForte = sinal;
      }
    }
    if (maisForte == null) return null;
    final estado = _estados[maisForte]!;
    if (estado.disparado ||
        agora - estado.inicio! < _regras[maisForte]!.permanencia) {
      return null;
    }
    estado.disparado = true;
    return EventoDeSinal(maisForte, estado.valor);
  }

  /// Quanto a expressão passou do limiar, em relação ao máximo possível.
  double _forca(Sinal sinal) {
    final limiar = _regras[sinal]!.limiar;
    return (valor(sinal) - limiar) / max(1 - limiar, 0.01);
  }
}

class _EstadoDoSinal {
  final _amostras = <(Duration, double)>[];
  double valor = 0;
  Duration? inicio;
  bool disparado = false;

  void atualizar(RegraDeSinal regra, double bruto, Duration agora) {
    _amostras
      ..add((agora, bruto))
      ..removeWhere((a) => agora - a.$1 > DetectorDeSinais.janelaDeSuavizacao);
    valor = _amostras.fold(0.0, (s, a) => s + a.$2) / _amostras.length;
    if (valor >= regra.limiar) {
      inicio ??= agora;
    } else if (valor < regra.soltura) {
      inicio = null;
      disparado = false;
    } else if (!disparado) {
      // Entre a soltura e o limiar sem ter disparado: ainda não conta.
      inicio = null;
    }
  }

  /// Zera a contagem, mas ainda exige relaxar o rosto depois de um disparo.
  void interromper() {
    _amostras.clear();
    valor = 0;
    inicio = null;
  }
}
