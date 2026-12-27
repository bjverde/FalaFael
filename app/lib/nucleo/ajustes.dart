/// Ajustes de uma pessoa, em um formato que pode ser guardado no aparelho.
library;

import 'leitura_facial.dart';
import 'sessao.dart';
import 'sinais.dart';
import 'varredura.dart';
import 'voz.dart';

const frasesIniciais = [
  'Sim',
  'Não',
  'Estou com sede',
  'Estou com fome',
  'Quero ir ao banheiro',
  'Estou com dor',
  'Me chama alguém',
  'Estou desconfortável',
];

class Ajustes {
  const Ajustes({
    this.tempos = const TemposDaSessao(),
    this.regras = regrasPadrao,
    this.frases = frasesIniciais,
    this.sugerirPalavras = true,
    this.preverLetras = true,
    this.porGrupos = false,
    this.criterio = CriterioDasLetras.maisProvaveis,
    this.atalho = DestinoDoAtalho.espaco,
    this.voz = const AjustesDaVoz(),
  });

  /// Lê o que [paraJson] gravou. O que faltar ou estiver fora dos limites volta
  /// ao valor inicial, para um arquivo estragado não impedir o uso do app.
  factory Ajustes.deJson(Map<String, dynamic> json) {
    const inicial = TemposDaSessao();
    final regrasLidas = json['regras'];
    final regras = <Sinal, RegraDeSinal>{};
    for (final sinal in regrasIniciais.keys) {
      // Até a versão 2, o VOLTAR era o TALVEZ.
      final lida = regrasLidas is Map
          ? regrasLidas[sinal.name] ??
                (sinal == Sinal.voltar ? regrasLidas['talvez'] : null)
          : null;
      regras[sinal] = _regraDeJson(lida, regrasIniciais[sinal]!);
    }
    // Até a versão 1, o NÃO inicial era fechar os olhos.
    if (json['versao'] == 1 &&
        regras[Sinal.nao]!.expressao == Expressao.fecharOlhos &&
        regras[Sinal.sim]!.expressao != Expressao.fazerBico &&
        regras[Sinal.voltar]!.expressao != Expressao.fazerBico) {
      regras[Sinal.nao] = regrasIniciais[Sinal.nao]!;
    }
    var atalho =
        DestinoDoAtalho.values.asNameMap()[json['atalho']] ??
        DestinoDoAtalho.espaco;
    // Até a versão 2, o atalho vinha desligado, e ninguém precisou escolher isso.
    final versao = json['versao'];
    if (atalho == DestinoDoAtalho.desligado && (versao is! int || versao < 3)) {
      atalho = DestinoDoAtalho.espaco;
    }
    if (atalho != DestinoDoAtalho.desligado) {
      final lida = regrasLidas is Map ? regrasLidas[Sinal.atalho.name] : null;
      regras[Sinal.atalho] = _regraDeJson(
        lida,
        _regraLivre(regraDoAtalho, regras),
      );
    }
    if (json['falarPorGesto'] != false) {
      final lida = regrasLidas is Map ? regrasLidas[Sinal.falar.name] : null;
      regras[Sinal.falar] = _regraDeJson(
        lida,
        _regraLivre(regraDoFalar, regras),
      );
    }
    final frases = json['frases'];
    final expressoes = {for (final r in regras.values) r.expressao};
    return Ajustes(
      tempos: TemposDaSessao(
        passo: _duracao(json['passo'], limitesDoPasso, inicial.passo),
        ativar: _duracao(json['ativar'], limitesDeAtivar, inicial.ativar),
        dormir: _duracao(json['dormir'], limitesDeDormir, inicial.dormir),
        falarLetras: json['falarLetras'] is bool
            ? json['falarLetras'] as bool
            : inicial.falarLetras,
        ajudaPorGesto: json['ajudaPorGesto'] is bool
            ? json['ajudaPorGesto'] as bool
            : inicial.ajudaPorGesto,
      ),
      // Dois sinais com a mesma expressão não teriam como ser separados.
      regras: expressoes.length == regras.length ? regras : regrasPadrao,
      frases: frases is List
          ? limparFrases(frases.whereType<String>())
          : frasesIniciais,
      sugerirPalavras:
          json['sugerirPalavras'] is! bool || json['sugerirPalavras'] as bool,
      preverLetras:
          json['preverLetras'] is! bool || json['preverLetras'] as bool,
      porGrupos: json['porGrupos'] == true,
      criterio:
          CriterioDasLetras.values.asNameMap()[json['criterio']] ??
          CriterioDasLetras.maisProvaveis,
      atalho: expressoes.length == regras.length
          ? atalho
          : DestinoDoAtalho.espaco,
      voz: AjustesDaVoz.deJson(json['voz']),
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
  static const limitesDoLimiar = (0.03, 0.95);

  final TemposDaSessao tempos;
  final Map<Sinal, RegraDeSinal> regras;

  /// Frases faladas sem soletrar, na ordem em que a varredura passa por elas.
  final List<String> frases;
  final bool sugerirPalavras;
  final bool preverLetras;

  /// Se primeiro se escolhe um grupo de letras e depois a letra.
  final bool porGrupos;

  /// Como as letras são ordenadas e, com isso, divididas em grupos.
  final CriterioDasLetras criterio;

  /// Para onde vai o quarto sinal. A regra dele só existe quando está ligado.
  final DestinoDoAtalho atalho;
  final AjustesDaVoz voz;

  /// O nome mostrado: o quarto sinal, quando põe o espaço, chama-se ESPAÇO.
  String nomeDo(Sinal sinal) =>
      sinal == Sinal.atalho && atalho == DestinoDoAtalho.espaco
      ? atalho.nome
      : sinal.nome;

  static const maximoDeFrases = 30;
  static const tamanhoDaFrase = 80;

  /// Tira as frases vazias e as repetidas e corta o que passar dos limites.
  static List<String> limparFrases(Iterable<String> frases) {
    final vistas = <String>{};
    return [
      for (final f in frases.map((f) => f.trim()))
        if (f.isNotEmpty &&
            f.length <= tamanhoDaFrase &&
            vistas.add(f.toLowerCase()))
          f,
    ].take(maximoDeFrases).toList();
  }

  Ajustes comFrases(Iterable<String> novas) => Ajustes(
    tempos: tempos,
    regras: regras,
    frases: limparFrases(novas),
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: atalho,
    voz: voz,
  );

  Ajustes comSugestoes(bool ligadas) => Ajustes(
    tempos: tempos,
    regras: regras,
    frases: frases,
    sugerirPalavras: ligadas,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: atalho,
    voz: voz,
  );

  Ajustes comPrevisao(bool ligada) => Ajustes(
    tempos: tempos,
    regras: regras,
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: ligada,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: atalho,
    voz: voz,
  );

  Ajustes comGrupos(bool ligados) => Ajustes(
    tempos: tempos,
    regras: regras,
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: ligados,
    criterio: criterio,
    atalho: atalho,
    voz: voz,
  );

  Ajustes comCriterio(CriterioDasLetras novo) => Ajustes(
    tempos: tempos,
    regras: regras,
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: novo,
    atalho: atalho,
    voz: voz,
  );

  Ajustes comAtalho(DestinoDoAtalho novo) => Ajustes(
    tempos: tempos,
    regras: _comOuSem(
      Sinal.atalho,
      regraDoAtalho,
      ligado: novo != DestinoDoAtalho.desligado,
    ),
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: novo,
    voz: voz,
  );

  /// Se o FALAR tem um movimento do rosto.
  bool get falarPorGesto => regras.containsKey(Sinal.falar);

  Ajustes comFalar(bool ligado) => Ajustes(
    tempos: tempos,
    regras: _comOuSem(Sinal.falar, regraDoFalar, ligado: ligado),
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: atalho,
    voz: voz,
  );

  /// Liga ou desliga um sinal opcional, sem mudar a ordem dos sinais.
  Map<Sinal, RegraDeSinal> _comOuSem(
    Sinal opcional,
    RegraDeSinal inicial, {
    required bool ligado,
  }) => {
    for (final s in Sinal.values)
      if (s != opcional)
        s: ?regras[s]
      else if (ligado)
        s: regras[s] ?? _regraLivre(inicial, regras),
  };

  /// A regra inicial de um sinal opcional, com uma expressão que os outros não
  /// usam. Fechar os olhos fica por último, porque piscar demais valeria como
  /// sinal.
  static RegraDeSinal _regraLivre(
    RegraDeSinal inicial,
    Map<Sinal, RegraDeSinal> regras,
  ) {
    final emUso = {for (final r in regras.values) r.expressao};
    return inicial.copiar(
      expressao: [
        inicial.expressao,
        ...Expressao.values.where((e) => e != Expressao.fecharOlhos),
        Expressao.fecharOlhos,
      ].firstWhere((e) => !emUso.contains(e)),
    );
  }

  Ajustes comVoz(AjustesDaVoz nova) => Ajustes(
    tempos: tempos,
    regras: regras,
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: atalho,
    voz: nova,
  );

  Ajustes comTempos({
    Duration? passo,
    Duration? ativar,
    Duration? dormir,
    bool? falarLetras,
    bool? ajudaPorGesto,
  }) => Ajustes(
    regras: regras,
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: atalho,
    voz: voz,
    tempos: TemposDaSessao(
      passo: passo ?? tempos.passo,
      ativar: ativar ?? tempos.ativar,
      dormir: dormir ?? tempos.dormir,
      falarLetras: falarLetras ?? tempos.falarLetras,
      ajudaPorGesto: ajudaPorGesto ?? tempos.ajudaPorGesto,
    ),
  );

  static const passoDaVelocidade = Duration(milliseconds: 250);

  Ajustes comVelocidade({required bool maisRapido}) {
    final novo = maisRapido
        ? tempos.passo - passoDaVelocidade
        : tempos.passo + passoDaVelocidade;
    final (menor, maior) = limitesDoPasso;
    return novo < menor || novo > maior ? this : comTempos(passo: novo);
  }

  /// Com o NÃO de fechar os olhos, dormir diante da câmera chamaria alguém.
  bool get podePedirAjudaPorGesto =>
      tempos.ajudaPorGesto &&
      regras[Sinal.nao]!.expressao != Expressao.fecharOlhos;

  Ajustes comRegra(Sinal sinal, RegraDeSinal regra) => Ajustes(
    tempos: tempos,
    regras: {...regras, sinal: regra},
    frases: frases,
    sugerirPalavras: sugerirPalavras,
    preverLetras: preverLetras,
    porGrupos: porGrupos,
    criterio: criterio,
    atalho: atalho,
    voz: voz,
  );

  /// Quanto o limiar muda de cada vez. Nos valores baixos, dos movimentos finos,
  /// um passo grande passaria do ponto.
  static double passoDoLimiar(double limiar) => limiar < 0.195 ? 0.01 : 0.05;

  /// Muda o limiar e leva a soltura junto, na mesma proporção.
  Ajustes comLimiar(Sinal sinal, double limiar) {
    final regra = regras[sinal]!;
    final novo = limiar.clamp(limitesDoLimiar.$1, limitesDoLimiar.$2);
    return comRegra(
      sinal,
      regra.copiar(limiar: novo, soltura: regra.soltura * novo / regra.limiar),
    );
  }

  /// Escolhe a expressão do sinal. Se outro sinal já a usa, os dois trocam entre
  /// si, com a força que cada expressão tinha. Uma expressão nova começa em um
  /// meio-termo.
  Ajustes comExpressao(Sinal sinal, Expressao nova) {
    final regra = regras[sinal]!;
    if (regra.expressao == nova) return this;
    final dono = quemUsa(nova);
    if (dono == null) {
      return comRegra(
        sinal,
        regra.copiar(expressao: nova, limiar: 0.4, soltura: 0.28),
      );
    }
    final outra = regras[dono]!;
    RegraDeSinal com(RegraDeSinal r, RegraDeSinal de) => r.copiar(
      expressao: de.expressao,
      limiar: de.limiar,
      soltura: de.soltura,
    );
    return comRegra(sinal, com(regra, outra)).comRegra(dono, com(outra, regra));
  }

  Sinal? quemUsa(Expressao expressao) =>
      regras.keys.where((s) => regras[s]!.expressao == expressao).firstOrNull;

  Map<String, dynamic> paraJson() => {
    'versao': 3,
    'passo': tempos.passo.inMilliseconds,
    'ativar': tempos.ativar.inMilliseconds,
    'dormir': tempos.dormir.inMilliseconds,
    'falarLetras': tempos.falarLetras,
    'ajudaPorGesto': tempos.ajudaPorGesto,
    'frases': frases,
    'sugerirPalavras': sugerirPalavras,
    'preverLetras': preverLetras,
    'porGrupos': porGrupos,
    'criterio': criterio.name,
    'atalho': atalho.name,
    'falarPorGesto': falarPorGesto,
    'voz': voz.paraJson(),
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
