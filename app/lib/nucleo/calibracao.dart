/// Calibração: grava o rosto em repouso e cada expressão algumas vezes, e
/// calcula os limiares da pessoa. Só guarda números.
library;

import 'dart:math';

import 'ajustes.dart';
import 'leitura_facial.dart';
import 'sinais.dart';

enum FaseDaCalibracao { preparar, gravar, fim }

/// Uma gravação. Sem [sinal], é a do rosto em repouso.
class EtapaDaCalibracao {
  const EtapaDaCalibracao(this.sinal, this.repeticao);

  final Sinal? sinal;
  final int repeticao;
}

class ResultadoDoSinal {
  const ResultadoDoSinal({
    required this.sinal,
    required this.repouso,
    required this.expressao,
    required this.regra,
    required this.confundeCom,
  });

  final Sinal sinal;

  /// Valor alto do rosto parado e valor típico da expressão, de 0 a 1.
  final double repouso;
  final double expressao;

  /// Regra nova, ou `null` se a expressão ficou parecida demais com o repouso.
  final RegraDeSinal? regra;

  /// Outros sinais que também dispararam durante esta expressão.
  final List<Sinal> confundeCom;
}

class Calibracao {
  Calibracao(this.regras);

  static const repeticoes = 3;
  static const tempoDePreparo = Duration(seconds: 3);
  static const tempoDeGravacao = Duration(seconds: 3);

  /// Diferença mínima entre a expressão e o repouso.
  static const separacaoMinima = 0.15;
  static const _minimoDeLeituras = 10;

  final Map<Sinal, RegraDeSinal> regras;

  static final etapas = [
    const EtapaDaCalibracao(null, 1),
    for (final sinal in Sinal.values)
      for (var i = 1; i <= repeticoes; i++) EtapaDaCalibracao(sinal, i),
  ];

  final _gravacoes = <List<Map<String, double>>>[];
  var _atual = <Map<String, double>>[];
  FaseDaCalibracao _fase = FaseDaCalibracao.preparar;
  Duration? _inicio;
  double _progresso = 0;
  List<ResultadoDoSinal>? _resultados;

  FaseDaCalibracao get fase => _fase;
  int get indice => min(_gravacoes.length, etapas.length - 1);
  EtapaDaCalibracao get etapa => etapas[indice];

  /// De 0 a 1, dentro da fase atual.
  double get progresso => _progresso;
  List<ResultadoDoSinal>? get resultados => _resultados;

  void processar(LeituraFacial leitura, Duration agora) {
    if (_fase == FaseDaCalibracao.fim) return;
    if (!leitura.rostoDetectado) {
      // Uma gravação pela metade não serve: a etapa recomeça.
      _comecar(FaseDaCalibracao.preparar, null);
      return;
    }
    final inicio = _inicio ??= agora;
    final gravando = _fase == FaseDaCalibracao.gravar;
    final total = gravando ? tempoDeGravacao : tempoDePreparo;
    if (gravando) _atual.add(leitura.valores);
    final passado = agora - inicio;
    _progresso = min(1, passado.inMilliseconds / total.inMilliseconds);
    if (passado < total) return;

    if (!gravando) {
      _comecar(FaseDaCalibracao.gravar, agora);
    } else if (_atual.length < _minimoDeLeituras) {
      _comecar(FaseDaCalibracao.preparar, agora);
    } else {
      _gravacoes.add(_atual);
      _comecar(FaseDaCalibracao.preparar, agora);
      if (_gravacoes.length == etapas.length) {
        _fase = FaseDaCalibracao.fim;
        _resultados = _calcular();
      }
    }
  }

  void _comecar(FaseDaCalibracao fase, Duration? agora) {
    _fase = fase;
    _inicio = agora;
    _progresso = 0;
    _atual = [];
  }

  /// Os ajustes com as regras calibradas. Um sinal que não deu certo mantém a
  /// regra que já tinha.
  Ajustes aplicarEm(Ajustes ajustes) {
    for (final r in _resultados ?? const <ResultadoDoSinal>[]) {
      if (r.regra case final regra?) ajustes = ajustes.comRegra(r.sinal, regra);
    }
    return ajustes;
  }

  List<ResultadoDoSinal> _calcular() {
    final repousos = <Sinal, double>{};
    final expressoes = <Sinal, double>{};
    final novas = <Sinal, RegraDeSinal>{};
    for (final sinal in Sinal.values) {
      final regra = regras[sinal]!;
      // O percentil 90 inclui o ruído do repouso, mas não uma piscada.
      final repouso = _percentil(_gravacoes.first, regra.expressao, 0.9);
      // A repetição mais fraca também precisa ser reconhecida.
      final expressao = [
        for (final g in _gravacoesDe(sinal))
          _percentil(g, regra.expressao, 0.5),
      ].reduce(min);
      final diferenca = expressao - repouso;
      repousos[sinal] = repouso;
      expressoes[sinal] = expressao;
      if (diferenca < separacaoMinima) continue;
      final limiar = (repouso + diferenca * 0.55).clamp(
        Ajustes.limitesDoLimiar.$1,
        Ajustes.limitesDoLimiar.$2,
      );
      novas[sinal] = regra.copiar(
        limiar: limiar,
        soltura: min(max(repouso + diferenca * 0.3, 0.02), limiar * 0.9),
      );
    }
    return [
      for (final sinal in Sinal.values)
        ResultadoDoSinal(
          sinal: sinal,
          repouso: repousos[sinal]!,
          expressao: expressoes[sinal]!,
          regra: novas[sinal],
          confundeCom: [
            for (final outro in Sinal.values)
              if (outro != sinal && _tambemDispara(sinal, novas[outro])) outro,
          ],
        ),
    ];
  }

  Iterable<List<Map<String, double>>> _gravacoesDe(Sinal sinal) sync* {
    for (var i = 0; i < etapas.length; i++) {
      if (etapas[i].sinal == sinal) yield _gravacoes[i];
    }
  }

  bool _tambemDispara(Sinal feito, RegraDeSinal? outra) =>
      outra != null &&
      _gravacoesDe(feito)
          .any((g) => _percentil(g, outra.expressao, 0.5) >= outra.limiar);

  static double _percentil(
    List<Map<String, double>> gravacao,
    Expressao expressao,
    double p,
  ) {
    final valores = [for (final v in gravacao) expressao.valorEm(v)]..sort();
    return valores[((valores.length - 1) * p).round()];
  }
}
