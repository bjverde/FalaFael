import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../casca/leitor_facial.dart';
import '../nucleo/calibracao.dart';
import '../nucleo/leitura_facial.dart';
import '../nucleo/sessao.dart';
import '../nucleo/sinais.dart';
import 'componentes.dart';
import 'cores.dart';

/// Passo a passo da calibração: rosto neutro, SIM, NÃO, VOLTAR e, se
/// ligado, o quarto sinal. As instruções
/// também são faladas, e as etapas seguem sozinhas, para quem não usa as mãos.
class TelaCalibracao extends StatefulWidget {
  const TelaCalibracao({
    super.key,
    required this.controlador,
    this.comecarJa = false,
  });

  final Controlador controlador;

  /// Começa sem esperar um toque, quando a tela foi aberta com o rosto.
  final bool comecarJa;

  @override
  State<TelaCalibracao> createState() => _TelaCalibracaoState();
}

class _TelaCalibracaoState extends State<TelaCalibracao> {
  late Calibracao _calibracao = Calibracao(_controlador.ajustes.regras);

  /// Reconhece o SIM e o NÃO do resumo, já com os valores novos.
  final _detector = DetectorDeSinais();
  final _picos = Picos();
  bool _comecou = false;
  bool _saindo = false;

  Controlador get _controlador => widget.controlador;

  @override
  void initState() {
    super.initState();
    _controlador.emprestarLeituras(_aoLer);
    _controlador.leitor.addListener(_redesenhar);
    if (widget.comecarJa) _comecar();
  }

  @override
  void dispose() {
    _controlador.leitor.removeListener(_redesenhar);
    _controlador.devolverLeituras(_aoLer);
    super.dispose();
  }

  void _redesenhar() => setState(() {});

  void _aoLer(LeituraFacial leitura, Duration agora) {
    if (!_comecou || _saindo) return;
    if (_calibracao.fase == FaseDaCalibracao.fim) {
      switch (_detector.processar(leitura, agora)?.sinal) {
        case Sinal.sim:
          _salvar();
        case Sinal.nao:
          _comecar();
        default:
      }
      return;
    }
    _picos.registrar(leitura);
    final antes = (_calibracao.fase, _calibracao.indice);
    _calibracao.processar(leitura, agora);
    if ((_calibracao.fase, _calibracao.indice) != antes) _anunciar();
  }

  void _anunciar() {
    switch (_calibracao.fase) {
      case FaseDaCalibracao.preparar:
        if (_calibracao.gravadas == 0) _picos.zerar();
        _controlador.sons.tocar(Som.desativar);
        _controlador.voz.falar(_instrucao);
      case FaseDaCalibracao.gravar:
        _controlador.sons.tocar(Som.ativar);
      case FaseDaCalibracao.conferir:
        _controlador.sons.tocar(Som.desativar);
        final resultado = _resultadoAtual;
        _controlador.voz.falar(
          resultado == null || resultado.bom
              ? 'Deu certo. Relaxe o rosto.'
              : 'Não deu certo. Relaxe o rosto.',
        );
      case FaseDaCalibracao.fim:
        _detector.regras = _calibracao.aplicarEm(_controlador.ajustes).regras;
        _controlador.voz.falar(
          'Calibração terminada. Sim para salvar, não para repetir.',
        );
    }
  }

  void _comecar() {
    _calibracao = Calibracao(_controlador.ajustes.regras);
    _comecou = true;
    _anunciar();
  }

  /// Um botão da tela: muda a calibração e fala a próxima instrução.
  void _agir(void Function() acao) => setState(() {
    acao();
    _anunciar();
  });

  void _salvar() {
    if (_saindo) return;
    _saindo = true;
    _controlador.mudarAjustes(_calibracao.aplicarEm(_controlador.ajustes));
    Navigator.pop(context);
  }

  ResultadoDoSinal? get _resultadoAtual {
    final sinal = _calibracao.sinal;
    return sinal == null ? null : _calibracao.resultadoDe(sinal);
  }

  String get _instrucao {
    final expressao = _calibracao.expressao;
    if (expressao == null) return 'Fique com o rosto parado e relaxado';
    return '${expressao.descricao} e segurar';
  }

  String _nomeDa(Sinal? etapa) =>
      etapa == null ? 'NEUTRO' : _controlador.ajustes.nomeDo(etapa);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Cores.fundo,
    appBar: AppBar(
      backgroundColor: Cores.painel,
      foregroundColor: Cores.texto,
      toolbarHeight: 72,
      title: const Text('Calibração'),
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _etapas(),
          const SizedBox(height: 12),
          Expanded(
            child: _calibracao.fase == FaseDaCalibracao.fim
                ? _resumo()
                : _etapaAtual(),
          ),
        ],
      ),
    ),
  );

  Widget _etapas() {
    final fim = _calibracao.fase == FaseDaCalibracao.fim;
    return Row(
      children: [
        for (final (i, etapa) in _calibracao.etapas.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Cores.painel,
                borderRadius: BorderRadius.circular(14),
                border: _comecou && !fim && i == _calibracao.indice
                    ? Border.all(color: Cores.verde, width: 3)
                    : null,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    if (_calibracao.concluida(etapa)) ...[
                      _marca(etapa),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      _calibracao.concluida(etapa)
                          ? _nomeDa(etapa)
                          : '${i + 1}. ${_nomeDa(etapa)}',
                      style: const TextStyle(
                        color: Cores.texto,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _marca(Sinal? etapa) {
    final bom = etapa == null || (_calibracao.resultadoDe(etapa)?.bom ?? false);
    return Icon(
      bom ? Icons.check_circle : Icons.error,
      color: bom ? Cores.verde : Cores.vermelho,
    );
  }

  Widget _etapaAtual() => LayoutBuilder(
    builder: (context, espaco) {
      final painel = _comecou
          ? SingleChildScrollView(child: _instrucoes())
          : _apresentacao();
      return espaco.maxWidth > espaco.maxHeight
          ? Row(
              children: [
                Expanded(child: _camera()),
                const SizedBox(width: 16),
                Expanded(child: painel),
              ],
            )
          : Column(
              children: [
                Expanded(flex: 2, child: _camera()),
                const SizedBox(height: 12),
                Expanded(flex: 3, child: painel),
              ],
            );
    },
  );

  Widget _camera() => Container(
    width: double.infinity,
    height: double.infinity,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Cores.camera,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: _calibracao.fase == FaseDaCalibracao.gravar
            ? Cores.verde
            : Cores.painel,
        width: 6,
      ),
    ),
    child: ImagemDaCamera(leitor: _controlador.leitor),
  );

  Widget _apresentacao() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: SingleChildScrollView(
          child: Text(
            'São ${_calibracao.etapas.length} etapas: o rosto neutro e depois '
            '${_controlador.ajustes.regras.keys.map(_nomeDa).join(', ')}, '
            'três vezes cada expressão.\n\n'
            'Ao ouvir o som, faça a expressão e segure até o próximo som. O '
            'movimento pode ser pequeno: o importante é conseguir repetir.\n\n'
            'Só números são guardados, nunca imagens.',
            style: TextStyle(color: Cores.texto, fontSize: 18),
          ),
        ),
      ),
      const SizedBox(height: 16),
      SizedBox(
        height: 80,
        child: BotaoGrande(
          icone: Icons.play_arrow,
          rotulo: 'Começar',
          fundo: Cores.verde,
          texto: Cores.fundo,
          aoTocar: () => setState(_comecar),
        ),
      ),
    ],
  );

  Widget _instrucoes() {
    final fase = _calibracao.fase;
    final gravando = fase == FaseDaCalibracao.gravar;
    final conferindo = fase == FaseDaCalibracao.conferir;
    final leitor = _controlador.leitor;
    final semRosto =
        leitor.estado == EstadoLeitor.lendo && !_controlador.rostoDetectado;
    final resultado = conferindo ? _resultadoAtual : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          semRosto
              ? 'Não vejo o rosto. Fique de frente para a câmera.'
              : switch (fase) {
                  FaseDaCalibracao.gravar => 'Agora: $_instrucao',
                  FaseDaCalibracao.conferir => 'Relaxe o rosto',
                  _ => 'Prepare-se: $_instrucao',
                },
          style: TextStyle(
            color: semRosto
                ? Cores.vermelho
                : gravando
                ? Cores.verde
                : Cores.texto,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(
          value: _calibracao.progresso,
          minHeight: 16,
          color: gravando ? Cores.verde : Cores.detalhe,
          backgroundColor: Cores.painel,
        ),
        const SizedBox(height: 8),
        if (!conferindo)
          Text(
            'Gravação ${_calibracao.gravadas + 1} de '
            '${_calibracao.totalDeRepeticoes}',
            style: const TextStyle(color: Cores.textoSuave, fontSize: 16),
          ),
        const SizedBox(height: 12),
        // O resultado traz os mesmos números; sem o medidor, os botões cabem.
        if (!conferindo && _calibracao.expressao != null)
          _medidor(_calibracao.expressao!),
        if (conferindo) ...[
          if (resultado != null)
            _cartao(resultado)
          else
            const Text(
              'Rosto neutro gravado.',
              style: TextStyle(color: Cores.verde, fontSize: 18),
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              ..._correcoes(_calibracao.sinal),
              _botao(
                Icons.arrow_forward,
                'Continuar',
                () => _agir(_calibracao.avancar),
                destaque: !(resultado?.pedeDecisao ?? false),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Valor ao vivo da expressão.
  Widget _medidor(Expressao expressao) {
    int cem(double v) => (v * 100).round();
    final valor = expressao.valorEm(
      _controlador.leitor.leitura?.valores ?? const {},
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Cores.painel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  expressao.descricao,
                  style: const TextStyle(
                    color: Cores.texto,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${cem(valor)}',
                style: const TextStyle(
                  color: Cores.verde,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 18,
            child: LinearProgressIndicator(
              value: valor.clamp(0.0, 1.0),
              color: Cores.verde,
              backgroundColor: Cores.fundo,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Maior valor: ${cem(_picos.daExpressao(expressao))}',
            style: const TextStyle(color: Cores.textoSuave, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _resumo() => Column(
    children: [
      Expanded(
        child: ListView(
          children: [
            for (final sinal in _controlador.ajustes.regras.keys)
              if (_calibracao.resultadoDe(sinal) case final r?)
                _cartao(r, comCorrecoes: true),
            Wrap(
              children: [
                _botao(
                  Icons.refresh,
                  'Refazer o rosto neutro',
                  () => _agir(() => _calibracao.refazer(null)),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Com o rosto: SIM salva e NÃO refaz tudo',
        style: TextStyle(color: Cores.textoSuave, fontSize: 16),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 80,
        child: Row(
          children: [
            Expanded(
              child: BotaoGrande(
                icone: Icons.refresh,
                rotulo: 'Refazer tudo',
                aoTocar: () => setState(_comecar),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: BotaoGrande(
                icone: Icons.check,
                rotulo: 'Salvar',
                fundo: Cores.verde,
                texto: Cores.fundo,
                aoTocar: _salvar,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  List<Widget> _correcoes(Sinal? sinal) => [
    if (sinal != null)
      if (_calibracao.resultadoDe(sinal)?.sugestao case final sugestao?)
        _botao(
          Icons.auto_awesome,
          'Usar ${sugestao.descricao.toLowerCase()}',
          () => _agir(() => _calibracao.aceitarSugestao(sinal)),
          destaque: true,
        ),
    _botao(
      Icons.refresh,
      'Repetir',
      () => _agir(() => _calibracao.refazer(sinal)),
    ),
    if (sinal != null)
      _botao(
        Icons.swap_horiz,
        'Trocar expressão',
        () => _agir(() => _calibracao.trocarExpressao(sinal)),
      ),
  ];

  Widget _botao(
    IconData icone,
    String rotulo,
    VoidCallback aoTocar, {
    bool destaque = false,
  }) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: destaque ? Cores.verde : Cores.fundo,
      foregroundColor: destaque ? Cores.fundo : Cores.texto,
      side: BorderSide(color: destaque ? Cores.verde : Cores.detalhe),
      minimumSize: const Size(48, 56),
    ),
    onPressed: aoTocar,
    icon: Icon(icone),
    label: Text(rotulo),
  );

  Widget _cartao(ResultadoDoSinal r, {bool comCorrecoes = false}) {
    int cem(double v) => (v * 100).round();
    Widget nota(String texto, Color cor) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(texto, style: TextStyle(color: cor, fontSize: 16)),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Cores.painel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: r.bom ? Cores.verde : Cores.vermelho,
          width: 3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_nomeDa(r.sinal)}: ${r.expressaoUsada.descricao}',
            style: const TextStyle(
              color: Cores.texto,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rosto parado: ${cem(r.repouso)}  •  Expressão: '
            '${cem(r.expressao)}'
            '${r.regra == null ? '' : '  •  Novo limiar: ${cem(r.regra!.limiar)}'}',
            style: const TextStyle(color: Cores.textoSuave, fontSize: 16),
          ),
          if (r.regra == null)
            nota(
              'A expressão ficou parecida demais com o rosto parado. Sem outra '
              'escolha, o ajuste anterior continua valendo.',
              Cores.vermelho,
            ),
          if (r.movimentoFino)
            nota(
              'Movimento fino: funciona, mas pode haver mais enganos. Confira '
              'em Medir e testar.',
              Cores.texto,
            ),
          if (r.sugestao case final sugestao?)
            nota(
              'Nestas gravações, ${sugestao.descricao.toLowerCase()} mudou '
              'mais e deve funcionar melhor.',
              Cores.verde,
            ),
          if (r.confundeCom.isNotEmpty)
            nota(
              'Esta expressão também parece '
              '${r.confundeCom.map(_nomeDa).join(' e ')}. Troque uma '
              'das duas.',
              Cores.vermelho,
            ),
          if (comCorrecoes) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 12, children: _correcoes(r.sinal)),
          ],
        ],
      ),
    );
  }
}
