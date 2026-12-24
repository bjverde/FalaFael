import 'package:material_ui/material_ui.dart';

import '../casca/leitor_facial.dart';
import '../nucleo/leitura_facial.dart';
import 'cores.dart';
import 'nomes.dart';

/// Primeiro marco da POC: a câmera e o valor de cada expressão, ao vivo.
class TelaPainel extends StatefulWidget {
  const TelaPainel({super.key, required this.leitor});

  final LeitorFacial leitor;

  @override
  State<TelaPainel> createState() => _TelaPainelState();
}

class _TelaPainelState extends State<TelaPainel> {
  final _picos = Picos();
  LeituraFacial? _ultima;

  @override
  void initState() {
    super.initState();
    widget.leitor.addListener(_aoMudar);
    widget.leitor.iniciar();
  }

  @override
  void dispose() {
    widget.leitor.removeListener(_aoMudar);
    super.dispose();
  }

  void _aoMudar() {
    final leitura = widget.leitor.leitura;
    if (leitura != null && !identical(leitura, _ultima)) {
      _picos.registrar(leitura);
    }
    setState(() => _ultima = leitura);
  }

  @override
  Widget build(BuildContext context) {
    final leitor = widget.leitor;
    final detectado = _ultima?.rostoDetectado ?? false;
    final corDaBorda = detectado ? Cores.verde : Cores.painel;
    return Scaffold(
      backgroundColor: Cores.fundo,
      body: Container(
        decoration: BoxDecoration(
          border: Border.all(color: corDaBorda, width: 8),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  Expanded(child: _areaDaCamera(leitor, detectado, corDaBorda)),
                  const SizedBox(height: 16),
                  _cartoes(),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: _listaCompleta()),
          ],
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
          Positioned.fill(
            child: Center(
              child: switch (leitor.estado) {
                EstadoLeitor.iniciando => const Text(
                  'Abrindo a câmera...',
                  style: TextStyle(color: Cores.textoSuave, fontSize: 20),
                ),
                EstadoLeitor.erro => _erro(leitor),
                EstadoLeitor.lendo => leitor.construirImagem(context),
              },
            ),
          ),
          if (lendo) ...[
            Positioned(
              left: 12,
              top: 12,
              child: _Etiqueta(
                detectado ? 'Rosto detectado' : 'Rosto perdido',
                fundo: detectado ? Cores.verde : Cores.vermelho,
                texto: Cores.fundo,
              ),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: _Etiqueta(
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

  Widget _erro(LeitorFacial leitor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SelectableText(
            leitor.mensagemDeErro ?? 'Erro desconhecido.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Cores.texto, fontSize: 18),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                style: _estiloBotao,
                onPressed: leitor.iniciar,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar de novo'),
              ),
              if (leitor.temOutraCamera)
                FilledButton.icon(
                  style: _estiloBotao,
                  onPressed: leitor.trocarCamera,
                  icon: const Icon(Icons.cameraswitch),
                  label: const Text('Trocar câmera'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cartoes() {
    final valores = _ultima?.valores ?? const <String, double>{};
    Widget cartao(ExpressaoCandidata c) => Expanded(
      child: _Cartao(
        candidata: c,
        valor: c.valorEm(valores),
        pico: _picos.daCandidata(c),
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < candidatas.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              cartao(candidatas[i]),
              const SizedBox(width: 12),
              cartao(candidatas[i + 1]),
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

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(
    this.conteudo, {
    this.fundo = Cores.painel,
    this.texto = Cores.texto,
  });

  final String conteudo;
  final Color fundo;
  final Color texto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: fundo,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      conteudo,
      style: TextStyle(color: texto, fontWeight: FontWeight.w600),
    ),
  );
}

class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.candidata,
    required this.valor,
    required this.pico,
  });

  final ExpressaoCandidata candidata;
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    candidata.sinal,
                    style: const TextStyle(
                      color: Cores.texto,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    candidata.descricao,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Cores.textoSuave,
                      fontSize: 13,
                    ),
                  ),
                ],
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
