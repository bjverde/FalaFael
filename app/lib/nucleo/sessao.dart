/// O comportamento do app: espera, soletração, frase pronta e emergência.
///
/// Recebe sinais e a passagem do tempo, sem saber de onde vêm. O que deve ser
/// ouvido sai por [Sessao.aoEmitir].
library;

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
    TemposDaSessao tempos = const TemposDaSessao(),
  }) : _tempos = tempos,
       _varredura = Varredura(passo: tempos.passo);

  static const pedidoDeAjuda = 'Preciso de ajuda!';
  static const intervaloDoAlarme = Duration(seconds: 4);

  final void Function(Efeito) aoEmitir;
  final Varredura _varredura;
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
    _varredura.recomecar(_frase, agora);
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
    if (_frase.isNotEmpty) {
      _frase = _frase.substring(0, _frase.length - 1);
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
    switch (opcao.acao) {
      case Acao.letra:
        _frase += opcao.rotulo;
      case Acao.espaco:
        _frase += ' ';
      case Acao.apagar:
        _frase = _frase.substring(0, _frase.length - 1);
      case Acao.falar:
        _estado = EstadoDaSessao.frase;
        repetir(agora);
        return;
    }
    _recomecar(agora);
  }

  void _recomecar(Duration agora) {
    _varredura.recomecar(_frase, agora);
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
