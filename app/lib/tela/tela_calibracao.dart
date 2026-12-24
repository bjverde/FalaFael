import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../casca/leitor_facial.dart';
import '../nucleo/calibracao.dart';
import '../nucleo/leitura_facial.dart';
import '../nucleo/sessao.dart';
import 'componentes.dart';
import 'cores.dart';

/// Passo a passo da calibração. As instruções também são faladas, porque com
/// os olhos fechados não dá para ler a tela.
class TelaCalibracao extends StatefulWidget {
  const TelaCalibracao({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaCalibracao> createState() => _TelaCalibracaoState();
}

class _TelaCalibracaoState extends State<TelaCalibracao> {
  late Calibracao _calibracao;
  bool _comecou = false;

  Controlador get _controlador => widget.controlador;

  @override
  void initState() {
    super.initState();
    _calibracao = Calibracao(_controlador.ajustes.regras);
    _controlador.emprestarLeituras(_aoLer);
    _controlador.leitor.addListener(_redesenhar);
  }

  @override
  void dispose() {
    _controlador.leitor.removeListener(_redesenhar);
    _controlador.devolverLeituras(_aoLer);
    super.dispose();
  }

  void _redesenhar() => setState(() {});

  void _aoLer(LeituraFacial leitura, Duration agora) {
    if (!_comecou) return;
    final antes = (_calibracao.fase, _calibracao.indice);
    _calibracao.processar(leitura, agora);
    if ((_calibracao.fase, _calibracao.indice) == antes) return;
    switch (_calibracao.fase) {
      case FaseDaCalibracao.preparar:
        _controlador.sons.tocar(Som.desativar);
        _controlador.voz.falar(_instrucao);
      case FaseDaCalibracao.gravar:
        _controlador.sons.tocar(Som.ativar);
      case FaseDaCalibracao.fim:
        _controlador.sons.tocar(Som.desativar);
        _controlador.voz.falar('Calibração terminada.');
    }
  }

  void _comecar() {
    setState(() {
      _calibracao = Calibracao(_controlador.ajustes.regras);
      _comecou = true;
    });
    _controlador.voz.falar(_instrucao);
  }

  String get _instrucao {
    final etapa = _calibracao.etapa;
    final sinal = etapa.sinal;
    if (sinal == null) return 'Fique com o rosto parado e relaxado';
    return '${_calibracao.regras[sinal]!.expressao.descricao} e segurar';
  }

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
      child: _calibracao.resultados == null ? _gravacao() : _resultado(),
    ),
  );

  Widget _gravacao() {
    final gravando = _calibracao.fase == FaseDaCalibracao.gravar;
    final leitor = _controlador.leitor;
    final semRosto =
        leitor.estado == EstadoLeitor.lendo && !_controlador.rostoDetectado;
    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Cores.camera,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: gravando ? Cores.verde : Cores.painel,
                width: 6,
              ),
            ),
            child: ImagemDaCamera(leitor: leitor),
          ),
        ),
        const SizedBox(height: 16),
        if (!_comecou) ...[
          const Text(
            'O app vai gravar o rosto parado e depois cada expressão três '
            'vezes. Ao ouvir o som, faça a expressão e segure até o próximo '
            'som. Só números são guardados, nunca imagens.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Cores.texto, fontSize: 18),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 80,
            child: BotaoGrande(
              icone: Icons.play_arrow,
              rotulo: 'Começar',
              fundo: Cores.verde,
              texto: Cores.fundo,
              aoTocar: _comecar,
            ),
          ),
        ] else ...[
          Text(
            semRosto
                ? 'Não vejo o rosto. Fique de frente para a câmera.'
                : gravando
                ? 'Agora: $_instrucao'
                : 'Prepare-se: $_instrucao',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: semRosto
                  ? Cores.vermelho
                  : gravando
                  ? Cores.verde
                  : Cores.texto,
              fontSize: 28,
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
          Text(
            'Etapa ${_calibracao.indice + 1} de ${Calibracao.etapas.length}',
            style: const TextStyle(color: Cores.textoSuave, fontSize: 16),
          ),
        ],
      ],
    );
  }

  Widget _resultado() => Column(
    children: [
      Expanded(
        child: ListView(
          children: [for (final r in _calibracao.resultados!) _cartao(r)],
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 80,
        child: Row(
          children: [
            Expanded(
              child: BotaoGrande(
                icone: Icons.refresh,
                rotulo: 'Repetir',
                aoTocar: _comecar,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: BotaoGrande(
                icone: Icons.check,
                rotulo: 'Salvar',
                fundo: Cores.verde,
                texto: Cores.fundo,
                aoTocar: () {
                  _controlador.mudarAjustes(
                    _calibracao.aplicarEm(_controlador.ajustes),
                  );
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _cartao(ResultadoDoSinal r) {
    int cem(double v) => (v * 100).round();
    final bom = r.regra != null && r.confundeCom.isEmpty;
    final expressao = _calibracao.regras[r.sinal]!.expressao.descricao;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Cores.painel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bom ? Cores.verde : Cores.vermelho, width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${r.sinal.nome}: $expressao',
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
            const Text(
              'A expressão ficou parecida demais com o rosto parado. O ajuste '
              'anterior continua valendo. Repita ou escolha outra expressão.',
              style: TextStyle(color: Cores.vermelho, fontSize: 16),
            ),
          if (r.confundeCom.isNotEmpty)
            Text(
              'Esta expressão também parece '
              '${r.confundeCom.map((s) => s.nome).join(' e ')}. Troque uma '
              'das duas nos ajustes.',
              style: const TextStyle(color: Cores.vermelho, fontSize: 16),
            ),
        ],
      ),
    );
  }
}
