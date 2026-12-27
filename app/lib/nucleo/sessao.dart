/// O comportamento do app: espera, soletração, frase pronta e emergência.
///
/// Recebe sinais e a passagem do tempo, sem saber de onde vêm. O que deve ser
/// ouvido sai por [Sessao.aoEmitir].
library;

import 'dart:math';

import 'palavras.dart';
import 'sinais.dart';
import 'varredura.dart';

enum EstadoDaSessao {
  /// As expressões são ignoradas, exceto o gesto de ativar.
  espera,

  /// A varredura das letras está rodando.
  soletrando,

  /// A frase foi falada e está em letras grandes na tela.
  frase,

  /// Chamando quem está por perto.
  emergencia,
}

enum Som { ativar, desativar, escolher, alarme }

/// Algo que a pessoa e quem está com ela devem ouvir.
sealed class Efeito {
  const Efeito();
}

class Falar extends Efeito {
  const Falar(this.texto, {this.alto = false});
  final String texto;

  /// No volume máximo, seja qual for o ajuste.
  final bool alto;
}

class Tocar extends Efeito {
  const Tocar(this.som);
  final Som som;
}

/// Pede uma tela que não faz parte da conversa.
class AbrirTela extends Efeito {
  const AbrirTela(this.tela);
  final TelaPedida tela;
}

/// Pede a varredura mais rápida ou mais devagar.
class MudarVelocidade extends Efeito {
  const MudarVelocidade({required this.maisRapido});
  final bool maisRapido;
}

enum TelaPedida { ajustes, calibracao, ajuda }

/// O que a varredura está percorrendo.
enum _Lista { letras, grupo, frases, menu }

/// O que o atalho faz: põe o espaço na frase ou leva a varredura a outro lugar.
enum DestinoDoAtalho {
  desligado('Desligado'),
  espaco('ESPAÇO'),
  vogais('Vogais'),
  falar('FALAR'),
  frases('FRASES'),
  menu('MENU');

  const DestinoDoAtalho(this.nome);
  final String nome;
}

class TemposDaSessao {
  const TemposDaSessao({
    this.passo = const Duration(milliseconds: 1500),
    this.ativar = const Duration(seconds: 2),
    this.dormir = const Duration(seconds: 120),
    this.falarLetras = true,
    this.ajudaPorGesto = true,
  });

  /// Tempo em cada opção da varredura.
  final Duration passo;

  /// Por quanto tempo segurar a expressão para ativar ou desativar.
  final Duration ativar;

  /// Tempo sem nenhum sinal até voltar à espera.
  final Duration dormir;

  /// Se a varredura fala cada opção em voz alta.
  final bool falarLetras;

  /// Se segurar o NÃO pede ajuda, também em espera.
  final bool ajudaPorGesto;
}

class Sessao {
  Sessao({
    required this.aoEmitir,
    Vocabulario? vocabulario,
    TemposDaSessao tempos = const TemposDaSessao(),
  }) : vocabulario = vocabulario ?? Vocabulario(),
       _tempos = tempos,
       _varredura = Varredura(passo: tempos.passo);

  static const pedidoDeAjuda = 'Preciso de ajuda!';
  static const intervaloDoAlarme = Duration(seconds: 4);

  /// Por quanto tempo segurar o NÃO para pedir ajuda.
  static const segurarParaAjuda = Duration(seconds: 3);

  final void Function(Efeito) aoEmitir;

  /// Chamado quando o vocabulário muda e precisa ser guardado.
  void Function()? aoAprender;
  final Varredura _varredura;
  Vocabulario vocabulario;
  bool sugerirPalavras = true;

  /// Se as letras mais prováveis vêm primeiro. Desligado, a ordem é sempre a
  /// mesma, para quem prefere decorá-la.
  bool preverLetras = true;

  /// Se primeiro se escolhe um grupo de letras e depois a letra.
  bool porGrupos = false;
  CriterioDasLetras criterio = CriterioDasLetras.maisProvaveis;
  DestinoDoAtalho atalho = DestinoDoAtalho.desligado;

  /// Letras do grupo aberto.
  String _grupo = '';

  List<String> _frasesProntas = const [];
  _Lista _lista = _Lista.letras;

  /// Expressão que já ativou, desativou ou chamou. Não vale de novo até a pessoa
  /// relaxar; sem isso, parar o alarme também ativaria o app.
  Sinal? _jaUsado;

  /// Como a frase estava antes da última palavra sugerida, para um engano ser
  /// desfeito de uma vez, e não letra por letra.
  String? _antesDaPalavra;

  /// A frase e [_antesDaPalavra] antes do último APAGAR feito com o rosto. Quem
  /// segura o movimento quer desativar o app, e não apagar.
  (String, String?)? _antesDeApagar;

  TemposDaSessao _tempos;

  EstadoDaSessao _estado = EstadoDaSessao.espera;
  EstadoDaSessao _antesDaEmergencia = EstadoDaSessao.espera;
  String _frase = '';
  Sinal? _ultimoSinal;
  Duration _ultimoUso = Duration.zero;
  Duration _ultimoAlarme = Duration.zero;

  EstadoDaSessao get estado => _estado;
  bool get ativa =>
      _estado == EstadoDaSessao.soletrando || _estado == EstadoDaSessao.frase;
  String get frase => _frase;
  Sinal? get ultimoSinal => _ultimoSinal;

  /// Se o último VOLTAR valeu como APAGAR.
  bool get ultimoApagou => _ultimoApagou;
  bool _ultimoApagou = false;

  /// Se o VOLTAR, agora, vale como APAGAR.
  bool get voltarApaga =>
      _estado == EstadoDaSessao.soletrando && !foraDasLetras;
  List<Opcao> get opcoes => _varredura.opcoes;
  int get indice => _varredura.indice;
  Opcao get opcaoAtual => _varredura.atual;

  /// Se a varredura está em um grupo, nas frases prontas ou no menu.
  bool get foraDasLetras => _lista != _Lista.letras;

  List<String> get frasesProntas => _frasesProntas;
  set frasesProntas(List<String> novas) {
    _frasesProntas = List.unmodifiable(novas);
    if (_lista == _Lista.frases) _lista = _Lista.letras;
  }

  TemposDaSessao get tempos => _tempos;
  set tempos(TemposDaSessao novos) {
    _tempos = novos;
    _varredura.passo = novos.passo;
  }

  /// A frase montada continua guardada enquanto o app dorme.
  void ativar(Duration agora) {
    if (_estado != EstadoDaSessao.espera) return;
    _estado = EstadoDaSessao.soletrando;
    _ultimoUso = agora;
    _ultimoSinal = null;
    aoEmitir(const Tocar(Som.ativar));
    _lista = _Lista.letras;
    _varredura.recomecar(_opcoes(), agora);
  }

  /// A frase de uma pessoa não fica para a outra.
  void trocarDePessoa(Vocabulario novo) {
    desativar();
    vocabulario = novo;
    _antesDaEmergencia = EstadoDaSessao.espera;
    _antesDaPalavra = null;
    _antesDeApagar = null;
    _frase = '';
  }

  void desativar() {
    if (!ativa) return;
    _estado = EstadoDaSessao.espera;
    aoEmitir(const Tocar(Som.desativar));
  }

  /// Um sinal reconhecido, vindo do rosto, do teclado ou de um botão.
  void sinal(Sinal sinal, Duration agora) {
    if (!ativa) return;
    // O teclado manda o atalho mesmo quando ele está desligado.
    if (sinal == Sinal.atalho && atalho == DestinoDoAtalho.desligado) return;
    _ultimoSinal = sinal;
    _ultimoApagou = sinal == Sinal.voltar && voltarApaga;
    _ultimoUso = agora;
    _antesDeApagar = _ultimoApagou ? (_frase, _antesDaPalavra) : null;
    if (_estado == EstadoDaSessao.frase) {
      switch (sinal) {
        case Sinal.sim:
          repetir(agora);
        case Sinal.nao:
          novaFrase(agora);
        case Sinal.voltar:
          continuarFrase(agora);
        case Sinal.falar:
          repetir(agora);
        case Sinal.atalho:
      }
      return;
    }
    switch (sinal) {
      case Sinal.sim:
        _escolher(agora);
      case Sinal.nao:
        _voltar(agora);
      case Sinal.voltar:
        apagar(agora);
      case Sinal.atalho:
        _saltar(agora);
      case Sinal.falar:
        falar(agora);
    }
  }

  /// Põe um espaço na frase, também de dentro de um grupo ou do menu.
  void espaco(Duration agora) {
    // Um espaço no começo ou repetido não serviria para nada.
    if (_estado != EstadoDaSessao.soletrando ||
        _frase.isEmpty ||
        _frase.endsWith(' ')) {
      return;
    }
    _ultimoUso = agora;
    _lista = _Lista.letras;
    _antesDaPalavra = null;
    _frase += ' ';
    aoEmitir(const Tocar(Som.escolher));
    _recomecar(agora);
  }

  /// Fala a frase e a mostra em letras grandes, também de dentro de um grupo ou
  /// do menu.
  void falar(Duration agora) {
    if (_estado != EstadoDaSessao.soletrando || _frase.trim().isEmpty) return;
    vocabulario.aprender(_frase);
    aoAprender?.call();
    _lista = _Lista.letras;
    _antesDaPalavra = null;
    _estado = EstadoDaSessao.frase;
    repetir(agora);
  }

  /// Só o espaço entra direto na frase, porque o APAGAR o desfaz. Nos outros
  /// destinos, quem escolhe continua sendo o SIM.
  void _saltar(Duration agora) {
    switch (atalho) {
      case DestinoDoAtalho.desligado:
        return;
      case DestinoDoAtalho.espaco:
        espaco(agora);
        return;
      case DestinoDoAtalho.vogais:
        _lista = _Lista.grupo;
        _grupo = vogaisDe(_ordemDasLetras);
      case DestinoDoAtalho.falar:
        _lista = _Lista.letras;
      case DestinoDoAtalho.frases:
        _lista = _frasesProntas.isEmpty ? _Lista.letras : _Lista.frases;
      case DestinoDoAtalho.menu:
        _lista = _Lista.menu;
    }
    final opcoes = _opcoes();
    final falar = atalho == DestinoDoAtalho.falar
        ? opcoes.indexWhere((o) => o.acao == Acao.falar)
        : 0;
    aoEmitir(const Tocar(Som.escolher));
    // Sem nada escrito, não há FALAR: volta ao começo.
    _varredura.recomecar(opcoes, agora, indice: max(0, falar));
    _falarOpcao();
  }

  /// Expressões mantidas por mais tempo. Chamar a cada leitura do rosto.
  void mantido(Sinal sinal, Duration tempo, Duration agora) {
    if (sinal == Sinal.voltar && tempo == Duration.zero) _antesDeApagar = null;
    if (sinal == _jaUsado) {
      if (tempo == Duration.zero) _jaUsado = null;
      return;
    }
    switch (sinal) {
      case Sinal.sim when tempo >= _tempos.ativar && !ativa:
        _jaUsado = sinal;
        _estado == EstadoDaSessao.emergencia
            ? encerrarEmergencia(agora)
            : ativar(agora);
      case Sinal.voltar when tempo >= _tempos.ativar && ativa:
        _jaUsado = sinal;
        if (_antesDeApagar case (final frase, final antesDaPalavra)) {
          _frase = frase;
          _antesDaPalavra = antesDaPalavra;
          _antesDeApagar = null;
        }
        desativar();
      case Sinal.nao
          when tempo >= segurarParaAjuda &&
              _tempos.ajudaPorGesto &&
              _estado != EstadoDaSessao.emergencia:
        _jaUsado = sinal;
        pedirAjuda(agora);
      default:
    }
  }

  /// Passagem do tempo. Com [rostoPerdido], a varredura para e espera.
  void tique(Duration agora, {bool rostoPerdido = false}) {
    if (_estado == EstadoDaSessao.emergencia) {
      if (agora - _ultimoAlarme >= intervaloDoAlarme) _chamar(agora);
      return;
    }
    if (!ativa) return;
    if (agora - _ultimoUso >= _tempos.dormir) {
      desativar();
      return;
    }
    if (_estado != EstadoDaSessao.soletrando) return;
    if (rostoPerdido) {
      _varredura.segurar(agora);
    } else if (_varredura.tique(agora)) {
      _falarOpcao();
    }
  }

  /// Se o NÃO, agora, desfaz a última escolha em vez de voltar uma opção.
  bool get naoDesfaz => _varredura.indice == 0;

  void _voltar(Duration agora) {
    if (naoDesfaz) {
      apagar(agora);
      return;
    }
    _varredura.voltar(agora);
    aoEmitir(const Tocar(Som.escolher));
    _falarOpcao();
  }

  void apagar(Duration agora) {
    if (_estado != EstadoDaSessao.soletrando) return;
    _ultimoUso = agora;
    if (foraDasLetras) {
      _lista = _Lista.letras;
      aoEmitir(const Tocar(Som.escolher));
    } else if (_frase.isNotEmpty) {
      _tirarUltima();
      aoEmitir(const Tocar(Som.escolher));
    }
    _recomecar(agora);
  }

  void repetir(Duration agora) {
    if (_estado != EstadoDaSessao.frase) return;
    _ultimoUso = agora;
    aoEmitir(Falar(_frase.trim().toLowerCase()));
  }

  void novaFrase(Duration agora) {
    if (_estado != EstadoDaSessao.frase) return;
    _frase = '';
    _antesDaPalavra = null;
    continuarFrase(agora);
  }

  void continuarFrase(Duration agora) {
    if (_estado != EstadoDaSessao.frase) return;
    _estado = EstadoDaSessao.soletrando;
    _ultimoUso = agora;
    _recomecar(agora);
  }

  void pedirAjuda(Duration agora) {
    if (_estado == EstadoDaSessao.emergencia) return;
    _antesDaEmergencia = _estado;
    _estado = EstadoDaSessao.emergencia;
    _chamar(agora);
  }

  void encerrarEmergencia(Duration agora) {
    if (_estado != EstadoDaSessao.emergencia) return;
    _estado = _antesDaEmergencia;
    _ultimoUso = agora;
    _varredura.segurar(agora);
  }

  void _escolher(Duration agora) {
    final opcao = _varredura.atual;
    aoEmitir(const Tocar(Som.escolher));
    final antesDaPalavra = _antesDaPalavra;
    _antesDaPalavra = null;
    switch (opcao.acao) {
      case Acao.letra:
        _lista = _Lista.letras;
        _frase += opcao.rotulo;
      case Acao.grupo:
        _antesDaPalavra = antesDaPalavra;
        _lista = _Lista.grupo;
        _grupo = opcao.rotulo.replaceAll(' ', '');
      case Acao.espaco:
        _frase += ' ';
      case Acao.apagar:
        _antesDaPalavra = antesDaPalavra;
        _tirarUltima();
      case Acao.palavra:
        _antesDaPalavra = _frase;
        final inicio = _frase.lastIndexOf(' ') + 1;
        _frase = '${_frase.substring(0, inicio)}${opcao.rotulo} ';
      case Acao.frases:
        _lista = _Lista.frases;
      case Acao.menu:
        _antesDaPalavra = antesDaPalavra;
        _lista = _Lista.menu;
      case Acao.voltar:
        _antesDaPalavra = antesDaPalavra;
        _lista = _Lista.letras;
      case Acao.pedirAjuda:
        _lista = _Lista.letras;
        _varredura.recomecar(_opcoes(), agora);
        pedirAjuda(agora);
        return;
      case Acao.maisRapido || Acao.maisDevagar:
        aoEmitir(MudarVelocidade(maisRapido: opcao.acao == Acao.maisRapido));
        // Fica na mesma opção, para a pessoa poder repetir.
        _varredura.segurar(agora);
        return;
      case Acao.calibrar:
        aoEmitir(const AbrirTela(TelaPedida.calibracao));
        return;
      case Acao.ajustes:
        aoEmitir(const AbrirTela(TelaPedida.ajustes));
        return;
      case Acao.manual:
        aoEmitir(const AbrirTela(TelaPedida.ajuda));
        return;
      case Acao.desativar:
        desativar();
        return;
      case Acao.frasePronta:
        _lista = _Lista.letras;
        _frase = opcao.rotulo;
        _estado = EstadoDaSessao.frase;
        repetir(agora);
        return;
      case Acao.falar:
        falar(agora);
        return;
    }
    _recomecar(agora);
  }

  void _tirarUltima() {
    _frase = _antesDaPalavra ?? _frase.substring(0, _frase.length - 1);
    _antesDaPalavra = null;
  }

  String get _ordemDasLetras => criterio.ordenar(
    preverLetras
        ? vocabulario.letrasDepoisDe(_frase.split(' ').last)
        : letrasPorFrequencia,
  );

  List<Opcao> _opcoes() => switch (_lista) {
    _Lista.grupo => opcoesDoGrupo(_grupo),
    _Lista.frases => opcoesDeFrases(_frasesProntas),
    _Lista.menu => opcoesDoMenu,
    _Lista.letras => opcoesPara(
      _frase,
      sugestoes: sugerirPalavras
          ? vocabulario.sugerir(_frase.split(' ').last)
          : const [],
      temFrasesProntas: _frasesProntas.isNotEmpty,
      ordemDasLetras: _ordemDasLetras,
      porGrupos: porGrupos,
    ),
  };

  void _recomecar(Duration agora) {
    _varredura.recomecar(_opcoes(), agora);
    _falarOpcao();
  }

  void _falarOpcao() {
    if (_tempos.falarLetras) aoEmitir(Falar(_varredura.atual.pronuncia));
  }

  void _chamar(Duration agora) {
    _ultimoAlarme = agora;
    aoEmitir(const Tocar(Som.alarme));
    aoEmitir(const Falar(pedidoDeAjuda, alto: true));
  }
}
