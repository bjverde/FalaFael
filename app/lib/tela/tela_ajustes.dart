import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../nucleo/ajustes.dart';
import '../nucleo/leitura_facial.dart';
import '../nucleo/sessao.dart';
import '../nucleo/sinais.dart';
import '../nucleo/varredura.dart';
import '../nucleo/voz.dart';
import 'componentes.dart';
import 'cores.dart';
import 'tela_ajuda.dart';
import 'tela_calibracao.dart';
import 'tela_frases.dart';
import 'tela_painel.dart';
import 'tela_palavras.dart';
import 'tela_perfis.dart';

/// Ajustes de tempo e de sinais. Tudo é guardado no aparelho na hora.
class TelaAjustes extends StatefulWidget {
  const TelaAjustes({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaAjustes> createState() => _TelaAjustesState();
}

class _TelaAjustesState extends State<TelaAjustes> {
  bool _saindo = false;

  /// Um VOLTAR que já vinha de antes, como o que fechou a tela de cima, não pode
  /// fechar também esta.
  bool _esperarSoltar = true;

  Controlador get _controlador => widget.controlador;
  Ajustes get _ajustes => _controlador.ajustes;

  @override
  void initState() {
    super.initState();
    _controlador.emprestarLeituras(_aoLer);
  }

  @override
  void dispose() {
    _controlador.devolverLeituras(_aoLer);
    super.dispose();
  }

  /// Aqui o rosto só serve para sair, para quem entrou pelo menu da varredura.
  void _aoLer(LeituraFacial leitura, Duration agora) {
    // Com outra tela por cima, como a de frases, alguém está digitando.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final detector = _controlador.detector..processar(leitura, agora);
    final mantido = detector.mantidoPor(Sinal.voltar);
    if (mantido == Duration.zero) _esperarSoltar = false;
    if (_saindo || _esperarSoltar || mantido < _ajustes.tempos.ativar) return;
    _saindo = true;
    Navigator.pop(context);
  }

  void _mudar(Ajustes novos) =>
      setState(() => _controlador.mudarAjustes(novos));

  void _mudarCriterio(int passo) {
    const todos = CriterioDasLetras.values;
    _mudar(
      _ajustes.comCriterio(
        todos[(_ajustes.criterio.index + passo) % todos.length],
      ),
    );
  }

  Future<void> _abrir(Widget tela) async {
    _esperarSoltar = true;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => tela),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tempos = _ajustes.tempos;
    return Scaffold(
      backgroundColor: Cores.fundo,
      appBar: AppBar(
        backgroundColor: Cores.painel,
        foregroundColor: Cores.texto,
        toolbarHeight: 72,
        title: const Text('Ajustes'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SizedBox(
                height: 96,
                child: Row(
                  children: [
                    Expanded(
                      child: BotaoGrande(
                        icone: Icons.face,
                        rotulo: 'Calibrar',
                        empilhado: true,
                        fundo: Cores.verde,
                        texto: Cores.fundo,
                        aoTocar: () =>
                            _abrir(TelaCalibracao(controlador: _controlador)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BotaoGrande(
                        icone: Icons.help_outline,
                        rotulo: 'Ajuda',
                        empilhado: true,
                        aoTocar: () =>
                            _abrir(TelaAjuda(controlador: _controlador)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BotaoGrande(
                        icone: Icons.bar_chart,
                        rotulo: 'Medir e testar',
                        empilhado: true,
                        aoTocar: () =>
                            _abrir(TelaPainel(controlador: _controlador)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Para voltar sem usar as mãos, segure: '
                '${_ajustes.regras[Sinal.voltar]!.expressao.descricao.toLowerCase()}.',
                style: const TextStyle(color: Cores.textoSuave, fontSize: 16),
              ),
              const SizedBox(height: 12),
              _Linha(
                rotulo: 'Perfil: ${_controlador.perfis.atual.nome}',
                controle: FilledButton(
                  style: estiloDeBotao,
                  onPressed: () =>
                      _abrir(TelaPerfis(controlador: _controlador)),
                  child: const Text('Trocar'),
                ),
              ),
              _titulo('Tempos'),
              _tempo(
                'Tempo em cada letra',
                tempos.passo,
                const Duration(milliseconds: 250),
                Ajustes.limitesDoPasso,
                (d) => _ajustes.comTempos(passo: d),
              ),
              _tempo(
                'Segurar para ativar ou desativar',
                tempos.ativar,
                const Duration(milliseconds: 500),
                Ajustes.limitesDeAtivar,
                (d) => _ajustes.comTempos(ativar: d),
              ),
              _tempo(
                'Dormir sem uso depois de',
                tempos.dormir,
                const Duration(seconds: 30),
                Ajustes.limitesDeDormir,
                (d) => _ajustes.comTempos(dormir: d),
              ),
              _Linha(
                rotulo:
                    _ajustes.regras[Sinal.nao]!.expressao ==
                        Expressao.fecharOlhos
                    ? 'Segurar o NÃO por 3 segundos pede ajuda (não funciona '
                          'com fechar os olhos)'
                    : 'Segurar o NÃO por 3 segundos pede ajuda',
                controle: Switch(
                  value: _ajustes.podePedirAjudaPorGesto,
                  activeTrackColor: Cores.verde,
                  onChanged:
                      _ajustes.regras[Sinal.nao]!.expressao ==
                          Expressao.fecharOlhos
                      ? null
                      : (v) => _mudar(_ajustes.comTempos(ajudaPorGesto: v)),
                ),
              ),
              _titulo('Voz'),
              _Linha(
                rotulo: 'Falar cada letra da varredura',
                controle: Switch(
                  value: tempos.falarLetras,
                  activeTrackColor: Cores.verde,
                  onChanged: (v) => _mudar(_ajustes.comTempos(falarLetras: v)),
                ),
              ),
              ..._voz(),
              _titulo('Frases e palavras'),
              _Linha(
                rotulo: 'Frases prontas: ${_ajustes.frases.length}',
                controle: FilledButton(
                  style: estiloDeBotao,
                  onPressed: () =>
                      _abrir(TelaFrases(controlador: _controlador)),
                  child: const Text('Editar'),
                ),
              ),
              _Linha(
                rotulo: 'Mudar a ordem conforme o que já foi escrito',
                controle: Switch(
                  value: _ajustes.preverLetras,
                  activeTrackColor: Cores.verde,
                  onChanged: (v) => _mudar(_ajustes.comPrevisao(v)),
                ),
              ),
              _Linha(
                rotulo: 'Ordem e grupos das letras',
                controle: _Passos(
                  valor: _ajustes.criterio.nome,
                  largura: 170,
                  icones: const (Icons.chevron_left, Icons.chevron_right),
                  aoDiminuir: () => _mudarCriterio(-1),
                  aoAumentar: () => _mudarCriterio(1),
                ),
              ),
              _Linha(
                rotulo: 'Escolher o grupo e depois a letra',
                controle: Switch(
                  value: _ajustes.porGrupos,
                  activeTrackColor: Cores.verde,
                  onChanged: (v) => _mudar(_ajustes.comGrupos(v)),
                ),
              ),
              _Linha(
                rotulo: 'O que o quarto sinal faz',
                controle: _Passos(
                  valor: _ajustes.atalho.nome,
                  largura: 120,
                  icones: const (Icons.chevron_left, Icons.chevron_right),
                  aoDiminuir: () => _mudarAtalho(-1),
                  aoAumentar: () => _mudarAtalho(1),
                ),
              ),
              _Linha(
                rotulo: 'FALAR com um movimento do rosto',
                controle: Switch(
                  value: _ajustes.falarPorGesto,
                  activeTrackColor: Cores.verde,
                  onChanged: (v) => _mudar(_ajustes.comFalar(v)),
                ),
              ),
              _Linha(
                rotulo: 'Sugerir palavras',
                controle: Switch(
                  value: _ajustes.sugerirPalavras,
                  activeTrackColor: Cores.verde,
                  onChanged: (v) => _mudar(_ajustes.comSugestoes(v)),
                ),
              ),
              _Linha(
                rotulo:
                    'Palavras aprendidas: '
                    '${_controlador.sessao.vocabulario.usos.length}',
                controle: FilledButton(
                  style: estiloDeBotao,
                  onPressed: () =>
                      _abrir(TelaPalavras(controlador: _controlador)),
                  child: const Text('Ver'),
                ),
              ),
              for (final sinal in _ajustes.regras.keys) ..._sinal(sinal),
              const SizedBox(height: 24),
              Align(
                child: TextButton(
                  style: TextButton.styleFrom(foregroundColor: Cores.vermelho),
                  // As frases foram escritas pela pessoa, então ficam.
                  onPressed: () =>
                      _mudar(const Ajustes().comFrases(_ajustes.frases)),
                  child: const Text('Voltar os ajustes ao valor inicial'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _mudarAtalho(int passo) {
    const todos = DestinoDoAtalho.values;
    final novo = todos[(_ajustes.atalho.index + passo) % todos.length];
    _mudar(_ajustes.comAtalho(novo));
  }

  /// Muda a voz e fala uma amostra, para a pessoa ouvir a diferença.
  void _mudarVoz(AjustesDaVoz nova) {
    _mudar(_ajustes.comVoz(nova));
    _ouvirAmostra();
  }

  void _ouvirAmostra() => _controlador.voz.falar('Olá! Esta é a minha voz.');

  List<Widget> _voz() {
    final voz = _ajustes.voz;
    final vozes = _controlador.voz.vozes;
    final escolhida = max(0, vozes.indexWhere((v) => v.nome == voz.nome));
    void trocar(int passo) => _mudarVoz(
      voz.copiar(nome: vozes[(escolhida + passo) % vozes.length].nome),
    );
    String rotulo(VozInstalada v) => [
      v.nome.replaceFirst('Microsoft ', ''),
      if (v.genero != GeneroDaVoz.desconhecido) v.genero.nome,
      if (!v.doBrasil) v.idioma,
    ].join(', ');
    Widget nivel(
      String rotulo,
      double valor,
      AjustesDaVoz Function(double) mudar,
    ) => _Linha(
      rotulo: rotulo,
      controle: _Passos(
        valor: '${(valor * 100).round()}%',
        aoDiminuir: () => _mudarVoz(mudar(valor - 0.1)),
        aoAumentar: () => _mudarVoz(mudar(valor + 0.1)),
      ),
    );
    return [
      if (vozes.isNotEmpty)
        _Linha(
          rotulo: 'Voz (${escolhida + 1} de ${vozes.length})',
          controle: _Passos(
            valor: rotulo(vozes[escolhida]),
            largura: 210,
            icones: const (Icons.chevron_left, Icons.chevron_right),
            aoDiminuir: () => trocar(-1),
            aoAumentar: () => trocar(1),
          ),
        ),
      if (faltaVoz(vozes) case final falta?)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            falta,
            style: const TextStyle(color: Cores.textoSuave, fontSize: 15),
          ),
        ),
      nivel('Volume da voz', voz.volume, (v) => voz.copiar(volume: v)),
      nivel('Tom, do grave ao agudo', voz.tom, (v) => voz.copiar(tom: v)),
      nivel(
        'Velocidade da fala',
        voz.velocidade,
        (v) => voz.copiar(velocidade: v),
      ),
      _Linha(
        rotulo: _controlador.voz.aviso ?? 'Amostra da voz',
        controle: FilledButton(
          style: estiloDeBotao,
          onPressed: _ouvirAmostra,
          child: const Text('Testar'),
        ),
      ),
    ];
  }

  String _nomeDoComando(Sinal sinal) =>
      sinal == Sinal.voltar ? 'VOLTAR / APAGAR' : _ajustes.nomeDo(sinal);

  Future<void> _escolherExpressao(Sinal sinal) async {
    final escolhida = await showDialog<Expressao>(
      context: context,
      builder: (contexto) => SimpleDialog(
        title: Text('Movimento para ${_nomeDoComando(sinal)}'),
        children: [
          for (final e in Expressao.values)
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              onPressed: () => Navigator.pop(contexto, e),
              child: Text(switch (_ajustes.quemUsa(e)) {
                null => e.descricao,
                final dono when dono == sinal => '${e.descricao} (atual)',
                final dono =>
                  '${e.descricao} (troca com ${_nomeDoComando(dono)})',
              }, style: const TextStyle(fontSize: 18)),
            ),
        ],
      ),
    );
    if (escolhida != null && mounted) {
      _mudar(_ajustes.comExpressao(sinal, escolhida));
    }
  }

  List<Widget> _sinal(Sinal sinal) {
    final regra = _ajustes.regras[sinal]!;
    return [
      _titulo('Comando ${_nomeDoComando(sinal)}'),
      _Linha(
        rotulo: 'Movimento do rosto',
        controle: FilledButton.icon(
          style: estiloDeBotao,
          onPressed: () => _escolherExpressao(sinal),
          icon: const Icon(Icons.edit),
          label: Text(regra.expressao.descricao),
        ),
      ),
      _Linha(
        rotulo: 'Força necessária (0 a 100)',
        controle: _Passos(
          valor: (regra.limiar * 100).round().toString(),
          aoDiminuir: () =>
              // Um pouco abaixo, para de 20 ir a 19 e não a 15.
              _mudar(
                _ajustes.comLimiar(
                  sinal,
                  regra.limiar - Ajustes.passoDoLimiar(regra.limiar - 0.01),
                ),
              ),
          aoAumentar: () => _mudar(
            _ajustes.comLimiar(
              sinal,
              regra.limiar + Ajustes.passoDoLimiar(regra.limiar),
            ),
          ),
        ),
      ),
      _tempo(
        'Tempo mantendo a expressão',
        regra.permanencia,
        const Duration(milliseconds: 100),
        Ajustes.limitesDaPermanencia,
        (d) => _ajustes.comRegra(sinal, regra.copiar(permanencia: d)),
      ),
    ];
  }

  Widget _tempo(
    String rotulo,
    Duration valor,
    Duration passo,
    (Duration, Duration) limites,
    Ajustes Function(Duration) aplicar,
  ) {
    void ir(Duration novo) {
      if (novo >= limites.$1 && novo <= limites.$2) _mudar(aplicar(novo));
    }

    final segundos = (valor.inMilliseconds / 1000)
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    return _Linha(
      rotulo: rotulo,
      controle: _Passos(
        valor: '$segundos s',
        aoDiminuir: () => ir(valor - passo),
        aoAumentar: () => ir(valor + passo),
      ),
    );
  }

  Widget _titulo(String texto) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      texto,
      style: const TextStyle(
        color: Cores.verde,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _Linha extends StatelessWidget {
  const _Linha({required this.rotulo, required this.controle});

  final String rotulo;
  final Widget controle;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Cores.painel,
      borderRadius: BorderRadius.circular(16),
    ),
    // Em tela estreita, o controle desce para a linha de baixo.
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Text(rotulo, style: const TextStyle(color: Cores.texto, fontSize: 17)),
        controle,
      ],
    ),
  );
}

class _Passos extends StatelessWidget {
  const _Passos({
    required this.valor,
    required this.aoDiminuir,
    required this.aoAumentar,
    this.largura = 84,
    this.icones = const (Icons.remove, Icons.add),
  });

  final String valor;
  final VoidCallback aoDiminuir;
  final VoidCallback aoAumentar;
  final double largura;
  final (IconData, IconData) icones;

  @override
  Widget build(BuildContext context) {
    Widget botao(IconData icone, VoidCallback acao, String dica) =>
        IconButton.filled(
          tooltip: dica,
          style: IconButton.styleFrom(
            backgroundColor: Cores.fundo,
            foregroundColor: Cores.texto,
            minimumSize: const Size(52, 52),
          ),
          onPressed: acao,
          icon: Icon(icone),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        botao(icones.$1, aoDiminuir, 'Anterior'),
        SizedBox(
          width: largura,
          child: Text(
            valor,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Cores.texto,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        botao(icones.$2, aoAumentar, 'Próximo'),
      ],
    );
  }
}
