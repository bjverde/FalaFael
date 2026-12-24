/// Opções percorridas pela varredura e a frase que vai sendo montada.
library;

/// O que acontece quando uma opção é escolhida.
enum Acao {
  letra,
  espaco,
  falar,
  apagar,

  /// Completa a palavra atual.
  palavra,

  /// Abre a lista de frases prontas.
  frases,

  /// Fala uma frase pronta.
  frasePronta,

  /// Volta da lista de frases para as letras.
  voltar,
}

class Opcao {
  const Opcao(this.acao, this.rotulo, this.pronuncia);

  final Acao acao;

  /// Texto mostrado na tela.
  final String rotulo;

  /// Texto falado em voz alta.
  final String pronuncia;

  /// Uma frase demora mais para ser falada e lida do que uma letra.
  int get passos => acao == Acao.frasePronta ? 2 : 1;
}

/// Letras da mais para a menos frequente em português.
const letrasPorFrequencia = 'AEOSRINDMUTCLPVGHQBFZJXKWY';

const _espaco = Opcao(Acao.espaco, 'ESPAÇO', 'espaço');
const _falar = Opcao(Acao.falar, 'FALAR', 'falar');
const _apagar = Opcao(Acao.apagar, 'APAGAR', 'apagar');
const _frases = Opcao(Acao.frases, 'FRASES', 'frases');
const _voltar = Opcao(Acao.voltar, 'VOLTAR', 'voltar');

/// As ações entram depois das letras mais comuns: perto o bastante para não
/// obrigar a esperar o alfabeto todo, sem atrasar a maioria das letras.
const _letrasAntesDasAcoes = 6;

/// As [sugestoes] vêm primeiro, porque uma palavra certa poupa muitas letras.
List<Opcao> opcoesPara(
  String frase, {
  List<String> sugestoes = const [],
  bool temFrasesProntas = false,
}) {
  final letras = [
    for (final l in letrasPorFrequencia.split(''))
      Opcao(Acao.letra, l, l.toLowerCase()),
  ];
  if (frase.trim().isEmpty) {
    return [if (temFrasesProntas) _frases, ...letras];
  }
  return [
    for (final s in sugestoes) Opcao(Acao.palavra, s.toUpperCase(), s),
    ...letras.take(_letrasAntesDasAcoes),
    if (!frase.endsWith(' ')) _espaco,
    _falar,
    ...letras.skip(_letrasAntesDasAcoes),
    _apagar,
  ];
}

List<Opcao> opcoesDeFrases(List<String> frases) => [
  for (final f in frases) Opcao(Acao.frasePronta, f.toUpperCase(), f),
  _voltar,
];

/// Percorre as opções, uma a cada [passo].
class Varredura {
  Varredura({required this.passo});

  /// Tempo em cada opção. A primeira fica um a mais, para dar tempo de relaxar o
  /// rosto depois de uma escolha.
  Duration passo;

  List<Opcao> _opcoes = opcoesPara('');
  int _indice = 0;
  Duration? _desde;

  List<Opcao> get opcoes => _opcoes;
  int get indice => _indice;
  Opcao get atual => _opcoes[_indice];

  void recomecar(List<Opcao> opcoes, Duration agora) {
    _opcoes = opcoes;
    _indice = 0;
    _desde = agora;
  }

  /// Mantém a opção atual; a contagem dela recomeça em [agora].
  void segurar(Duration agora) => _desde = agora;

  /// Avança se já passou o tempo da opção atual. Devolve se avançou.
  bool tique(Duration agora) {
    final desde = _desde ??= agora;
    final passos = _indice == 0 ? atual.passos + 1 : atual.passos;
    if (agora - desde < passo * passos) return false;
    _indice = (_indice + 1) % _opcoes.length;
    _desde = agora;
    return true;
  }
}
