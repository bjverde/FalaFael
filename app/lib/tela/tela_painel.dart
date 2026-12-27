import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../casca/leitor_facial.dart';
import '../nucleo/leitura_facial.dart';
import '../nucleo/registro.dart';
import 'componentes.dart';
import 'cores.dart';
import 'nomes.dart';

/// Medição: a câmera, o valor de cada expressão ao vivo e o teste dos sinais.
class TelaPainel extends StatefulWidget {
  const TelaPainel({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaPainel> createState() => _TelaPainelState();
}

class _TelaPainelState extends State<TelaPainel> {
  final _picos = Picos();
  LeituraFacial? _ultima;
  Anotacao? _ultimoSinal;
  bool _marcado = false;
  int _reconhecidos = 0;
  int _enganos = 0;
  String? _caminho;

  Controlador get _controlador => widget.controlador;

  @override
  void initState() {
    super.initState();
    _controlador.emprestarLeituras(_aoLer);
    _controlador.leitor.addListener(_aoMudar);
    _controlador.armazenamento.caminhoDoRegistro().then((c) {
      if (mounted) setState(() => _caminho = c);
    });
  }

  @override
  void dispose() {
    _controlador.leitor.removeListener(_aoMudar);
    _controlador.devolverLeituras(_aoLer);
    super.dispose();
  }

  void _aoMudar() => setState(() => _ultima = _controlador.leitor.leitura);

  void _aoLer(LeituraFacial leitura, Duration agora) {
    _picos.registrar(leitura);
    final evento = _controlador.detector.processar(leitura, agora);
    if (evento == null) return;
    _controlador.voz.falar(
      _controlador.ajustes.nomeDo(evento.sinal).toLowerCase(),
    );
    _ultimoSinal = _controlador.anotar(
      TipoDeRegistro.sinal,
      evento.sinal,
      emTeste: true,
    );
    _marcado = false;
    _reconhecidos++;
  }

  void _marcarEngano() {
    final ultimo = _ultimoSinal;
    if (ultimo == null || _marcado) return;
    _controlador.armazenamento.anotar(ultimo.comoFalsoPositivo());
    setState(() {
      _marcado = true;
      _enganos++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final leitor = _controlador.leitor;
    final detectado = _ultima?.rostoDetectado ?? false;
    final corDaBorda = detectado ? Cores.verde : Cores.painel;
    return Scaffold(
      backgroundColor: Cores.fundo,
      appBar: AppBar(
        backgroundColor: Cores.painel,
        foregroundColor: Cores.texto,
        toolbarHeight: 56,
        title: const Text('Medir e testar'),
      ),
      body: Container(
        decoration: BoxDecoration(
          border: Border.all(color: corDaBorda, width: 8),
        ),
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, espaco) {
            if (espaco.maxWidth < 700) {
              return ListView(
                children: [
                  SizedBox(
                    height: 240,
                    child: _areaDaCamera(leitor, detectado, corDaBorda),
                  ),
                  const SizedBox(height: 12),
                  _teste(),
                  const SizedBox(height: 12),
                  _cartoes(porLinha: 2),
                  const SizedBox(height: 12),
                  SizedBox(height: 480, child: _listaCompleta()),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      Expanded(
                        child: _areaDaCamera(leitor, detectado, corDaBorda),
                      ),
                      const SizedBox(height: 12),
                      _teste(),
                      const SizedBox(height: 12),
                      _cartoes(porLinha: 3),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: _listaCompleta()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _areaDaCamera(LeitorFacial leitor, bool detectado, Color borda) {
    final lendo = leitor.estado == EstadoLeitor.lendo;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Cores.camera,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borda, width: 4),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: ImagemDaCamera(leitor: leitor)),
          if (lendo) ...[
            Positioned(
              left: 12,
              top: 12,
              child: Etiqueta(
                detectado ? 'Rosto detectado' : 'Rosto perdido',
                fundo: detectado ? Cores.verde : Cores.vermelho,
                texto: Cores.fundo,
              ),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: Etiqueta(
                '${leitor.leiturasPorSegundo.toStringAsFixed(0)} leituras/s'
                '  •  atraso ${_ultima?.latencia.inMilliseconds ?? 0} ms',
              ),
            ),
            if (leitor.temOutraCamera)
              Positioned(
                right: 12,
                top: 12,
                child: FilledButton.icon(
                  style: _estiloBotao,
                  onPressed: leitor.trocarCamera,
                  icon: const Icon(Icons.cameraswitch),
                  label: const Text('Trocar câmera'),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _teste() {
    final ultimo = _ultimoSinal;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Cores.painel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Último sinal: ${ultimo == null ? 'nenhum' : _controlador.ajustes.nomeDo(ultimo.sinal)}',
                  style: const TextStyle(
                    color: Cores.texto,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Reconhecidos: $_reconhecidos  •  Enganos: $_enganos',
                  style: const TextStyle(color: Cores.textoSuave),
                ),
                if (_caminho case final caminho?)
                  SelectableText(
                    'Registro: $caminho',
                    maxLines: 1,
                    style: const TextStyle(
                      color: Cores.textoSuave,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Cores.vermelho,
              foregroundColor: Cores.fundo,
              minimumSize: const Size(48, 56),
            ),
            onPressed: ultimo == null || _marcado ? null : _marcarEngano,
            child: Text(_marcado ? 'Marcado' : 'Foi sem querer'),
          ),
        ],
      ),
    );
  }

  Widget _cartoes({required int porLinha}) {
    final valores = _ultima?.valores ?? const <String, double>{};
    Widget cartao(Expressao e) => Expanded(
      child: _Cartao(
        expressao: e,
        valor: e.valorEm(valores),
        pico: _picos.daExpressao(e),
      ),
    );
    const expressoes = Expressao.values;
    return Column(
      children: [
        for (var i = 0; i < expressoes.length; i += porLinha) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              for (var j = i; j < i + porLinha; j++) ...[
                if (j > i) const SizedBox(width: 12),
                cartao(expressoes[j]),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _listaCompleta() {
    final valores = _ultima?.valores ?? const <String, double>{};
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Cores.painel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Todas as expressões',
                  style: TextStyle(
                    color: Cores.texto,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Cores.verde),
                onPressed: () => setState(_picos.zerar),
                child: const Text('Zerar picos'),
              ),
            ],
          ),
          const Text(
            'Valor atual e maior valor visto (risco branco), de 0 a 100',
            style: TextStyle(color: Cores.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: [
                for (final MapEntry(key: nome, value: rotulo)
                    in nomesEmPortugues.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10, right: 12),
                    child: _Linha(
                      rotulo: rotulo,
                      valor: valores[nome] ?? 0,
                      pico: _picos.daBlendshape(nome),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static final _estiloBotao = FilledButton.styleFrom(
    backgroundColor: Cores.painel,
    foregroundColor: Cores.texto,
    minimumSize: const Size(48, 48),
  );
}

String _porcento(double v) => (v * 100).round().toString();

class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.expressao,
    required this.valor,
    required this.pico,
  });

  final Expressao expressao;
  final double valor;
  final double pico;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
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
                // Duas linhas sempre, para os cartões terem a mesma altura.
                '${expressao.descricao}\n',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Cores.texto,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              _porcento(valor),
              style: const TextStyle(
                color: Cores.verde,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _Barra(valor: valor, pico: pico, altura: 12),
        const SizedBox(height: 4),
        Text(
          'Maior valor: ${_porcento(pico)}',
          style: const TextStyle(color: Cores.textoSuave, fontSize: 12),
        ),
      ],
    ),
  );
}

class _Linha extends StatelessWidget {
  const _Linha({required this.rotulo, required this.valor, required this.pico});

  final String rotulo;
  final double valor;
  final double pico;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              rotulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Cores.texto, fontSize: 13),
            ),
          ),
          Text(
            _porcento(valor),
            style: const TextStyle(color: Cores.texto, fontSize: 13),
          ),
        ],
      ),
      const SizedBox(height: 2),
      _Barra(valor: valor, pico: pico, altura: 6),
    ],
  );
}

class _Barra extends StatelessWidget {
  const _Barra({required this.valor, required this.pico, required this.altura});

  final double valor;
  final double pico;
  final double altura;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(double.infinity, altura),
    painter: _PintorDeBarra(valor, pico),
  );
}

class _PintorDeBarra extends CustomPainter {
  _PintorDeBarra(this.valor, this.pico);

  final double valor;
  final double pico;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = Cores.fundo;
    final raio = Radius.circular(size.height / 2);
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, raio));
    canvas.drawRect(Offset.zero & size, tinta);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width * valor, size.height),
      tinta..color = Cores.verde,
    );
    if (pico > 0) {
      final x = (size.width * pico).clamp(3.0, size.width);
      canvas.drawRect(
        Rect.fromLTWH(x - 3, 0, 3, size.height),
        tinta..color = Cores.texto,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorDeBarra antigo) =>
      antigo.valor != valor || antigo.pico != pico;
}
