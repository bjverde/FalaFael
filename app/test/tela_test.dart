import 'package:falafael/casca/leitor_facial.dart';
import 'package:falafael/nucleo/ajustes.dart';
import 'package:falafael/nucleo/leitura_facial.dart';
import 'package:falafael/nucleo/registro.dart';
import 'package:falafael/nucleo/sessao.dart';
import 'package:falafael/nucleo/sinais.dart';
import 'package:falafael/tela/componentes.dart';
import 'package:falafael/tela/tela_ajuda.dart';
import 'package:falafael/tela/tela_ajustes.dart';
import 'package:falafael/tela/tela_calibracao.dart';
import 'package:falafael/tela/tela_frases.dart';
import 'package:falafael/tela/tela_painel.dart';
import 'package:falafael/tela/tela_palavras.dart';
import 'package:falafael/tela/tela_principal.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'falsos.dart';

void main() {
  late Conjunto c;
  setUp(() => c = Conjunto());

  Future<void> abrir(
    WidgetTester tester, {
    Size tamanho = const Size(1280, 720),
    Widget Function(Conjunto)? tela,
  }) async {
    tester.view.physicalSize = tamanho;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await c.controlador.iniciar();
    await tester.pumpWidget(
      MaterialApp(
        home: tela?.call(c) ?? TelaPrincipal(controlador: c.controlador),
      ),
    );
    c.leitor.emitir(rosto());
    await tester.pump();
  }

  /// Simula a passagem do tempo, um passo por vez, até a opção aparecer.
  void irAte(String rotulo) {
    for (var s = 60; c.controlador.sessao.opcaoAtual.rotulo != rotulo; s += 3) {
      if (s > 110) fail('$rotulo não apareceu.');
      c.controlador.agir((sessao, _) => sessao.tique(Duration(seconds: s)));
    }
  }

  /// Encerra o relógio do app, que os testes não deixam ficar pendente.
  Future<void> fechar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    c.controlador.dispose();
  }

  for (final (nome, tamanho) in [
    ('horizontal', const Size(960, 600)),
    ('horizontal grande', const Size(1920, 1080)),
    ('vertical', const Size(390, 844)),
    ('vertical pequena', const Size(360, 640)),
  ]) {
    testWidgets('todos os estados cabem na tela $nome', (tester) async {
      await abrir(tester, tamanho: tamanho);
      expect(find.text('EM ESPERA'), findsOneWidget);
      expect(find.text('Rosto detectado'), findsOneWidget);

      await tester.tap(find.text('Ativar'));
      await tester.pump();
      expect(find.text('OUVINDO'), findsOneWidget);
      expect(find.text('Último sinal: nenhum'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('opcao-atual'))).height,
        greaterThan(60),
        reason: 'a letra precisa ser grande',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('ESTOU COM SEDE'), findsOneWidget);
      await tester.tap(find.text('Apagar'));
      irAte('A');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(c.controlador.sessao.frase, 'A');
      expect(find.text('Último sinal: SIM'), findsOneWidget);
      await tester.tap(find.text('Apagar'));
      await tester.pump();
      expect(c.controlador.sessao.frase, '');

      irAte('A');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('APAGAR'), findsOneWidget);
      expect(find.text('FALAR'), findsOneWidget);
      await tester.tap(find.text('Espaço'));
      await tester.pump();
      expect(c.controlador.sessao.frase, 'A ');
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(c.controlador.sessao.frase, 'A');
      expect(find.text('Último sinal: APAGAR'), findsOneWidget);
      irAte('FALAR');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(c.controlador.sessao.estado, EstadoDaSessao.frase);
      expect(c.voz.falas.last, 'a');
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      await tester.tap(find.text('Falar'));
      await tester.pump();
      expect(c.controlador.sessao.estado, EstadoDaSessao.frase);
      await tester.tap(find.text('Repetir'));
      expect(c.voz.falas.last, 'a');
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      expect(find.text('OUVINDO'), findsOneWidget);

      await tester.tap(
        find.text(tamanho.width > tamanho.height ? 'Emergência' : 'SOS'),
      );
      await tester.pump();
      expect(c.sons.tocados.last, Som.alarme);
      expect(c.voz.falas.last, Sessao.pedidoDeAjuda);
      await tester.tap(find.text('Parar o alarme'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('EM ESPERA'), findsOneWidget);
      await fechar(tester);
    });

    testWidgets('grupos e atalho cabem na tela $nome', (tester) async {
      c.armazenamento.guardados = const Ajustes()
          .comGrupos(true)
          .comAtalho(DestinoDoAtalho.vogais);
      await abrir(tester, tamanho: tamanho);
      await tester.tap(find.text('Ativar'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pump();
      expect(find.text('Último sinal: ATALHO'), findsOneWidget);
      expect(find.text('ATALHO: vogais'), findsOneWidget);
      expect(c.controlador.sessao.opcoes, hasLength(6));
      await fechar(tester);
    });

    testWidgets('ajustes, medição e calibração cabem na tela $nome', (
      tester,
    ) async {
      await abrir(tester, tamanho: tamanho);
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add).first);
      expect(
        c.armazenamento.guardados.tempos.passo,
        const Duration(milliseconds: 1750),
      );
      await tester.tap(find.text('Medir e testar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Último sinal'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Calibrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Começar'));
      await tester.pump();
      expect(find.textContaining('Gravação 1 de 1'), findsOneWidget);
      await fechar(tester);
    });
  }

  testWidgets('o rosto ativa o app e escolhe a letra', (tester) async {
    c.armazenamento.guardados = const Ajustes()
        .comFrases(const [])
        .comPrevisao(false);
    await abrir(tester);
    Future<void> fazer(LeituraFacial Function() leitura, int ms) =>
        tester.runAsync(() async {
          for (var i = 0; i < ms; i += 40) {
            c.leitor.emitir(leitura());
            await Future<void>.delayed(const Duration(milliseconds: 40));
          }
        });
    await fazer(() => rosto(sobrancelhas: 0.9), 2600);
    expect(c.controlador.sessao.ativa, isTrue);
    expect(c.controlador.sessao.frase, '', reason: 'ativar não escolhe letra');
    await fazer(rosto, 300);
    await fazer(() => rosto(sobrancelhas: 0.9), 1000);
    expect(c.controlador.sessao.frase, 'A');
    expect(
      [for (final a in c.armazenamento.anotacoes) a.tipo],
      [TipoDeRegistro.ativacao, TipoDeRegistro.sinal],
    );
    await fechar(tester);
  });

  testWidgets('com os ajustes abertos, o rosto não ativa o app', (
    tester,
  ) async {
    await abrir(tester);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (var i = 0; i < 60; i++) {
        c.leitor.emitir(rosto(sobrancelhas: 0.9));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    });
    expect(c.controlador.sessao.ativa, isFalse);
    await fechar(tester);
  });

  /// Emite leituras em tempo real até a condição valer.
  Future<void> emitirAte(
    WidgetTester tester,
    bool Function() condicao,
    LeituraFacial Function() leitura,
  ) async {
    await tester.runAsync(() async {
      for (var i = 0; !condicao(); i++) {
        if (i > 400) fail('A condição não aconteceu.');
        c.leitor.emitir(leitura());
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
  }

  testWidgets('o rosto pede ajuda, para o alarme e não ativa sem querer', (
    tester,
  ) async {
    await abrir(tester);
    final sessao = c.controlador.sessao;
    expect(
      find.text('Para pedir ajuda: fazer bico por 3 segundos'),
      findsOneWidget,
    );
    await emitirAte(
      tester,
      () => sessao.estado == EstadoDaSessao.emergencia,
      () => rosto(bico: 0.9),
    );
    expect(c.sons.tocados, contains(Som.alarme));
    expect(find.textContaining('Para parar: levantar'), findsOneWidget);
    await emitirAte(
      tester,
      () => sessao.estado != EstadoDaSessao.emergencia,
      () => rosto(sobrancelhas: 0.9),
    );
    await tester.runAsync(() async {
      for (var i = 0; i < 60; i++) {
        c.leitor.emitir(rosto(sobrancelhas: 0.9));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    });
    expect(sessao.estado, EstadoDaSessao.espera);
    expect(
      [for (final a in c.armazenamento.anotacoes) a.tipo],
      [TipoDeRegistro.ajuda, TipoDeRegistro.fimDaAjuda],
    );
    await fechar(tester);
  });

  testWidgets('com o NÃO de fechar os olhos, dormir não pede ajuda', (
    tester,
  ) async {
    c.armazenamento.guardados = const Ajustes().comRegra(
      Sinal.nao,
      regrasIniciais[Sinal.nao]!.copiar(expressao: Expressao.fecharOlhos),
    );
    await abrir(tester);
    expect(find.textContaining('Para pedir ajuda'), findsNothing);
    await tester.runAsync(() async {
      for (var i = 0; i < 90; i++) {
        c.leitor.emitir(rosto(olhos: 1));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    });
    expect(c.controlador.sessao.estado, EstadoDaSessao.espera);
    await fechar(tester);
  });

  testWidgets('a ajuda abre nas duas telas e é lida e fechada com o rosto', (
    tester,
  ) async {
    c.armazenamento.guardados = const Ajustes().comRegra(
      Sinal.nao,
      regrasIniciais[Sinal.nao]!.copiar(expressao: Expressao.franzirTesta),
    );
    await abrir(tester, tamanho: const Size(360, 640));
    await tester.tap(find.byTooltip('Ajuda'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaAjuda), findsOneWidget);
    expect(find.text('Levantar as sobrancelhas'), findsOneWidget);
    expect(
      find.text('Franzir a testa (na configuração padrão: fazer bico)'),
      findsOneWidget,
    );
    final rolagem = tester.state<ScrollableState>(find.byType(Scrollable));
    await emitirAte(
      tester,
      () => rolagem.position.isScrollingNotifier.value,
      () => rosto(sobrancelhas: 0.9),
    );
    expect(rolagem.position.pixels, greaterThan(300));
    await emitirAte(
      tester,
      () => c.controlador.detector.mantidoPor(Sinal.voltar).inSeconds >= 2,
      () => rosto(boca: 0.9),
    );
    expect(find.byType(TelaAjuda), findsNothing);

    // Ao abrir pelos ajustes, o mesmo movimento não fecha as duas telas.
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await emitirAte(
      tester,
      () => c.controlador.detector.mantidoPor(Sinal.voltar) == Duration.zero,
      rosto,
    );
    await tester.tap(find.text('Ajuda'));
    await tester.pumpAndSettle();
    await emitirAte(
      tester,
      () => c.controlador.detector.mantidoPor(Sinal.voltar).inSeconds >= 2,
      () => rosto(boca: 0.9),
    );
    var i = 0;
    await emitirAte(tester, () => i++ > 10, () => rosto(boca: 0.9));
    expect(find.byType(TelaAjuda), findsNothing);
    expect(find.byType(TelaAjustes), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ativar'));
    await tester.pump();
    await tester.tap(find.byTooltip('Ajuda'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaAjuda), findsOneWidget);
    await fechar(tester);
  });

  testWidgets('o menu muda a velocidade, abre os ajustes e o rosto volta', (
    tester,
  ) async {
    await abrir(tester);
    c.controlador.sinalDoTeclado(Sinal.sim);
    irAte('MENU');
    c.controlador.sinalDoTeclado(Sinal.sim);
    irAte('MAIS DEVAGAR');
    c.controlador.sinalDoTeclado(Sinal.sim);
    c.controlador.sinalDoTeclado(Sinal.sim);
    expect(
      c.armazenamento.guardados.tempos.passo,
      const Duration(milliseconds: 2000),
    );
    expect(c.voz.falas.last, '2,0 segundos por letra');
    irAte('AJUSTES');
    c.controlador.sinalDoTeclado(Sinal.sim);
    await tester.pumpAndSettle();
    expect(find.text('Medir e testar'), findsOneWidget);
    var i = 0;
    await emitirAte(tester, () => i++ > 130, () => rosto(boca: 0.9));
    expect(find.text('EM ESPERA'), findsOneWidget);

    c.controlador.sinalDoTeclado(Sinal.sim);
    irAte('MENU');
    c.controlador.sinalDoTeclado(Sinal.sim);
    irAte('CALIBRAR');
    c.controlador.sinalDoTeclado(Sinal.sim);
    await tester.pumpAndSettle();
    expect(find.textContaining('Gravação 1 de 1'), findsOneWidget);
    await fechar(tester);
  });

  testWidgets('escolhe o movimento de cada comando nos ajustes', (
    tester,
  ) async {
    await abrir(
      tester,
      tamanho: const Size(1280, 4000),
      tela: (c) => TelaAjustes(controlador: c.controlador),
    );
    expect(find.text('Comando VOLTAR / APAGAR'), findsOneWidget);
    expect(find.text('Comando FALAR'), findsOneWidget);
    await tester.tap(find.text('Franzir a testa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir a boca (troca com VOLTAR / APAGAR)'));
    await tester.pumpAndSettle();
    final regras = c.armazenamento.guardados.regras;
    expect(regras[Sinal.falar]!.expressao, Expressao.abrirBoca);
    expect(regras[Sinal.voltar]!.expressao, Expressao.franzirTesta);
    await fechar(tester);
  });

  testWidgets('a voz é trocada nos ajustes, com amostra e volume próprio', (
    tester,
  ) async {
    await abrir(
      tester,
      tamanho: const Size(1280, 3000),
      tela: (c) => TelaAjustes(controlador: c.controlador),
    );
    expect(find.text('Maria, feminina'), findsOneWidget);
    final linha = find.ancestor(
      of: find.text('Maria, feminina'),
      matching: find.byType(Row),
    );
    await tester.tap(
      find.descendant(
        of: linha.first,
        matching: find.byIcon(Icons.chevron_right),
      ),
    );
    await tester.pump();
    expect(find.text('Daniel, masculina'), findsOneWidget);
    expect(c.armazenamento.guardados.voz.nome, 'Microsoft Daniel');
    expect(c.voz.ajustes.nome, 'Microsoft Daniel');
    expect(c.voz.falas, ['Olá! Esta é a minha voz.']);

    c.controlador.agir((s, agora) => s.pedirAjuda(agora));
    expect(c.voz.altas, [Sessao.pedidoDeAjuda]);
    await fechar(tester);
  });

  testWidgets('medição mostra valor atual, pico e rosto perdido', (
    tester,
  ) async {
    await abrir(tester, tela: (c) => TelaPainel(controlador: c.controlador));
    c.leitor.emitir(rosto(boca: 0.8));
    await tester.pump();
    c.leitor.emitir(rosto(boca: 0.25));
    await tester.pump();
    expect(find.text('Rosto detectado'), findsOneWidget);
    expect(find.text('25'), findsWidgets);
    expect(find.text('Maior valor: 80'), findsOneWidget);

    c.leitor.emitir(semRosto);
    await tester.pump();
    expect(find.text('Rosto perdido'), findsOneWidget);
    expect(find.text('Maior valor: 80'), findsOneWidget);

    await tester.tap(find.text('Zerar picos'));
    await tester.pump();
    expect(find.text('Maior valor: 80'), findsNothing);
    await fechar(tester);
  });

  testWidgets('medição fala o sinal e registra o engano', (tester) async {
    await abrir(tester, tela: (c) => TelaPainel(controlador: c.controlador));
    await tester.runAsync(() async {
      for (var i = 0; i < 25; i++) {
        c.leitor.emitir(rosto(boca: 0.9));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    });
    await tester.pump();
    expect(c.voz.falas, ['voltar']);
    expect(find.text('Último sinal: VOLTAR'), findsOneWidget);
    await tester.tap(find.text('Foi sem querer'));
    await tester.pump();
    expect(find.text('Reconhecidos: 1  •  Enganos: 1'), findsOneWidget);
    expect(c.armazenamento.anotacoes.last.tipo, TipoDeRegistro.falsoPositivo);
    expect(c.armazenamento.anotacoes.last.sinal, Sinal.voltar);
    await fechar(tester);
  });

  testWidgets('erro da câmera mostra a causa e o teclado segue funcionando', (
    tester,
  ) async {
    await abrir(tester);
    c.leitor.mensagemDeErro = 'Nenhuma câmera encontrada.';
    c.leitor.emitir(null, EstadoLeitor.erro);
    await tester.pump();
    expect(find.text('Nenhuma câmera encontrada.'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));
    expect(c.leitor.inicios, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(c.controlador.sessao.ativa, isTrue);
    await fechar(tester);
  });

  testWidgets('frases prontas podem ser incluídas, movidas e tiradas', (
    tester,
  ) async {
    c.armazenamento.guardados = const Ajustes().comFrases(['Um', 'Dois']);
    await abrir(
      tester,
      tamanho: const Size(360, 640),
      tela: (c) => TelaFrases(controlador: c.controlador),
    );
    await tester.enterText(find.byType(TextField), 'Boa noite, tudo bem?');
    await tester.tap(find.text('Incluir'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward).last);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pump();
    expect(c.armazenamento.guardados.frases, ['Boa noite, tudo bem?', 'Dois']);
    expect(c.controlador.sessao.frasesProntas, c.controlador.ajustes.frases);
    await fechar(tester);
  });

  testWidgets('perfis podem ser criados, trocados, renomeados e apagados', (
    tester,
  ) async {
    c.armazenamento.guardados = const Ajustes().comTempos(
      ativar: Ajustes.limitesDeAtivar.$1,
    );
    await abrir(tester, tamanho: const Size(360, 640));
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trocar'));
    await tester.pumpAndSettle();
    Future<void> escrever(String nome) async {
      await tester.enterText(find.byType(TextField), nome);
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Novo perfil'));
    await tester.pumpAndSettle();
    await escrever('pessoa 1');
    expect(find.text('Já existe um perfil com esse nome'), findsOneWidget);
    await escrever('Ana');
    expect(c.controlador.perfis.atual.nome, 'Ana');

    // Aqui o rosto não fecha a tela, para não atrapalhar quem digita.
    await tester.runAsync(() async {
      for (var i = 0; i < 32; i++) {
        c.leitor.emitir(rosto(boca: 1));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Perfis'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit).last);
    await tester.pumpAndSettle();
    await escrever('Bia');
    expect(find.text('Bia'), findsOneWidget);

    await tester.tap(find.text('Pessoa 1'));
    await tester.pumpAndSettle();
    expect(c.controlador.perfis.atual.nome, 'Pessoa 1');

    await tester.tap(find.byIcon(Icons.delete).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(c.controlador.perfis.lista, hasLength(1));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Perfil: Pessoa 1'), findsOneWidget);
    await fechar(tester);
  });

  testWidgets('mostra as palavras aprendidas e esquece uma ou todas', (
    tester,
  ) async {
    c.armazenamento.palavrasDe[0] = {'casa': 1, 'sede': 3, 'água': 2};
    await abrir(
      tester,
      tamanho: const Size(360, 640),
      tela: (c) => TelaPalavras(controlador: c.controlador),
    );
    expect(find.text('3 vezes'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('sede')).dy,
      lessThan(tester.getTopLeft(find.text('casa')).dy),
    );
    await tester.tap(find.byTooltip('Esquecer água'));
    await tester.pump();
    expect(c.armazenamento.palavras.keys, unorderedEquals(['casa', 'sede']));

    await tester.tap(find.text('Esquecer todas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(c.armazenamento.palavras, hasLength(2));
    await tester.tap(find.text('Esquecer todas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Esquecer todas').last);
    await tester.pumpAndSettle();
    expect(c.armazenamento.palavras, isEmpty);
    expect(find.textContaining('Nenhuma palavra ainda'), findsOneWidget);
    await fechar(tester);
  });

  testWidgets('a frase grande não parte palavras', (tester) async {
    for (final largura in [250.0, 400.0, 900.0]) {
      const frase = 'QUERO IR AO BANHEIRO';
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: largura,
              height: 300,
              child: const TextoAjustado(frase),
            ),
          ),
        ),
      );
      final texto = tester.renderObject<RenderParagraph>(
        find.byType(RichText).last,
      );
      final inicio = frase.indexOf('BANHEIRO');
      expect(
        texto.getBoxesForSelection(
          TextSelection(baseOffset: inicio, extentOffset: frase.length),
        ),
        hasLength(1),
        reason: 'largura $largura',
      );
    }
  });

  testWidgets('calibração sem rosto avisa', (tester) async {
    await abrir(
      tester,
      tela: (c) => TelaCalibracao(controlador: c.controlador),
    );
    await tester.tap(find.text('Começar'));
    c.leitor.emitir(semRosto);
    await tester.pump();
    expect(find.textContaining('Não vejo o rosto'), findsOneWidget);
    await fechar(tester);
  });
}
