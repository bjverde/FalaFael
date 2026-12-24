import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import 'componentes.dart';
import 'cores.dart';

/// Palavras que o app aprendeu com o uso, das mais para as menos faladas.
class TelaPalavras extends StatefulWidget {
  const TelaPalavras({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaPalavras> createState() => _TelaPalavrasState();
}

class _TelaPalavrasState extends State<TelaPalavras> {
  Controlador get _controlador => widget.controlador;

  Future<void> _esquecerTodas(int total) async {
    final sim = await confirmar(
      context,
      titulo: 'Esquecer todas as palavras?',
      texto:
          'O app vai esquecer ${total == 1 ? '1 palavra' : '$total palavras'} '
          'deste perfil. Não dá para desfazer.',
      botao: 'Esquecer todas',
    );
    if (sim && mounted) setState(_controlador.esquecerPalavras);
  }

  @override
  Widget build(BuildContext context) {
    final palavras = _controlador.sessao.vocabulario.usos.entries.toList()
      ..sort((a, b) {
        final porUso = b.value.compareTo(a.value);
        return porUso != 0 ? porUso : a.key.compareTo(b.key);
      });
    return Scaffold(
      backgroundColor: Cores.fundo,
      appBar: AppBar(
        backgroundColor: Cores.painel,
        foregroundColor: Cores.texto,
        toolbarHeight: 72,
        title: const Text('Palavras aprendidas'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  palavras.isEmpty
                      ? 'Nenhuma palavra ainda. O app aprende as palavras das '
                            'frases que ele fala.'
                      : 'Estas palavras aparecem primeiro nas sugestões. As '
                            'mais faladas ficam no começo.',
                  style: const TextStyle(color: Cores.textoSuave, fontSize: 16),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: palavras.length,
                  itemBuilder: (_, i) =>
                      _palavra(palavras[i].key, palavras[i].value),
                ),
              ),
              if (palavras.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    style: estiloDePerigo,
                    onPressed: () => _esquecerTodas(palavras.length),
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Esquecer todas'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _palavra(String palavra, int vezes) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
    decoration: BoxDecoration(
      color: Cores.painel,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            palavra,
            style: const TextStyle(color: Cores.texto, fontSize: 18),
          ),
        ),
        Text(
          vezes == 1 ? '1 vez' : '$vezes vezes',
          style: const TextStyle(color: Cores.textoSuave, fontSize: 16),
        ),
        IconButton(
          tooltip: 'Esquecer $palavra',
          color: Cores.vermelho,
          onPressed: () =>
              setState(() => _controlador.esquecerPalavra(palavra)),
          icon: const Icon(Icons.delete),
        ),
      ],
    ),
  );
}
