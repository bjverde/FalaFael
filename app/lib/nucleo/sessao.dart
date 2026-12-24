/// O comportamento do app: espera, soletração, frase pronta e emergência.
///
/// Recebe sinais e a passagem do tempo, sem saber de onde vêm. O que deve ser
/// ouvido sai por [Sessao.aoEmitir].
library;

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
  const Falar(this.texto);
  final String texto;
}

class Tocar extends Efeito {
  const Tocar(this.som);
  final Som som;
}

class TemposDaSessao {
  const TemposDaSessao({
    this.passo = const Duration(milliseconds: 1500),
    this.ativar = const Duration(seconds: 2),
    this.dormir = const Duration(seconds: 120),
    this.falarLetras = true,
  });

  /// Tempo em cada opção da varredura.
  final Duration passo;

  /// Por quanto tempo segurar a expressão para ativar ou desativar.
  final Duration ativar;

  /// Tempo sem nenhum sinal até voltar à espera.
  final Duration dormir;

  /// Se a varredura fala cada opção em voz alta.
  final bool falarLetras;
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

  final void Function(Efeito) aoEmitir;

  /// Chamado quando o vocabulário muda e precisa ser guardado.
  void Function()? aoAprender;
  final Varredura _varredura;
  Vocabulario vocabulario;
  bool sugerirPalavras = true;

  List<String> _frasesProntas = const [];
  bool _escolhendoFrase = false;

  /// Como a frase estava antes da última palavra sugerida, para um engano ser
  /// desfeito de uma vez, e não letra por letra.
  String? _antesDaPalavra;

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
  List<Opcao> get opcoes => _varredura.opcoes;
  int get indice => _varredura.indice;
  Opcao get opcaoAtual => _varredura.atual;

  /// Se a varredura está na lista de frases prontas.
  bool get escolhendoFrase => _escolhendoFrase;

  List<String> get frasesProntas => _frasesProntas;
  set frasesProntas(List<String> novas) {
    _frasesProntas = List.unmodifiable(novas);
    _escolhendoFrase = false;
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
    _escolhendoFrase = false;
    _varredura.recomecar(_opcoes(), agora);
  }

  void desativar() {
    if (!ativa) return;
    _estado = EstadoDaSessao.espera;
    aoEmitir(const Tocar(Som.desativar));
  }

  /// Um sinal reconhecido, vindo do rosto, do teclado ou de um botão.
  void sinal(Sinal sinal, Duration agora) {
    if (!ativa) return;
    _ultimoSinal = sinal;
    _ultimoUso = agora;
    if (_estado == EstadoDaSessao.frase) {
      switch (sinal) {
        case Sinal.sim:
          repetir(agora);
        case Sinal.nao:
          novaFrase(agora);
        case Sinal.talvez:
          continuarFrase(agora);
      }
      return;
    }
    switch (sinal) {
      case Sinal.sim:
        _escolher(agora);
      case Sinal.nao:
        apagar(agora);
      case Sinal.talvez:
        // Volta ao começo, para quem perdeu a letra não esperar a volta toda.
        _recomecar(agora);
    }
  }

  /// Expressões mantidas por mais tempo. Chamar a cada leitura do rosto.
  void mantido(Sinal sinal, Duration tempo, Duration agora) {
    if (tempo < _tempos.ativar) return;
    if (_estado == EstadoDaSessao.espera && sinal == Sinal.sim) {
      ativar(agora);
    } else if (ativa && sinal == Sinal.talvez) {
      desativar();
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

  void apagar(Duration agora) {
    if (_estado != EstadoDaSessao.soletrando) return;
    _ultimoUso = agora;
    if (_escolhendoFrase) {
      _escolhendoFrase = false;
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
        _frase += opcao.rotulo;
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
        _escolhendoFrase = true;
      case Acao.voltar:
        _escolhendoFrase = false;
      case Acao.frasePronta:
        _escolhendoFrase = false;
        _frase = opcao.rotulo;
        _estado = EstadoDaSessao.frase;
        repetir(agora);
        return;
      case Acao.falar:
        vocabulario.aprender(_frase);
        aoAprender?.call();
        _estado = EstadoDaSessao.frase;
        repetir(agora);
        return;
    }
    _recomecar(agora);
  }

  void _tirarUltima() {
    _frase = _antesDaPalavra ?? _frase.substring(0, _frase.length - 1);
    _antesDaPalavra = null;
  }

  List<Opcao> _opcoes() => _escolhendoFrase
      ? opcoesDeFrases(_frasesProntas)
      : opcoesPara(
          _frase,
          sugestoes: sugerirPalavras
              ? vocabulario.sugerir(_frase.split(' ').last)
              : const [],
          temFrasesProntas: _frasesProntas.isNotEmpty,
        );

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
    aoEmitir(const Falar(pedidoDeAjuda));
  }
}
