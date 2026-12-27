import 'dart:async';

import 'package:flutter/foundation.dart';

import '../nucleo/ajustes.dart';
import '../nucleo/leitura_facial.dart';
import '../nucleo/palavras.dart';
import '../nucleo/perfis.dart';
import '../nucleo/registro.dart';
import '../nucleo/sessao.dart';
import '../nucleo/sinais.dart';
import 'armazenamento.dart';
import 'leitor_facial.dart';
import 'sons.dart';
import 'voz.dart';

typedef TelaQueLe = void Function(LeituraFacial leitura, Duration agora);

/// Liga a câmera, a voz, os sons e o armazenamento às regras do núcleo.
class Controlador extends ChangeNotifier {
  Controlador({
    required this.leitor,
    required this.voz,
    required this.sons,
    required this.armazenamento,
  });

  final LeitorFacial leitor;
  final Voz voz;
  final Sons sons;
  final Armazenamento armazenamento;

  late final Sessao sessao = Sessao(aoEmitir: _emitir);
  final detector = DetectorDeSinais();
  final _relogio = Stopwatch()..start();
  Timer? _timer;
  Perfis _perfis = Perfis.iniciais;
  Ajustes _ajustes = const Ajustes();
  LeituraFacial? _ultimaLeitura;
  Object? _ultimaImagem;

  /// Telas de ajuste abertas. A de cima recebe as leituras e a sessão fica
  /// parada. Assim, um teste não ativa o app por baixo.
  final _outrasTelas = <TelaQueLe>[];

  /// Abre a tela que a pessoa escolheu no menu da varredura.
  void Function(TelaPedida tela)? aoPedirTela;

  Perfis get perfis => _perfis;
  Ajustes get ajustes => _ajustes;
  Duration get agora => _relogio.elapsed;

  bool get rostoDetectado => leitor.leitura?.rostoDetectado ?? false;
  bool get _rostoPerdido =>
      leitor.estado == EstadoLeitor.lendo && !rostoDetectado;

  double _parte(Sinal s, Duration total) =>
      (detector.mantidoPor(s).inMilliseconds / total.inMilliseconds).clamp(
        0.0,
        1.0,
      );

  /// De 0 a 1: quanto falta para a expressão atual valer.
  double get progressoDoGesto => _parte(
    Sinal.sim,
    sessao.ativa
        ? _ajustes.regras[Sinal.sim]!.permanencia
        : _ajustes.tempos.ativar,
  );

  /// De 0 a 1: quanto falta para o NÃO mantido pedir ajuda. Só começa a contar
  /// depois do tempo de um NÃO comum.
  double get progressoDaAjuda =>
      !_ajustes.podePedirAjudaPorGesto ||
          detector.mantidoPor(Sinal.nao) <
              _ajustes.regras[Sinal.nao]!.permanencia
      ? 0
      : _parte(Sinal.nao, Sessao.segurarParaAjuda);

  Future<void> iniciar() async {
    final perfis = await armazenamento.carregarPerfis();
    await _carregarPerfil(perfis);
    sessao.aoAprender = _salvarPalavras;
    // Demora um pouco para abrir; até lá, valem as palavras iniciais.
    unawaited(
      armazenamento.carregarDicionario().then(
        (d) => sessao.vocabulario.dicionario = d,
      ),
    );
    leitor.addListener(_aoLer);
    unawaited(leitor.iniciar());
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) => _tique());
    await voz.preparar();
    notifyListeners();
  }

  /// Só troca de pessoa com tudo já lido, para os ajustes de uma nunca serem
  /// salvos no perfil da outra.
  Future<void> _carregarPerfil(Perfis perfis) async {
    final id = perfis.atual.id;
    final ajustes = await armazenamento.carregar(id);
    final palavras = await armazenamento.carregarPalavras(id);
    _perfis = perfis;
    sessao.trocarDePessoa(Vocabulario(palavras, sessao.vocabulario.dicionario));
    _aplicar(ajustes);
  }

  Future<void> usarPerfil(int id) => _mudarPerfis((p) => p.usar(id));

  /// Cria um perfil com os ajustes iniciais e passa a usá-lo.
  Future<void> criarPerfil(String nome) => _mudarPerfis((p) {
    final novos = p.incluir(nome);
    return identical(novos, p) ? p : novos.usar(novos.lista.last.id);
  });

  Future<void> renomearPerfil(int id, String nome) =>
      _mudarPerfis((p) => p.renomear(id, nome));

  Future<void> apagarPerfil(int id) => _mudarPerfis((p) => p.apagar(id));

  Future<void> _filaDosPerfis = Future.value();

  /// Uma mudança por vez, na ordem em que foram pedidas.
  Future<void> _mudarPerfis(Perfis Function(Perfis) mudar) =>
      _filaDosPerfis = _filaDosPerfis.then((_) async {
        final antes = _perfis;
        final novos = mudar(antes);
        if (identical(novos, antes)) return;
        final ids = {for (final p in novos.lista) p.id};
        final idsDeAntes = {for (final p in antes.lista) p.id};
        // Um número já usado pode ter deixado dados de outra pessoa.
        for (final id in ids.difference(idsDeAntes)) {
          await armazenamento.apagarDadosDoPerfil(id);
        }
        if (novos.atual.id != antes.atual.id) {
          await _carregarPerfil(novos);
        } else {
          _perfis = novos;
        }
        await armazenamento.salvarPerfis(novos);
        for (final id in idsDeAntes.difference(ids)) {
          await armazenamento.apagarDadosDoPerfil(id);
        }
        notifyListeners();
      });

  void mudarAjustes(Ajustes novos) {
    _aplicar(novos);
    unawaited(armazenamento.salvar(_perfis.atual.id, novos));
    notifyListeners();
  }

  void _salvarPalavras() => unawaited(
    armazenamento.salvarPalavras(_perfis.atual.id, sessao.vocabulario.usos),
  );

  void esquecerPalavras() {
    sessao.vocabulario.esquecerTodas();
    _salvarPalavras();
  }

  void esquecerPalavra(String palavra) {
    sessao.vocabulario.esquecer(palavra);
    _salvarPalavras();
  }

  void _aplicar(Ajustes novos) {
    _ajustes = novos;
    sessao.frasesProntas = novos.frases;
    sessao.sugerirPalavras = novos.sugerirPalavras;
    sessao.preverLetras = novos.preverLetras;
    sessao.porGrupos = novos.porGrupos;
    sessao.criterio = novos.criterio;
    sessao.atalho = novos.atalho;
    sessao.tempos = novos
        .comTempos(ajudaPorGesto: novos.podePedirAjudaPorGesto)
        .tempos;
    detector.regras = novos.regras;
    voz.ajustes = novos.voz;
  }

  /// Entrega as leituras a outra tela até [devolverLeituras].
  void emprestarLeituras(TelaQueLe tela) {
    sessao.desativar();
    _outrasTelas.add(tela);
  }

  void devolverLeituras(TelaQueLe tela) => _outrasTelas.remove(tela);

  void _aoLer() {
    final leitura = leitor.leitura;
    if (leitura != null && !identical(leitura, _ultimaLeitura)) {
      if (_outrasTelas.isNotEmpty) {
        _outrasTelas.last(leitura, agora);
      } else {
        _interpretar(leitura);
      }
    }
    _ultimaLeitura = leitura;
    notifyListeners();
  }

  void _interpretar(LeituraFacial leitura) {
    final momento = agora;
    final evento = detector.processar(leitura, momento);
    if (evento != null && sessao.ativa) {
      anotar(TipoDeRegistro.sinal, evento.sinal);
      sessao.sinal(evento.sinal, momento);
    }
    for (final sinal in _ajustes.regras.keys) {
      final antes = sessao.estado;
      sessao.mantido(sinal, detector.mantidoPor(sinal), momento);
      if (sessao.estado != antes) {
        anotar(switch (sinal) {
          Sinal.sim when antes == EstadoDaSessao.emergencia =>
            TipoDeRegistro.fimDaAjuda,
          Sinal.sim => TipoDeRegistro.ativacao,
          Sinal.voltar => TipoDeRegistro.desativacao,
          // O atalho e o FALAR mantidos não mudam o estado.
          Sinal.nao || Sinal.atalho || Sinal.falar => TipoDeRegistro.ajuda,
        }, sinal);
      }
    }
  }

  Anotacao anotar(TipoDeRegistro tipo, Sinal sinal, {bool emTeste = false}) {
    final anotacao = Anotacao(
      momento: DateTime.now(),
      tipo: tipo,
      sinal: sinal,
      regra: _ajustes.regras[sinal]!,
      valor: detector.valor(sinal),
      emTeste: emTeste,
    );
    unawaited(armazenamento.anotar(anotacao));
    return anotacao;
  }

  void _tique() {
    sessao.tique(agora, rostoPerdido: _rostoPerdido);
    _avisarSeMudou();
  }

  /// Sinal vindo do teclado. Em espera, o SIM ativa direto.
  void sinalDoTeclado(Sinal sinal) {
    if (sessao.estado == EstadoDaSessao.espera) {
      if (sinal == Sinal.sim) sessao.ativar(agora);
    } else {
      sessao.sinal(sinal, agora);
    }
    notifyListeners();
  }

  /// Executa uma ação de botão da sessão e atualiza a tela.
  void agir(void Function(Sessao sessao, Duration agora) acao) {
    acao(sessao, agora);
    notifyListeners();
  }

  void _avisarSeMudou() {
    final imagem = (sessao.estado, sessao.indice, sessao.frase);
    if (imagem == _ultimaImagem) return;
    _ultimaImagem = imagem;
    notifyListeners();
  }

  void _emitir(Efeito efeito) {
    switch (efeito) {
      case Falar(:final texto, :final alto):
        unawaited(voz.falar(texto, alto: alto));
      case Tocar(:final som):
        unawaited(sons.tocar(som));
      case AbrirTela(:final tela):
        aoPedirTela?.call(tela);
      case MudarVelocidade(:final maisRapido):
        mudarAjustes(_ajustes.comVelocidade(maisRapido: maisRapido));
        final segundos = (_ajustes.tempos.passo.inMilliseconds / 1000)
            .toString()
            .replaceAll('.', ',');
        unawaited(voz.falar('$segundos segundos por letra'));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    leitor.removeListener(_aoLer);
    super.dispose();
  }
}
