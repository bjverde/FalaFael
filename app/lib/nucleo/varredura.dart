/// Opções percorridas pela varredura e a frase que vai sendo montada.
library;

/// O que acontece quando uma opção é escolhida.
enum Acao { letra, espaco, falar, apagar }

class Opcao {
  const Opcao(this.acao, this.rotulo, this.pronuncia);

  final Acao acao;

  /// Texto mostrado na tela.
  final String rotulo;

  /// Texto falado em voz alta.
  final String pronuncia;
}

/// Letras da mais para a menos frequente em português.
const letrasPorFrequencia = 'AEOSRINDMUTCLPVGHQBFZJXKWY';

const _espaco = Opcao(Acao.espaco, 'ESPAÇO', 'espaço');
const _falar = Opcao(Acao.falar, 'FALAR', 'falar');
const _apagar = Opcao(Acao.apagar, 'APAGAR', 'apagar');

/// As ações entram depois das letras mais comuns: perto o bastante para não
/// obrigar a esperar o alfabeto todo, sem atrasar a maioria das letras.
const _letrasAntesDasAcoes = 6;

List<Opcao> opcoesPara(String frase) {
  final letras = [
    for (final l in letrasPorFrequencia.split(''))
      Opcao(Acao.letra, l, l.toLowerCase()),
  ];
  if (frase.trim().isEmpty) return letras;
  return [
    ...letras.take(_letrasAntesDasAcoes),
    if (!frase.endsWith(' ')) _espaco,
    _falar,
    ...letras.skip(_letrasAntesDasAcoes),
    _apagar,
  ];
}

/// Percorre as opções, uma a cada [passo].
class Varredura {
  Varredura({required this.passo});

  /// Tempo em cada opção. A primeira fica o dobro, para dar tempo de relaxar o
  /// rosto depois de uma escolha.
  Duration passo;

  List<Opcao> _opcoes = opcoesPara('');
  int _indice = 0;
  Duration? _desde;

  List<Opcao> get opcoes => _opcoes;
  int get indice => _indice;
  Opcao get atual => _opcoes[_indice];

  void recomecar(String frase, Duration agora) {
    _opcoes = opcoesPara(frase);
    _indice = 0;
    _desde = agora;
  }

  /// Mantém a opção atual; a contagem dela recomeça em [agora].
  void segurar(Duration agora) => _desde = agora;

  /// Avança se já passou o tempo da opção atual. Devolve se avançou.
  bool tique(Duration agora) {
    final desde = _desde ??= agora;
    if (agora - desde < (_indice == 0 ? passo * 2 : passo)) return false;
    _indice = (_indice + 1) % _opcoes.length;
    _desde = agora;
    return true;
  }
}
