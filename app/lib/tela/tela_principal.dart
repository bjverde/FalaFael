import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../casca/leitor_facial.dart';
import '../nucleo/sessao.dart';
import '../nucleo/sinais.dart';
import '../nucleo/varredura.dart';
import 'componentes.dart';
import 'cores.dart';
import 'tela_ajuda.dart';
import 'tela_ajustes.dart';
import 'tela_calibracao.dart';

/// Em espera, o rosto é o destaque; ativado, as letras. Na horizontal e na
/// vertical.
class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  Controlador get controlador => widget.controlador;

  @override
  void initState() {
    super.initState();
    controlador.aoPedirTela = _abrir;
  }

  @override
  void dispose() {
    controlador.aoPedirTela = null;
    super.dispose();
  }

  static const _espaco = 12.0;

  Sessao get _sessao => controlador.sessao;

  KeyEventResult _aoTeclar(FocusNode _, KeyEvent evento) {
    if (evento is! KeyDownEvent) return KeyEventResult.ignored;
    final tecla = evento.logicalKey;
    if (tecla == LogicalKeyboardKey.escape) {
      controlador.agir(
        (s, agora) => s.estado == EstadoDaSessao.emergencia
            ? s.encerrarEmergencia(agora)
            : s.desativar(),
      );
      return KeyEventResult.handled;
    }
    final sinal = switch (tecla) {
      LogicalKeyboardKey.space || LogicalKeyboardKey.enter => Sinal.sim,
      LogicalKeyboardKey.keyN => Sinal.nao,
      LogicalKeyboardKey.backspace || LogicalKeyboardKey.keyV => Sinal.voltar,
      LogicalKeyboardKey.keyE || LogicalKeyboardKey.keyA => Sinal.atalho,
      LogicalKeyboardKey.keyF => Sinal.falar,
      _ => null,
    };
    if (sinal == null) return KeyEventResult.ignored;
    controlador.sinalDoTeclado(sinal);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: _aoTeclar,
    child: ListenableBuilder(
      listenable: controlador,
      builder: (context, _) => Scaffold(
        backgroundColor: Cores.fundo,
        body: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: switch (_sessao.estado) {
                EstadoDaSessao.espera => Cores.painel,
                EstadoDaSessao.emergencia => Cores.vermelho,
                _ => Cores.verde,
              },
              width: 8,
            ),
          ),
          child: SafeArea(
            minimum: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, espaco) {
                final emPe = espaco.maxHeight > espaco.maxWidth;
                return switch (_sessao.estado) {
                  EstadoDaSessao.espera =>
                    emPe ? _esperaEmPe() : _esperaDeitada(),
                  EstadoDaSessao.soletrando =>
                    emPe
                        ? _ativaEmPe(baixa: espaco.maxHeight < 700)
                        : _ativaDeitada(),
                  EstadoDaSessao.frase => _fraseGrande(emPe),
                  EstadoDaSessao.emergencia => _emergencia(),
                };
              },
            ),
          ),
        ),
      ),
    ),
  );

  // Em espera

  Widget _esperaDeitada() => Row(
    children: [
      Expanded(
        flex: 5,
        child: Column(
          children: [
            Expanded(child: _camera()),
            const SizedBox(height: _espaco),
            _comoAtivar(),
          ],
        ),
      ),
      const SizedBox(width: _espaco),
      Expanded(
        flex: 2,
        child: Column(
          children: [
            _cartaoDeEstado(
              'EM ESPERA',
              'Câmera ligada, expressões ignoradas até ativar',
            ),
            const SizedBox(height: _espaco),
            Expanded(child: _botaoAtivar()),
            const SizedBox(height: _espaco),
            Expanded(
              child: BotaoGrande(
                icone: Icons.settings,
                rotulo: 'Ajustes',
                aoTocar: _abrirAjustes,
              ),
            ),
            const SizedBox(height: _espaco),
            Expanded(
              child: BotaoGrande(
                icone: Icons.help_outline,
                rotulo: 'Ajuda',
                aoTocar: _abrirAjuda,
              ),
            ),
            const SizedBox(height: _espaco),
            Expanded(child: _botaoDeEmergencia('Emergência')),
          ],
        ),
      ),
    ],
  );

  Widget _esperaEmPe() => Column(
    children: [
      Row(
        children: [
          const Icon(Icons.circle, color: Cores.detalhe, size: 16),
          const SizedBox(width: 8),
          const Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'EM ESPERA',
                style: TextStyle(
                  color: Cores.texto,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: _etiquetaDoRosto()),
          ),
          IconButton(
            tooltip: 'Ajuda',
            color: Cores.texto,
            iconSize: 32,
            onPressed: _abrirAjuda,
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: 'Ajustes',
            color: Cores.texto,
            iconSize: 32,
            onPressed: _abrirAjustes,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      const SizedBox(height: _espaco),
      Expanded(child: _camera(comEtiqueta: false)),
      const SizedBox(height: _espaco),
      _comoAtivar(),
      const SizedBox(height: _espaco),
      SizedBox(
        height: 96,
        child: Row(
          children: [
            Expanded(flex: 2, child: _botaoAtivar()),
            const SizedBox(width: _espaco),
            Expanded(child: _botaoDeEmergencia('SOS', empilhado: true)),
          ],
        ),
      ),
    ],
  );

  /// Ex.: "fazer bico por 3 segundos".
  String _gestoMantido(Sinal sinal, Duration tempo) {
    final expressao = controlador.ajustes.regras[sinal]!.expressao;
    final segundos = tempo.inMilliseconds / 1000;
    final numero = segundos == segundos.roundToDouble()
        ? segundos.toStringAsFixed(0)
        : segundos.toString().replaceAll('.', ',');
    return '${expressao.descricao.toLowerCase()} por $numero '
        '${segundos == 1 ? 'segundo' : 'segundos'}';
  }

  Widget _comoAtivar() {
    return _Painel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Para ativar: '
            '${_gestoMantido(Sinal.sim, controlador.ajustes.tempos.ativar)}',
            style: const TextStyle(
              color: Cores.texto,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (controlador.ajustes.podePedirAjudaPorGesto) ...[
            const SizedBox(height: 4),
            Text(
              'Para pedir ajuda: '
              '${_gestoMantido(Sinal.nao, Sessao.segurarParaAjuda)}',
              style: const TextStyle(color: Cores.textoSuave, fontSize: 16),
            ),
          ],
          const SizedBox(height: 8),
          _barraDoGesto(),
          if (controlador.voz.aviso case final aviso?) ...[
            const SizedBox(height: 8),
            Text(aviso, style: const TextStyle(color: Cores.vermelho)),
          ],
        ],
      ),
    );
  }

  // Ativado

  Widget _ativaDeitada() => Row(
    children: [
      Expanded(
        flex: 5,
        child: Column(
          children: [
            Expanded(flex: 5, child: _varredura(visiveis: 7, emPe: false)),
            const SizedBox(height: _espaco),
            Expanded(flex: 2, child: _fraseEmMontagem()),
          ],
        ),
      ),
      const SizedBox(width: _espaco),
      Expanded(
        flex: 2,
        child: Column(
          children: [
            _cartaoDeEstado('OUVINDO', _ultimoSinal),
            const SizedBox(height: _espaco),
            Expanded(flex: 4, child: _camera()),
            const SizedBox(height: _espaco),
            Expanded(flex: 3, child: _botaoDesativar()),
            const SizedBox(height: _espaco),
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Expanded(child: _botaoEspaco()),
                  const SizedBox(width: _espaco),
                  Expanded(child: _botaoApagar(empilhado: true)),
                ],
              ),
            ),
            const SizedBox(height: _espaco),
            Expanded(flex: 3, child: _botaoDeEmergencia('Emergência')),
          ],
        ),
      ),
    ],
  );

  /// Em um celular pequeno, [baixa], o resto encolhe para a letra continuar
  /// grande.
  Widget _ativaEmPe({required bool baixa}) => Column(
    children: [
      SizedBox(
        height: baixa ? 140 : 148,
        child: Row(
          children: [
            Expanded(flex: 4, child: _camera(comEtiqueta: false)),
            const SizedBox(width: _espaco),
            Expanded(
              flex: 7,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _cartaoDeEstado('OUVINDO', _ultimoSinal),
                  const SizedBox(height: 8),
                  _etiquetaDoRosto(),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: _espaco),
      Expanded(child: _varredura(visiveis: 6, emPe: true)),
      const SizedBox(height: _espaco),
      SizedBox(height: baixa ? 64 : 110, child: _fraseEmMontagem()),
      const SizedBox(height: _espaco),
      SizedBox(
        height: baixa ? 72 : 96,
        child: Row(
          children: [
            Expanded(child: _botaoDesativar(empilhado: true)),
            const SizedBox(width: _espaco),
            Expanded(child: _botaoEspaco()),
            const SizedBox(width: _espaco),
            Expanded(child: _botaoApagar(empilhado: true)),
            const SizedBox(width: _espaco),
            Expanded(child: _botaoDeEmergencia('SOS', empilhado: true)),
          ],
        ),
      ),
    ],
  );

  String get _ultimoSinal {
    final nome = switch (_sessao.ultimoSinal) {
      null => 'nenhum',
      Sinal.voltar when _sessao.ultimoApagou => 'APAGAR',
      final s => controlador.ajustes.nomeDo(s),
    };
    return 'Último sinal: $nome';
  }

  Widget _varredura({required int visiveis, required bool emPe}) {
    final opcoes = _sessao.opcoes;
    final atual = _sessao.opcaoAtual;
    // Frases não caberiam em casas estreitas.
    visiveis = min(
      _sessao.foraDasLetras && atual.acao != Acao.letra || _sessao.porGrupos
          ? 3
          : visiveis,
      opcoes.length,
    );
    // A atual fica em segundo lugar, com uma antes e as próximas depois.
    final inicio = max(0, min(_sessao.indice - 1, opcoes.length - visiveis));
    return _Painel(
      child: Column(
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: atual.acao == Acao.letra ? 1 : 2,
              child: Container(
                key: const Key('opcao-atual'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Cores.verde,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: atual.acao == Acao.frasePronta
                    ? Center(
                        child: TextoAjustado(atual.rotulo, cor: Cores.fundo),
                      )
                    : FittedBox(
                        child: Text(
                          atual.rotulo,
                          style: const TextStyle(
                            color: Cores.fundo,
                            fontSize: 200,
                            height: 1,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _barraDoGesto(),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = inicio; i < inicio + visiveis; i++)
                Expanded(child: _casa(opcoes[i], i == _sessao.indice)),
            ],
          ),
          const SizedBox(height: 8),
          _oQueFazer(emPe),
        ],
      ),
    );
  }

  /// O que cada expressão faz agora.
  Widget _oQueFazer(bool emPe) {
    final acaoDoNao = !_sessao.naoDesfaz
        ? 'voltar'
        : _sessao.foraDasLetras
        ? 'sair'
        : 'desfazer';
    Widget sinal(Sinal s, String texto) => Expanded(
      child: Column(
        children: [
          for (final (texto, cor, peso) in [
            (texto, Cores.texto, FontWeight.bold),
            (
              controlador.ajustes.regras[s]!.expressao.descricao,
              Cores.textoSuave,
              FontWeight.normal,
            ),
          ])
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                texto,
                style: TextStyle(color: cor, fontSize: 15, fontWeight: peso),
              ),
            ),
        ],
      ),
    );
    Widget linha(List<Widget> sinais) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: sinais,
    );
    final sinais = [
      sinal(Sinal.sim, 'SIM: escolher'),
      sinal(Sinal.nao, 'NÃO: $acaoDoNao'),
      if (_sessao.voltarApaga)
        sinal(Sinal.voltar, 'APAGAR')
      else
        sinal(Sinal.voltar, 'VOLTAR'),
      if (_sessao.atalho != DestinoDoAtalho.desligado)
        sinal(
          Sinal.atalho,
          _sessao.atalho == DestinoDoAtalho.espaco
              ? 'ESPAÇO'
              : 'ATALHO: ${_sessao.atalho.nome.toLowerCase()}',
        ),
      if (controlador.ajustes.falarPorGesto) sinal(Sinal.falar, 'FALAR'),
    ];
    // Em pé, quatro ou cinco na mesma linha ficariam pequenos demais para ler.
    return emPe && sinais.length > 3
        ? Column(
            spacing: 4,
            children: [linha(sinais.sublist(0, 2)), linha(sinais.sublist(2))],
          )
        : linha(sinais);
  }

  Widget _casa(Opcao opcao, bool atual) => Container(
    height: 56,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: Cores.fundo,
      borderRadius: BorderRadius.circular(12),
      border: atual ? Border.all(color: Cores.verde, width: 3) : null,
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        opcao.rotulo,
        style: TextStyle(
          color: atual ? Cores.verde : Cores.textoSuave,
          fontSize: 32,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );

  Widget _fraseEmMontagem() => Row(
    children: [
      Expanded(
        child: SizedBox.expand(
          child: _Painel(
            cor: Cores.camera,
            child: TextoAjustado(
              _sessao.frase,
              maximo: 56,
              alinhamento: TextAlign.start,
              comCursor: true,
            ),
          ),
        ),
      ),
      const SizedBox(width: _espaco),
      SizedBox(
        width: 88,
        child: BotaoGrande(
          icone: Icons.volume_up,
          rotulo: 'Falar',
          fundo: Cores.verde,
          texto: Cores.fundo,
          empilhado: true,
          aoTocar: () => controlador.agir((s, agora) => s.falar(agora)),
        ),
      ),
    ],
  );

  // Frase pronta, para quem está conversando ler

  Widget _fraseGrande(bool emPe) {
    String gesto(Sinal s) =>
        '${s.nome}: ${controlador.ajustes.regras[s]!.expressao.descricao}';
    final botoes = [
      BotaoGrande(
        icone: Icons.volume_up,
        rotulo: 'Repetir',
        fundo: Cores.verde,
        texto: Cores.fundo,
        empilhado: emPe,
        aoTocar: () => controlador.agir((s, agora) => s.repetir(agora)),
      ),
      BotaoGrande(
        icone: Icons.edit,
        rotulo: 'Continuar',
        empilhado: emPe,
        aoTocar: () => controlador.agir((s, agora) => s.continuarFrase(agora)),
      ),
      BotaoGrande(
        icone: Icons.add,
        rotulo: 'Nova frase',
        empilhado: emPe,
        aoTocar: () => controlador.agir((s, agora) => s.novaFrase(agora)),
      ),
    ];
    const sinais = [Sinal.sim, Sinal.voltar, Sinal.nao];
    return Column(
      children: [
        Expanded(child: Center(child: TextoAjustado(_sessao.frase.trim()))),
        const SizedBox(height: _espaco),
        SizedBox(
          height: 140,
          child: Row(
            children: [
              for (var i = 0; i < botoes.length; i++) ...[
                if (i > 0) const SizedBox(width: _espaco),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(child: botoes[i]),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 36,
                        child: Text(
                          gesto(sinais[i]),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Cores.textoSuave,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _emergencia() => Column(
    children: [
      Expanded(
        flex: 3,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Cores.vermelho,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Center(child: TextoAjustado(Sessao.pedidoDeAjuda)),
        ),
      ),
      const SizedBox(height: _espaco),
      Text(
        'Para parar: '
        '${_gestoMantido(Sinal.sim, controlador.ajustes.tempos.ativar)}',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Cores.texto, fontSize: 18),
      ),
      const SizedBox(height: 8),
      _barraDoGesto(),
      const SizedBox(height: _espaco),
      Expanded(
        child: BotaoGrande(
          icone: Icons.stop_circle,
          rotulo: 'Parar o alarme',
          borda: Cores.texto,
          fundo: Cores.fundo,
          aoTocar: () =>
              controlador.agir((s, agora) => s.encerrarEmergencia(agora)),
        ),
      ),
    ],
  );

  // Partes comuns

  Widget _camera({bool comEtiqueta = true}) {
    final ativa = _sessao.ativa;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Cores.camera,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ativa ? Cores.verde : Cores.painel, width: 4),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ImagemDaCamera(leitor: controlador.leitor, pequena: ativa),
          ),
          if (comEtiqueta && controlador.leitor.estado == EstadoLeitor.lendo)
            Positioned(left: 8, top: 8, child: _etiquetaDoRosto()),
        ],
      ),
    );
  }

  Widget _etiquetaDoRosto() => switch (controlador.leitor.estado) {
    EstadoLeitor.lendo when controlador.rostoDetectado => const Etiqueta(
      'Rosto detectado',
    ),
    EstadoLeitor.lendo => const Etiqueta(
      'Rosto perdido',
      fundo: Cores.vermelho,
      texto: Cores.fundo,
    ),
    _ => const Etiqueta('Sem câmera'),
  };

  /// Verde para o SIM; vermelha quando o NÃO mantido vai pedir ajuda.
  Widget _barraDoGesto() {
    final ajuda = _sessao.estado == EstadoDaSessao.emergencia
        ? 0.0
        : controlador.progressoDaAjuda;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: ajuda > 0 ? ajuda : controlador.progressoDoGesto,
        minHeight: 10,
        color: ajuda > 0 ? Cores.vermelho : Cores.verde,
        backgroundColor: _sessao.estado == EstadoDaSessao.emergencia
            ? Cores.painel
            : Cores.fundo,
      ),
    );
  }

  Widget _cartaoDeEstado(String titulo, String detalhe) {
    final ativa = _sessao.ativa;
    final cor = ativa ? Cores.fundo : Cores.texto;
    return _Painel(
      cor: ativa ? Cores.verde : Cores.painel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 16,
                color: ativa ? Cores.fundo : Cores.detalhe,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    titulo,
                    style: TextStyle(
                      color: cor,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              if (ativa)
                for (final (dica, icone, acao) in [
                  ('Ajuda', Icons.help_outline, _abrirAjuda),
                  ('Ajustes', Icons.settings, _abrirAjustes),
                ])
                  IconButton(
                    tooltip: dica,
                    color: Cores.fundo,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 34,
                    ),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: acao,
                    icon: Icon(icone),
                  ),
            ],
          ),
          const SizedBox(height: 4),
          if (ativa)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                detalhe,
                style: const TextStyle(
                  color: Cores.fundo,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            Text(detalhe, style: const TextStyle(color: Cores.textoSuave)),
        ],
      ),
    );
  }

  Widget _botaoAtivar() => BotaoGrande(
    icone: Icons.power_settings_new,
    rotulo: 'Ativar',
    fundo: Cores.fundo,
    borda: Cores.verde,
    corDoIcone: Cores.verde,
    aoTocar: () => controlador.agir((s, agora) => s.ativar(agora)),
  );

  Widget _botaoDesativar({bool empilhado = false}) => BotaoGrande(
    icone: Icons.power_settings_new,
    rotulo: 'Desativar',
    fundo: Cores.fundo,
    borda: Cores.texto,
    empilhado: empilhado,
    aoTocar: () => controlador.agir((s, _) => s.desativar()),
  );

  Widget _botaoEspaco() => BotaoGrande(
    icone: Icons.space_bar,
    rotulo: 'Espaço',
    empilhado: true,
    aoTocar: () => controlador.agir((s, agora) => s.espaco(agora)),
  );

  Widget _botaoApagar({bool empilhado = false}) => BotaoGrande(
    icone: Icons.backspace_outlined,
    rotulo: 'Apagar',
    empilhado: empilhado,
    aoTocar: () => controlador.agir((s, agora) => s.apagar(agora)),
  );

  Widget _botaoDeEmergencia(String rotulo, {bool empilhado = false}) =>
      BotaoGrande(
        icone: Icons.warning_amber,
        rotulo: rotulo,
        fundo: Cores.vermelho,
        texto: Cores.fundo,
        empilhado: empilhado,
        aoTocar: () => controlador.agir((s, agora) => s.pedirAjuda(agora)),
      );

  void _abrirAjustes() => _abrir(TelaPedida.ajustes);

  void _abrirAjuda() => _abrir(TelaPedida.ajuda);

  void _abrir(TelaPedida tela) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => switch (tela) {
        TelaPedida.ajustes => TelaAjustes(controlador: controlador),
        TelaPedida.ajuda => TelaAjuda(controlador: controlador),
        TelaPedida.calibracao => TelaCalibracao(
          controlador: controlador,
          comecarJa: true,
        ),
      },
    ),
  );
}

class _Painel extends StatelessWidget {
  const _Painel({required this.child, this.cor = Cores.painel});

  final Widget child;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: cor,
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}
