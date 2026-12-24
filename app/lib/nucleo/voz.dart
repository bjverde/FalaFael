/// Escolhas da voz, sem depender de quem fala.
library;

enum GeneroDaVoz {
  feminina('feminina'),
  masculina('masculina'),
  desconhecido('');

  const GeneroDaVoz(this.nome);
  final String nome;
}

/// Uma voz instalada no aparelho.
class VozInstalada {
  const VozInstalada({
    required this.nome,
    required this.idioma,
    this.genero = GeneroDaVoz.desconhecido,
  });

  final String nome;

  /// Como o aparelho informa, ex.: `pt-BR` ou `pt_BR`.
  final String idioma;
  final GeneroDaVoz genero;

  String get _idioma => idioma.toLowerCase().replaceAll('_', '-');
  bool get doBrasil => _idioma == 'pt-br';
  bool get emPortugues => _idioma == 'pt' || _idioma.startsWith('pt-');
}

/// As vozes em português, primeiro as do Brasil.
List<VozInstalada> vozesEmPortugues(Iterable<VozInstalada> todas) => [
  ...todas.where((v) => v.doBrasil),
  ...todas.where((v) => v.emPortugues && !v.doBrasil),
];

/// O que falta para poder escolher entre voz masculina e feminina, ou `null`.
/// Quando o aparelho não informa o gênero das vozes, não dá para saber.
String? faltaVoz(List<VozInstalada> vozes) {
  final generos = {for (final v in vozes) v.genero};
  if (generos.contains(GeneroDaVoz.desconhecido)) return null;
  final faltam = [
    for (final g in [GeneroDaVoz.masculina, GeneroDaVoz.feminina])
      if (!generos.contains(g)) g.nome,
  ];
  if (faltam.isEmpty) return null;
  return 'Não há voz ${faltam.join(' nem ')} em português neste aparelho. '
      'Para instalar no Windows: Configurações > Hora e idioma > Fala > '
      'Gerenciar vozes. Depois, abra o FalaFael de novo.';
}

class AjustesDaVoz {
  const AjustesDaVoz({
    this.nome,
    this.tom = 1,
    this.velocidade = 1,
    this.volume = 1,
  });

  /// O que faltar ou estiver fora dos limites volta ao valor inicial.
  factory AjustesDaVoz.deJson(Object? json) {
    if (json is! Map) return const AjustesDaVoz();
    double numero(String chave, (double, double) limites) {
      final v = json[chave];
      return v is num && v >= limites.$1 && v <= limites.$2 ? v.toDouble() : 1;
    }

    return AjustesDaVoz(
      nome: json['nome'] is String ? json['nome'] as String : null,
      tom: numero('tom', limitesDoTom),
      velocidade: numero('velocidade', limitesDaVelocidade),
      volume: numero('volume', limitesDoVolume),
    );
  }

  static const limitesDoTom = (0.5, 1.5);
  static const limitesDaVelocidade = (0.5, 1.5);

  /// Sem chegar a zero, para o app não ficar mudo por engano.
  static const limitesDoVolume = (0.1, 1.0);

  /// `null` usa a primeira voz em português.
  final String? nome;

  /// 1 é o normal; abaixo fica mais grave ou mais lento.
  final double tom;
  final double velocidade;
  final double volume;

  AjustesDaVoz copiar({
    String? nome,
    double? tom,
    double? velocidade,
    double? volume,
  }) => AjustesDaVoz(
    nome: nome ?? this.nome,
    tom: _limitar(tom ?? this.tom, limitesDoTom),
    velocidade: _limitar(velocidade ?? this.velocidade, limitesDaVelocidade),
    volume: _limitar(volume ?? this.volume, limitesDoVolume),
  );

  /// Em passos de 0,1, sem acumular erro de arredondamento.
  static double _limitar(double v, (double, double) limites) =>
      (v.clamp(limites.$1, limites.$2) * 10).round() / 10;

  Map<String, dynamic> paraJson() => {
    'nome': nome,
    'tom': tom,
    'velocidade': velocidade,
    'volume': volume,
  };
}
