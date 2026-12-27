import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../nucleo/leitura_facial.dart';
import '../nucleo/sessao.dart';
import '../nucleo/sinais.dart';
import 'cores.dart';

/// O manual do funcionamento básico, para ler sem internet. O texto completo
/// está em docs/manual.md; uma mudança em um pede a mesma mudança no outro.
class TelaAjuda extends StatefulWidget {
  const TelaAjuda({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaAjuda> createState() => _TelaAjudaState();
}

class _TelaAjudaState extends State<TelaAjuda> {
  final _rolagem = ScrollController();
  bool _saindo = false;

  Controlador get _controlador => widget.controlador;

  @override
  void initState() {
    super.initState();
    _controlador.emprestarLeituras(_aoLer);
  }

  @override
  void dispose() {
    _controlador.devolverLeituras(_aoLer);
    _rolagem.dispose();
    super.dispose();
  }

  void _aoLer(LeituraFacial leitura, Duration agora) {
    final detector = _controlador.detector;
    final evento = detector.processar(leitura, agora);
    if (_saindo) return;
    if (evento?.sinal == Sinal.sim) _rolar(1);
    if (evento?.sinal == Sinal.nao) _rolar(-1);
    if (detector.mantidoPor(Sinal.voltar) <
        _controlador.ajustes.tempos.ativar) {
      return;
    }
    _saindo = true;
    Navigator.pop(context);
  }

  /// Quase uma tela por vez, para a última linha lida continuar visível.
  void _rolar(int sentido) {
    final posicao = _rolagem.position;
    unawaited(
      _rolagem.animateTo(
        (posicao.pixels + sentido * posicao.viewportDimension * 0.8).clamp(
          0,
          max(0, posicao.maxScrollExtent),
        ),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      ),
    );
  }

  static String _segundos(Duration tempo) {
    final s = tempo.inMilliseconds / 1000;
    final numero = s == s.roundToDouble()
        ? s.toStringAsFixed(0)
        : s.toString().replaceAll('.', ',');
    return '$numero ${s == 1 ? 'segundo' : 'segundos'}';
  }

  @override
  Widget build(BuildContext context) {
    final ajustes = _controlador.ajustes;
    final segurar = _segundos(ajustes.tempos.ativar);
    final ajuda = _segundos(Sessao.segurarParaAjuda);
    final espaco = ajustes.atalho == DestinoDoAtalho.espaco;

    Widget comando(Sinal sinal, String nome, String oQueFaz) {
      final emUso = ajustes.regras[sinal]?.expressao;
      final padrao = regrasPadrao[sinal]!.expressao;
      return _Cartao(
        titulo: nome,
        destaque: switch (emUso) {
          null => 'Desligado. Na configuração padrão: ${padrao.descricao}',
          final e when e == padrao => e.descricao,
          final e =>
            '${e.descricao} (na configuração padrão: '
                '${padrao.descricao.toLowerCase()})',
        },
        texto: oQueFaz,
      );
    }

    return Scaffold(
      backgroundColor: Cores.fundo,
      appBar: AppBar(
        backgroundColor: Cores.painel,
        foregroundColor: Cores.texto,
        toolbarHeight: 72,
        title: const Text('Ajuda: como usar'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            controller: _rolagem,
            padding: const EdgeInsets.all(16),
            children: [
              _Texto(
                'Para ler só com o rosto: SIM desce, NÃO sobe, e segurar o '
                'VOLTAR por $segurar fecha a ajuda.',
              ),
              const _Titulo('Os comandos'),
              comando(
                Sinal.sim,
                'SIM',
                'Escolhe a opção em verde. Segurar por $segurar ativa o app ou '
                    'para o alarme.',
              ),
              comando(
                Sinal.nao,
                'NÃO',
                'Volta a marca verde uma opção. Logo depois de uma escolha, '
                    'desfaz a escolha.'
                    '${ajustes.podePedirAjudaPorGesto ? ' Segurar por $ajuda '
                              'pede ajuda.' : ''}',
              ),
              comando(
                Sinal.voltar,
                'VOLTAR ou APAGAR',
                'Nas letras, apaga a última letra ou a palavra sugerida. Nos '
                    'grupos, nas frases e no menu, volta às letras. Segurar por '
                    '$segurar desativa o app, sem apagar nada.',
              ),
              comando(
                Sinal.atalho,
                espaco || ajustes.atalho == DestinoDoAtalho.desligado
                    ? 'ESPAÇO'
                    : 'ATALHO: ${ajustes.atalho.nome}',
                espaco || ajustes.atalho == DestinoDoAtalho.desligado
                    ? 'Termina a palavra e começa outra. O APAGAR desfaz.'
                    : 'Leva a marca verde até lá. Para escolher, faça SIM.',
              ),
              comando(
                Sinal.falar,
                'FALAR',
                'Fala a frase em voz alta, a qualquer momento. Depois, SIM '
                    'repete, NÃO começa outra frase e VOLTAR continua a mesma.',
              ),
              const _Texto(
                'Para trocar o movimento de um comando, abra Ajustes e toque em '
                '"Movimento do rosto", no comando desejado.',
              ),
              const _Texto(
                'Relaxe o rosto entre um movimento e outro. Cada movimento vale '
                'uma vez só, até o rosto voltar ao normal.',
              ),
              const _Titulo('Primeiro uso'),
              _Texto(
                '1. Fique de frente para a câmera até aparecer "Rosto '
                'detectado".\n'
                '2. Segure o SIM por $segurar. A tela fica verde, e as opções '
                'começam a passar.\n'
                '3. Quando a letra O ficar verde, faça SIM. Faça o mesmo com a '
                'letra I.\n'
                '4. Faça o movimento de FALAR, ou espere FALAR ficar verde e faça '
                'SIM. O app fala "oi".\n\n'
                'Se um movimento falhar ou valer sem querer, abra Ajustes > '
                'Calibrar.',
              ),
              const _Titulo('O que passa na tela'),
              const _Cartao(
                titulo: 'Letras e palavras sugeridas',
                texto: 'Faça SIM na letra ou na palavra que ficar verde.',
              ),
              const _Cartao(
                titulo: 'FALAR',
                texto: 'Faça SIM para o app falar a frase.',
              ),
              const _Cartao(
                titulo: 'FRASES',
                texto:
                    'Aparece antes da primeira letra. Faça SIM, espere a frase '
                    'e faça SIM de novo.',
              ),
              const _Cartao(
                titulo: 'MENU',
                texto:
                    'Leva a pedir ajuda, mudar a velocidade, calibrar, abrir os '
                    'ajustes ou este manual e desativar.',
              ),
              const _Titulo('A ordem das letras'),
              _Texto(
                'Em uso agora: ${ajustes.criterio.nome.toLowerCase()}. Para '
                'trocar, abra Ajustes > Ordem e grupos das letras.',
              ),
              const _Cartao(
                titulo: 'Mais prováveis',
                texto:
                    'Primeiro as letras mais usadas em português: A, E, O, S, '
                    'R, I... É a configuração padrão.',
              ),
              const _Cartao(
                titulo: 'Vogais e consoantes',
                texto:
                    'Primeiro as cinco vogais e depois as consoantes, cada '
                    'parte das mais para as menos usadas.',
              ),
              const _Texto(
                'Depois da primeira letra, a ordem muda conforme a palavra que '
                'está sendo escrita. Com "Escolher o grupo e depois a letra" '
                'ligado, as letras são divididas de cinco em cinco, nessa mesma '
                'ordem.',
              ),
              const _Titulo('Em espera e emergência'),
              _Texto(
                'Sem nenhum movimento por '
                '${_segundos(ajustes.tempos.dormir)}, o app volta a dormir e '
                'guarda a frase. O botão Emergência toca um alarme e fala '
                '"${Sessao.pedidoDeAjuda}" até alguém parar ou até a pessoa '
                'segurar o SIM por $segurar.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      texto,
      style: const TextStyle(
        color: Cores.verde,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _Texto extends StatelessWidget {
  const _Texto(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      texto,
      style: const TextStyle(color: Cores.texto, fontSize: 18, height: 1.4),
    ),
  );
}

class _Cartao extends StatelessWidget {
  const _Cartao({required this.titulo, required this.texto, this.destaque});

  final String titulo;

  /// O movimento do rosto.
  final String? destaque;
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Cores.painel,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            color: Cores.texto,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (destaque case final d?)
          Text(d, style: const TextStyle(color: Cores.verde, fontSize: 18)),
        Text(
          texto,
          style: const TextStyle(
            color: Cores.textoSuave,
            fontSize: 17,
            height: 1.35,
          ),
        ),
      ],
    ),
  );
}
