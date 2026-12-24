import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../casca/leitor_facial.dart';
import 'cores.dart';

/// A imagem da câmera, ou o motivo de ela não aparecer.
class ImagemDaCamera extends StatelessWidget {
  const ImagemDaCamera({super.key, required this.leitor, this.pequena = false});

  final LeitorFacial leitor;

  /// Na miniatura não cabe a mensagem de erro inteira.
  final bool pequena;

  @override
  Widget build(BuildContext context) => Center(
    child: switch (leitor.estado) {
      EstadoLeitor.iniciando => Text(
        'Abrindo a câmera...',
        textAlign: TextAlign.center,
        style: TextStyle(color: Cores.textoSuave, fontSize: pequena ? 14 : 20),
      ),
      EstadoLeitor.lendo => leitor.construirImagem(context),
      EstadoLeitor.erro when pequena => const Text(
        'Sem câmera',
        style: TextStyle(color: Cores.vermelho, fontSize: 16),
      ),
      EstadoLeitor.erro => _erro(),
    },
  );

  Widget _erro() => SingleChildScrollView(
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
              style: estiloDeBotao,
              onPressed: leitor.iniciar,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar de novo'),
            ),
            if (leitor.temOutraCamera)
              FilledButton.icon(
                style: estiloDeBotao,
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

final estiloDeBotao = FilledButton.styleFrom(
  backgroundColor: Cores.painel,
  foregroundColor: Cores.texto,
  minimumSize: const Size(48, 48),
);

/// Para o que apaga dados.
final estiloDePerigo = FilledButton.styleFrom(
  backgroundColor: Cores.vermelho,
  foregroundColor: Cores.fundo,
  minimumSize: const Size(48, 48),
);

/// Pergunta antes de apagar algo que não tem volta.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  required String botao,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: estiloDePerigo,
            onPressed: () => Navigator.pop(contexto, true),
            child: Text(botao),
          ),
        ],
      ),
    ) ??
    false;

class Etiqueta extends StatelessWidget {
  const Etiqueta(
    this.conteudo, {
    super.key,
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

/// Botão que não exige precisão: ocupa todo o espaço que recebe.
class BotaoGrande extends StatelessWidget {
  const BotaoGrande({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
    this.fundo = Cores.painel,
    this.texto = Cores.texto,
    this.corDoIcone,
    this.borda,
    this.empilhado = false,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;
  final Color fundo;
  final Color texto;
  final Color? corDoIcone;
  final Color? borda;

  /// Ícone acima do texto, para botões estreitos.
  final bool empilhado;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: borda == null
            ? BorderSide.none
            : BorderSide(color: borda!, width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        canRequestFocus: false,
        onTap: aoTocar,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Flex(
                direction: empilhado ? Axis.vertical : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icone, color: corDoIcone ?? texto, size: 32),
                  SizedBox(width: empilhado ? 0 : 14, height: 4),
                  Text(
                    rotulo,
                    style: TextStyle(
                      color: texto,
                      fontSize: empilhado ? 17 : 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Texto no maior tamanho que cabe no espaço, sem partir palavras.
class TextoAjustado extends StatelessWidget {
  const TextoAjustado(
    this.texto, {
    super.key,
    this.maximo = 400,
    this.minimo = 18,
    this.alinhamento = TextAlign.center,
    this.comCursor = false,
    this.cor = Cores.texto,
  });

  final String texto;
  final double maximo;
  final double minimo;
  final TextAlign alinhamento;
  final bool comCursor;
  final Color cor;

  /// Tamanho em que a palavra mais larga ocupa a linha toda.
  double _limiteDaPalavra(BuildContext context, BoxConstraints espaco) {
    const referencia = 100.0;
    var maisLarga = 1.0;
    for (final palavra in texto.split(' ')) {
      final pintor = TextPainter(
        text: TextSpan(
          text: comCursor ? '$palavra|' : palavra,
          style: DefaultTextStyle.of(context).style
              .copyWith(fontSize: referencia, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      maisLarga = max(maisLarga, pintor.width);
      pintor.dispose();
    }
    // A folga cobre os arredondamentos da fonte.
    return espaco.maxWidth / maisLarga * referencia * 0.97;
  }

  @override
  Widget build(BuildContext context) {
    TextSpan trecho(double tamanho) => TextSpan(
      style: DefaultTextStyle.of(context).style.copyWith(
        color: cor,
        fontSize: tamanho,
        height: 1.15,
        fontWeight: FontWeight.bold,
      ),
      children: [
        TextSpan(text: texto),
        if (comCursor)
          const TextSpan(
            text: '|',
            style: TextStyle(color: Cores.verde),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, espaco) {
        bool cabe(double tamanho) {
          final pintor = TextPainter(
            text: trecho(tamanho),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: espaco.maxWidth);
          final ok = pintor.height <= espaco.maxHeight;
          pintor.dispose();
          return ok;
        }

        var menor = minimo;
        var maior = max(minimo, min(maximo, _limiteDaPalavra(context, espaco)));
        while (maior - menor > 1) {
          final meio = (menor + maior) / 2;
          cabe(meio) ? menor = meio : maior = meio;
        }
        // Se nem o menor tamanho couber, aparece o fim da frase.
        return SingleChildScrollView(
          reverse: true,
          child: SizedBox(
            width: double.infinity,
            child: Text.rich(
              trecho(menor),
              textAlign: alinhamento,
              textScaler: TextScaler.noScaling,
            ),
          ),
        );
      },
    );
  }
}
