/// Opções percorridas pela varredura e a frase que vai sendo montada.
library;

import 'dart:math';

/// O que acontece quando uma opção é escolhida.
enum Acao {
  letra,

  /// Abre um grupo de letras.
  grupo,
  espaco,
  falar,
  apagar,

  /// Completa a palavra atual.
  palavra,

  /// Abre a lista de frases prontas.
  frases,

  /// Fala uma frase pronta.
  frasePronta,

  /// Volta da lista de frases ou do menu para as letras.
  voltar,

  /// Abre o menu, com o que não faz parte da frase.
  menu,
  pedirAjuda,
  maisRapido,
  maisDevagar,
  calibrar,
  ajustes,
  manual,
  desativar,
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

/// Como as letras são ordenadas. Os grupos são feitos nessa mesma ordem.
enum CriterioDasLetras {
  maisProvaveis('Mais prováveis'),

  /// As cinco vogais formam o primeiro grupo; depois, só consoantes.
  vogaisEConsoantes('Vogais e consoantes');

  const CriterioDasLetras(this.nome);
  final String nome;

  /// Reordena as letras, que chegam das mais para as menos prováveis.
  String ordenar(String letras) => switch (this) {
    maisProvaveis => letras,
    vogaisEConsoantes => vogaisDe(letras) + letras.replaceAll(_vogais, ''),
  };
}

final _vogais = RegExp('[AEIOU]');

/// As vogais, na ordem em que aparecem em [letras].
String vogaisDe(String letras) =>
    _vogais.allMatches(letras).map((m) => m[0]).join();

const _espaco = Opcao(Acao.espaco, 'ESPAÇO', 'espaço');
const _falar = Opcao(Acao.falar, 'FALAR', 'falar');
const _apagar = Opcao(Acao.apagar, 'APAGAR', 'apagar');
const _frases = Opcao(Acao.frases, 'FRASES', 'frases');
const _voltar = Opcao(Acao.voltar, 'VOLTAR', 'voltar');
const _menu = Opcao(Acao.menu, 'MENU', 'menu');

const opcoesDoMenu = [
  Opcao(Acao.pedirAjuda, 'PEDIR AJUDA', 'pedir ajuda'),
  Opcao(Acao.maisDevagar, 'MAIS DEVAGAR', 'mais devagar'),
  Opcao(Acao.maisRapido, 'MAIS RÁPIDO', 'mais rápido'),
  Opcao(Acao.calibrar, 'CALIBRAR', 'calibrar'),
  Opcao(Acao.ajustes, 'AJUSTES', 'ajustes'),
  Opcao(Acao.manual, 'MANUAL', 'manual'),
  Opcao(Acao.desativar, 'DESATIVAR', 'desativar'),
  _voltar,
];

/// As ações entram depois das letras mais comuns: perto o bastante para não
/// obrigar a esperar o alfabeto todo, sem atrasar a maioria das letras.
const _letrasAntesDasAcoes = 6;
const _gruposAntesDasAcoes = 2;

const letrasPorGrupo = 5;

/// Divide as letras em grupos, sem mudar a ordem. A última, que sobraria
/// sozinha, fica no grupo anterior.
List<String> gruposDe(String letras) {
  final grupos = <String>[];
  for (var i = 0; i < letras.length; i += letrasPorGrupo) {
    grupos.add(letras.substring(i, min(i + letrasPorGrupo, letras.length)));
  }
  if (grupos.length > 1 && grupos.last.length == 1) {
    final ultima = grupos.removeLast();
    grupos.last += ultima;
  }
  return grupos;
}

Opcao _opcaoDaLetra(String l) => Opcao(Acao.letra, l, l.toLowerCase());

/// As letras de um grupo ou só as vogais.
List<Opcao> opcoesDoGrupo(String letras) => [
  ...letras.split('').map(_opcaoDaLetra),
  _voltar,
];

/// As [sugestoes] vêm primeiro, porque uma palavra certa poupa muitas letras.
/// [ordemDasLetras] tem as 26, na ordem do critério escolhido.
List<Opcao> opcoesPara(
  String frase, {
  List<String> sugestoes = const [],
  bool temFrasesProntas = false,
  String ordemDasLetras = letrasPorFrequencia,
  bool porGrupos = false,
}) {
  final letras = porGrupos
      ? [
          for (final g in gruposDe(ordemDasLetras))
            Opcao(
              Acao.grupo,
              g.split('').join(' '),
              g.toLowerCase().split('').join(', '),
            ),
        ]
      : ordemDasLetras.split('').map(_opcaoDaLetra).toList();
  final antes = porGrupos ? _gruposAntesDasAcoes : _letrasAntesDasAcoes;
  if (frase.trim().isEmpty) {
    return [
      if (temFrasesProntas) _frases,
      ...letras.take(antes),
      _menu,
      ...letras.skip(antes),
    ];
  }
  return [
    for (final s in sugestoes) Opcao(Acao.palavra, s.toUpperCase(), s),
    ...letras.take(antes),
    if (!frase.endsWith(' ')) _espaco,
    _falar,
    ...letras.skip(antes),
    _apagar,
    _menu,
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
  bool _voltou = false;
  Duration? _desde;

  List<Opcao> get opcoes => _opcoes;
  int get indice => _indice;
  Opcao get atual => _opcoes[_indice];

  /// Começa por [indice], que fica um passo a mais.
  void recomecar(List<Opcao> opcoes, Duration agora, {int indice = 0}) {
    _voltou = indice > 0;
    _opcoes = opcoes;
    _indice = indice;
    _desde = agora;
  }

  /// Volta uma opção, que fica um passo a mais para dar tempo de escolhê-la.
  void voltar(Duration agora) {
    _indice = (_indice - 1) % _opcoes.length;
    _voltou = true;
    _desde = agora;
  }

  /// Mantém a opção atual; a contagem dela recomeça em [agora].
  void segurar(Duration agora) => _desde = agora;

  /// Avança se já passou o tempo da opção atual. Devolve se avançou.
  bool tique(Duration agora) {
    final desde = _desde ??= agora;
    final passos = _indice == 0 || _voltou ? atual.passos + 1 : atual.passos;
    if (agora - desde < passo * passos) return false;
    _voltou = false;
    _indice = (_indice + 1) % _opcoes.length;
    _desde = agora;
    return true;
  }
}
