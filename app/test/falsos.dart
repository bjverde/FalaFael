/// Substitutos da câmera, da voz e do armazenamento para os testes.
library;

import 'package:falafael/casca/armazenamento.dart';
import 'package:falafael/casca/controlador.dart';
import 'package:falafael/casca/leitor_facial.dart';
import 'package:falafael/casca/sons.dart';
import 'package:falafael/casca/voz.dart';
import 'package:falafael/nucleo/ajustes.dart';
import 'package:falafael/nucleo/dicionario.dart';
import 'package:falafael/nucleo/leitura_facial.dart';
import 'package:falafael/nucleo/perfis.dart';
import 'package:falafael/nucleo/registro.dart';
import 'package:falafael/nucleo/sessao.dart';
import 'package:falafael/nucleo/voz.dart';
import 'package:flutter/widgets.dart';

class LeitorFalso extends LeitorFacial {
  @override
  EstadoLeitor estado = EstadoLeitor.iniciando;
  @override
  String? mensagemDeErro;
  @override
  LeituraFacial? leitura;
  @override
  double leiturasPorSegundo = 30;
  @override
  bool temOutraCamera = false;
  int inicios = 0;

  @override
  Future<void> iniciar() async => inicios++;
  @override
  Future<void> trocarCamera() async {}
  @override
  Widget construirImagem(BuildContext context) => const SizedBox();

  void emitir(LeituraFacial? nova, [EstadoLeitor e = EstadoLeitor.lendo]) {
    estado = e;
    leitura = nova;
    notifyListeners();
  }
}

class VozFalsa implements Voz {
  final falas = <String>[];
  @override
  String? aviso;
  @override
  List<VozInstalada> vozes = const [
    VozInstalada(
      nome: 'Microsoft Maria',
      idioma: 'pt-BR',
      genero: GeneroDaVoz.feminina,
    ),
    VozInstalada(
      nome: 'Microsoft Daniel',
      idioma: 'pt-BR',
      genero: GeneroDaVoz.masculina,
    ),
  ];
  @override
  AjustesDaVoz ajustes = const AjustesDaVoz();
  final altas = <String>[];
  @override
  Future<void> preparar() async {}
  @override
  Future<void> falar(String texto, {bool alto = false}) async {
    falas.add(texto);
    if (alto) altas.add(texto);
  }
}

class SonsFalsos implements Sons {
  final tocados = <Som>[];
  @override
  Future<void> tocar(Som som) async => tocados.add(som);
}

class ArmazenamentoFalso implements Armazenamento {
  Perfis perfis = Perfis.iniciais;
  final ajustesDe = <int, Ajustes>{};
  final palavrasDe = <int, Map<String, int>>{};
  Ajustes get guardados => ajustesDe[perfis.atual.id] ?? const Ajustes();
  set guardados(Ajustes a) => ajustesDe[perfis.atual.id] = a;
  Map<String, int> get palavras => palavrasDe[perfis.atual.id] ?? {};
  final anotacoes = <Anotacao>[];
  @override
  Future<Perfis> carregarPerfis() async => perfis;
  @override
  Future<void> salvarPerfis(Perfis novos) async => perfis = novos;
  @override
  Future<void> apagarDadosDoPerfil(int perfil) async {
    ajustesDe.remove(perfil);
    palavrasDe.remove(perfil);
  }

  @override
  Future<Map<String, int>> carregarPalavras(int perfil) async =>
      Map.of(palavrasDe[perfil] ?? {});
  @override
  Future<void> salvarPalavras(int perfil, Map<String, int> usos) async =>
      palavrasDe[perfil] = Map.of(usos);
  @override
  Future<Dicionario> carregarDicionario() async => Dicionario.inicial;
  @override
  Future<Ajustes> carregar(int perfil) async =>
      ajustesDe[perfil] ?? const Ajustes();
  @override
  Future<void> salvar(int perfil, Ajustes ajustes) async =>
      ajustesDe[perfil] = ajustes;
  @override
  Future<void> anotar(Anotacao anotacao) async => anotacoes.add(anotacao);
  @override
  Future<String?> caminhoDoRegistro() async => '/dados/deteccoes.csv';
}

class Conjunto {
  final leitor = LeitorFalso();
  final voz = VozFalsa();
  final sons = SonsFalsos();
  final armazenamento = ArmazenamentoFalso();
  late final controlador = Controlador(
    leitor: leitor,
    voz: voz,
    sons: sons,
    armazenamento: armazenamento,
  );
}

LeituraFacial rosto({
  double sobrancelhas = 0,
  double olhos = 0,
  double boca = 0,
  double testa = 0,
  double bico = 0,
}) => LeituraFacial(
  rostoDetectado: true,
  valores: {
    'browInnerUp': sobrancelhas,
    'browOuterUpLeft': sobrancelhas,
    'browOuterUpRight': sobrancelhas,
    'eyeBlinkLeft': olhos,
    'eyeBlinkRight': olhos,
    'jawOpen': boca,
    'browDownLeft': testa,
    'browDownRight': testa,
    'mouthPucker': bico,
  },
  latencia: const Duration(milliseconds: 20),
);

const semRosto = LeituraFacial(
  rostoDetectado: false,
  valores: {},
  latencia: Duration.zero,
);
