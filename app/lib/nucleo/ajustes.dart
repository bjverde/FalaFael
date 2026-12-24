/// Ajustes de uma pessoa, em um formato que pode ser guardado no aparelho.
library;

import 'leitura_facial.dart';
import 'sessao.dart';
import 'sinais.dart';

class Ajustes {
  const Ajustes({
    this.tempos = const TemposDaSessao(),
    this.regras = regrasIniciais,
  });

  /// Lê o que [paraJson] gravou. O que faltar ou estiver fora dos limites volta
  /// ao valor inicial, para um arquivo estragado não impedir o uso do app.
  factory Ajustes.deJson(Map<String, dynamic> json) {
    const inicial = TemposDaSessao();
    final regrasLidas = json['regras'];
    final regras = <Sinal, RegraDeSinal>{};
    for (final sinal in Sinal.values) {
      final lida = regrasLidas is Map ? regrasLidas[sinal.name] : null;
      regras[sinal] = _regraDeJson(lida, regrasIniciais[sinal]!);
    }
    final expressoes = {for (final r in regras.values) r.expressao};
    return Ajustes(
      tempos: TemposDaSessao(
        passo: _duracao(json['passo'], limitesDoPasso, inicial.passo),
        ativar: _duracao(json['ativar'], limitesDeAtivar, inicial.ativar),
        dormir: _duracao(json['dormir'], limitesDeDormir, inicial.dormir),
        falarLetras: json['falarLetras'] is bool
            ? json['falarLetras'] as bool
            : inicial.falarLetras,
      ),
      // Dois sinais com a mesma expressão não teriam como ser separados.
      regras: expressoes.length == Sinal.values.length
          ? regras
          : regrasIniciais,
    );
  }

  static const limitesDoPasso = (
    Duration(milliseconds: 500),
    Duration(seconds: 5),
  );
  static const limitesDeAtivar = (Duration(seconds: 1), Duration(seconds: 5));
  static const limitesDeDormir = (
    Duration(seconds: 30),
    Duration(seconds: 600),
  );
  static const limitesDaPermanencia = (
    Duration(milliseconds: 200),
    Duration(seconds: 3),
  );
  static const limitesDoLimiar = (0.1, 0.95);

  final TemposDaSessao tempos;
  final Map<Sinal, RegraDeSinal> regras;

  Ajustes comTempos({
    Duration? passo,
    Duration? ativar,
    Duration? dormir,
    bool? falarLetras,
  }) => Ajustes(
    regras: regras,
    tempos: TemposDaSessao(
      passo: passo ?? tempos.passo,
      ativar: ativar ?? tempos.ativar,
      dormir: dormir ?? tempos.dormir,
      falarLetras: falarLetras ?? tempos.falarLetras,
    ),
  );

  Ajustes comRegra(Sinal sinal, RegraDeSinal regra) =>
      Ajustes(tempos: tempos, regras: {...regras, sinal: regra});

  /// Muda o limiar e leva a soltura junto, na mesma proporção.
  Ajustes comLimiar(Sinal sinal, double limiar) {
    final regra = regras[sinal]!;
    final novo = limiar.clamp(limitesDoLimiar.$1, limitesDoLimiar.$2);
    return comRegra(
      sinal,
      regra.copiar(limiar: novo, soltura: regra.soltura * novo / regra.limiar),
    );
  }

  /// Troca a expressão do sinal pela próxima que nenhum outro sinal usa. Os
  /// valores da anterior não servem para ela, então voltam a um meio-termo.
  Ajustes comProximaExpressao(Sinal sinal, {bool voltar = false}) {
    final emUso = {
      for (final MapEntry(:key, :value) in regras.entries)
        if (key != sinal) value.expressao,
    };
    const todas = Expressao.values;
    var i = regras[sinal]!.expressao.index;
    do {
      i = (i + (voltar ? -1 : 1)) % todas.length;
    } while (emUso.contains(todas[i]));
    return comRegra(
      sinal,
      regras[sinal]!.copiar(expressao: todas[i], limiar: 0.4, soltura: 0.28),
    );
  }

  Map<String, dynamic> paraJson() => {
    'versao': 1,
    'passo': tempos.passo.inMilliseconds,
    'ativar': tempos.ativar.inMilliseconds,
    'dormir': tempos.dormir.inMilliseconds,
    'falarLetras': tempos.falarLetras,
    'regras': {
      for (final MapEntry(:key, :value) in regras.entries)
        key.name: {
          'expressao': value.expressao.name,
          'limiar': value.limiar,
          'soltura': value.soltura,
          'permanencia': value.permanencia.inMilliseconds,
        },
    },
  };

  static RegraDeSinal _regraDeJson(Object? json, RegraDeSinal inicial) {
    if (json is! Map) return inicial;
    final expressao = Expressao.values.asNameMap()[json['expressao']];
    final limiar = json['limiar'];
    final soltura = json['soltura'];
    if (expressao == null ||
        limiar is! num ||
        soltura is! num ||
        limiar < limitesDoLimiar.$1 ||
        limiar > limitesDoLimiar.$2 ||
        soltura <= 0 ||
        soltura >= limiar) {
      return inicial;
    }
    return RegraDeSinal(
      expressao: expressao,
      limiar: limiar.toDouble(),
      soltura: soltura.toDouble(),
      permanencia: _duracao(
        json['permanencia'],
        limitesDaPermanencia,
        inicial.permanencia,
      ),
    );
  }

  static Duration _duracao(
    Object? ms,
    (Duration, Duration) limites,
    Duration inicial,
  ) {
    if (ms is! int) return inicial;
    final lida = Duration(milliseconds: ms);
    return lida < limites.$1 || lida > limites.$2 ? inicial : lida;
  }
}
