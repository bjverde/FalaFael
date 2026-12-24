import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../nucleo/ajustes.dart';
import 'componentes.dart';
import 'cores.dart';

/// Edição das frases prontas, por quem ajuda a pessoa.
class TelaFrases extends StatefulWidget {
  const TelaFrases({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaFrases> createState() => _TelaFrasesState();
}

class _TelaFrasesState extends State<TelaFrases> {
  final _texto = TextEditingController();

  List<String> get _frases => widget.controlador.ajustes.frases;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _guardar(List<String> novas) => setState(() {
    final ajustes = widget.controlador.ajustes;
    widget.controlador.mudarAjustes(ajustes.comFrases(novas));
  });

  void _acrescentar() {
    _guardar([..._frases, _texto.text]);
    _texto.clear();
  }

  void _subir(int i) {
    final novas = [..._frases];
    novas.insert(i - 1, novas.removeAt(i));
    _guardar(novas);
  }

  @override
  Widget build(BuildContext context) {
    final cheia = _frases.length >= Ajustes.maximoDeFrases;
    return Scaffold(
      backgroundColor: Cores.fundo,
      appBar: AppBar(
        backgroundColor: Cores.painel,
        foregroundColor: Cores.texto,
        toolbarHeight: 72,
        title: const Text('Frases prontas'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'A varredura passa pelas frases nesta ordem. Deixe as mais '
                'usadas no começo.',
                style: TextStyle(color: Cores.textoSuave, fontSize: 16),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _texto,
                      enabled: !cheia,
                      maxLength: Ajustes.tamanhoDaFrase,
                      style: const TextStyle(color: Cores.texto, fontSize: 18),
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: cheia
                            ? 'A lista chegou ao limite'
                            : 'Nova frase',
                      ),
                      onSubmitted: (_) => _acrescentar(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    style: estiloDeBotao,
                    onPressed: cheia ? null : _acrescentar,
                    child: const Text('Incluir'),
                  ),
                ],
              ),
              for (final (i, frase) in _frases.indexed)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Cores.painel,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          frase,
                          style: const TextStyle(
                            color: Cores.texto,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Subir',
                        color: Cores.texto,
                        onPressed: i == 0 ? null : () => _subir(i),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      IconButton(
                        tooltip: 'Tirar',
                        color: Cores.vermelho,
                        onPressed: () => _guardar([..._frases]..removeAt(i)),
                        icon: const Icon(Icons.delete),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
