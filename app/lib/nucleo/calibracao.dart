/// Calibração: uma etapa para o rosto neutro e uma para cada sinal, com o
/// resultado logo depois. Calcula os limiares da pessoa e só guarda números.
library;

import 'dart:math';

import 'ajustes.dart';
import 'leitura_facial.dart';
import 'sinais.dart';

enum FaseDaCalibracao {
  preparar,
  gravar,

  /// Mostra o resultado da etapa e espera antes de seguir sozinha.
  conferir,
  fim,
}

class ResultadoDoSinal {
  const ResultadoDoSinal({
    required this.sinal,
    required this.expressaoUsada,
    required this.repouso,
    required this.expressao,
    required this.regra,
    required this.confundeCom,
    required this.sugestao,
  });

  final Sinal sinal;
  final Expressao expressaoUsada;

  /// Valor alto do rosto parado e valor típico da expressão, de 0 a 1.
  final double repouso;
  final double expressao;

  /// Regra nova, ou `null` se a expressão ficou parecida demais com o repouso.
  final RegraDeSinal? regra;

  /// Outros sinais que também dispararam durante esta expressão.
  final List<Sinal> confundeCom;

  /// Expressão que mudou bem mais do que a usada, nos mesmos movimentos.
  final Expressao? sugestao;

  /// Funciona, mas com pouca folga entre o rosto parado e a expressão.
  bool get movimentoFino =>
      regra != null && expressao - repouso < Calibracao.separacaoFolgada;

  /// Se vale a pena alguém escolher antes de seguir.
  bool get pedeDecisao => !bom || sugestao != null;

  bool get bom => regra != null && confundeCom.isEmpty;
}

class Calibracao {
  Calibracao(Map<Sinal, RegraDeSinal> regras)
    : _anteriores = Map.of(regras),
      _regras = Map.of(regras),
      etapas = [null, ...regras.keys];

  /// `null` é o rosto neutro.
  final List<Sinal?> etapas;
  static const repeticoes = 3;
  static const tempoDePreparo = Duration(seconds: 3);
  static const tempoDeGravacao = Duration(seconds: 3);

  /// Tempo para ler o resultado. Um resultado ruim dá mais tempo para alguém
  /// escolher o que fazer, mas não prende quem está sozinho.
  static const tempoDeConferir = Duration(seconds: 3);
  static const tempoDeDecidir = Duration(seconds: 15);

  /// Diferença mínima entre a expressão e o repouso. Um movimento fino serve,
  /// desde que passe também da oscilação do rosto parado.
  static const separacaoMinima = 0.05;
  static const separacaoFolgada = 0.15;
  static const _minimoDeLeituras = 10;

  final Map<Sinal, RegraDeSinal> _anteriores;
  final Map<Sinal, RegraDeSinal> _regras;
  final _gravacoes = <Sinal?, List<List<Map<String, double>>>>{};
  final _resultados = <Sinal, ResultadoDoSinal>{};

  int _indice = 0;
  var _atual = <Map<String, double>>[];
  FaseDaCalibracao _fase = FaseDaCalibracao.preparar;
  Duration? _inicio;
  double _progresso = 0;

  FaseDaCalibracao get fase => _fase;
  int get indice => _indice;
  Sinal? get sinal => etapas[_indice];

  /// Expressão da etapa atual, ou `null` no rosto neutro.
  Expressao? get expressao => _regras[sinal]?.expressao;

  int get totalDeRepeticoes => sinal == null ? 1 : repeticoes;
  int get gravadas => _gravacoes[sinal]?.length ?? 0;

  /// De 0 a 1, dentro da fase atual.
  double get progresso => _progresso;

  /// Se a etapa já foi gravada por inteiro.
  bool concluida(Sinal? etapa) =>
      (_gravacoes[etapa]?.length ?? 0) == (etapa == null ? 1 : repeticoes);

  ResultadoDoSinal? resultadoDe(Sinal sinal) => _resultados[sinal];

  void processar(LeituraFacial leitura, Duration agora) {
    if (_fase == FaseDaCalibracao.fim) return;
    if (!leitura.rostoDetectado && _fase != FaseDaCalibracao.conferir) {
      // Uma gravação pela metade não serve: ela recomeça.
      _comecar(FaseDaCalibracao.preparar, null);
      return;
    }
    final inicio = _inicio ??= agora;
    final total = switch (_fase) {
      FaseDaCalibracao.gravar => tempoDeGravacao,
      FaseDaCalibracao.conferir =>
        (_resultados[sinal]?.pedeDecisao ?? false)
            ? tempoDeDecidir
            : tempoDeConferir,
      _ => tempoDePreparo,
    };
    if (_fase == FaseDaCalibracao.gravar) _atual.add(leitura.valores);
    final passado = agora - inicio;
    _progresso = min(1, passado.inMilliseconds / total.inMilliseconds);
    if (passado < total) return;

    switch (_fase) {
      case FaseDaCalibracao.preparar:
        _comecar(FaseDaCalibracao.gravar, agora);
      case FaseDaCalibracao.gravar when _atual.length < _minimoDeLeituras:
        _comecar(FaseDaCalibracao.preparar, agora);
      case FaseDaCalibracao.gravar:
        (_gravacoes[sinal] ??= []).add(_atual);
        if (concluida(sinal)) {
          _calcular();
          _comecar(FaseDaCalibracao.conferir, agora);
        } else {
          _comecar(FaseDaCalibracao.preparar, agora);
        }
      case FaseDaCalibracao.conferir:
        avancar();
      case FaseDaCalibracao.fim:
    }
  }

  void _comecar(FaseDaCalibracao fase, Duration? agora) {
    _fase = fase;
    _inicio = agora;
    _progresso = 0;
    _atual = [];
  }

  /// Segue para a próxima etapa que falta, ou para o resumo.
  void avancar() {
    final proxima = etapas.indexWhere((e) => !concluida(e));
    if (proxima < 0) {
      _comecar(FaseDaCalibracao.fim, null);
    } else {
      _indice = proxima;
      _comecar(FaseDaCalibracao.preparar, null);
    }
  }

  /// Grava de novo uma etapa. As outras gravações continuam valendo.
  void refazer(Sinal? etapa) {
    _indice = etapas.indexOf(etapa);
    _gravacoes.remove(etapa);
    _resultados.remove(etapa);
    _comecar(FaseDaCalibracao.preparar, null);
  }

  /// Troca a expressão do sinal pela próxima livre e grava de novo.
  void trocarExpressao(Sinal sinal) {
    const todas = Expressao.values;
    final livres = _livresPara(sinal);
    var i = _regras[sinal]!.expressao.index;
    do {
      i = (i + 1) % todas.length;
    } while (!livres.contains(todas[i]));
    _regras[sinal] = _regras[sinal]!.copiar(expressao: todas[i]);
    refazer(sinal);
  }

  /// Usa a expressão sugerida com o que já foi gravado.
  void aceitarSugestao(Sinal sinal) {
    final sugestao = _resultados[sinal]?.sugestao;
    if (sugestao == null) return;
    _regras[sinal] = _regras[sinal]!.copiar(expressao: sugestao);
    _calcular();
    if (_fase == FaseDaCalibracao.conferir) {
      _comecar(FaseDaCalibracao.conferir, null);
    }
  }

  /// Expressões que nenhum outro sinal usa, nem voltaria a usar se a calibração
  /// dele não desse certo.
  /// Com quatro sinais, pode não sobrar outra: a do próprio sinal vale sempre.
  Set<Expressao> _livresPara(Sinal sinal) {
    final dosOutros = {
      for (final outro in _regras.keys)
        if (outro != sinal) ...[
          _regras[outro]!.expressao,
          _anteriores[outro]!.expressao,
        ],
    };
    return {
      _regras[sinal]!.expressao,
      ...Expressao.values.toSet().difference(dosOutros),
    };
  }

  /// Os ajustes com as regras calibradas. Um sinal que não deu certo mantém a
  /// regra que já tinha.
  Ajustes aplicarEm(Ajustes ajustes) {
    for (final r in _resultados.values) {
      if (r.regra case final regra?) ajustes = ajustes.comRegra(r.sinal, regra);
    }
    return ajustes;
  }

  void _calcular() {
    if (!concluida(null)) return;
    final prontos = _regras.keys.where(concluida).toList();
    final novas = {
      for (final s in prontos) s: _regraPara(s, _regras[s]!.expressao),
    };
    _resultados
      ..clear()
      ..addAll({
        for (final s in prontos)
          s: ResultadoDoSinal(
            sinal: s,
            expressaoUsada: _regras[s]!.expressao,
            repouso: _repouso(_regras[s]!.expressao),
            expressao: _tipico(s, _regras[s]!.expressao),
            regra: novas[s],
            confundeCom: [
              for (final outro in prontos)
                if (outro != s && _tambemDispara(s, novas[outro])) outro,
            ],
            sugestao: _sugerir(s),
          ),
      });
  }

  // O percentil 90 inclui o ruído do repouso, mas não uma piscada.
  double _repouso(Expressao e) => _percentil(_gravacoes[null]!.first, e, 0.9);

  // A repetição mais fraca também precisa ser reconhecida.
  double _tipico(Sinal sinal, Expressao e) =>
      [for (final g in _gravacoes[sinal]!) _percentil(g, e, 0.5)].reduce(min);

  double _separacao(Sinal sinal, Expressao e) =>
      _tipico(sinal, e) - _repouso(e);

  RegraDeSinal? _regraPara(Sinal sinal, Expressao e) {
    final repouso = _repouso(e);
    final diferenca = _separacao(sinal, e);
    final ruido = repouso - _percentil(_gravacoes[null]!.first, e, 0.5);
    if (diferenca < max(separacaoMinima, 2 * ruido)) return null;
    final limiar = (repouso + diferenca * 0.55).clamp(
      Ajustes.limitesDoLimiar.$1,
      Ajustes.limitesDoLimiar.$2,
    );
    return _regras[sinal]!.copiar(
      expressao: e,
      limiar: limiar,
      soltura: min(max(repouso + diferenca * 0.3, 0.02), limiar * 0.9),
    );
  }

  /// Só sugere quando a expressão pedida não deu certo ou ficou sem folga.
  Expressao? _sugerir(Sinal sinal) {
    final usada = _regras[sinal]!.expressao;
    final atual = _separacao(sinal, usada);
    if (atual >= separacaoFolgada) return null;
    Expressao? melhor;
    var maior = max(separacaoFolgada, atual * 1.5);
    for (final e in _livresPara(sinal)) {
      final separacao = _separacao(sinal, e);
      if (e == usada || separacao < maior) continue;
      if (_regraPara(sinal, e) == null) continue;
      melhor = e;
      maior = separacao;
    }
    return melhor;
  }

  bool _tambemDispara(Sinal feito, RegraDeSinal? outra) =>
      outra != null &&
      _gravacoes[feito]!.any(
        (g) => _percentil(g, outra.expressao, 0.5) >= outra.limiar,
      );

  static double _percentil(
    List<Map<String, double>> gravacao,
    Expressao expressao,
    double p,
  ) {
    final valores = [for (final v in gravacao) expressao.valorEm(v)]..sort();
    return valores[((valores.length - 1) * p).round()];
  }
}
