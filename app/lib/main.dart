import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'casca/armazenamento.dart';
import 'casca/controlador.dart';
import 'casca/leitor_mediapipe.dart';
import 'casca/sons.dart';
import 'casca/voz.dart';
import 'tela/cores.dart';
import 'tela/tela_principal.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FalaFael());
}

class FalaFael extends StatefulWidget {
  const FalaFael({super.key});

  @override
  State<FalaFael> createState() => _FalaFaelState();
}

class _FalaFaelState extends State<FalaFael> {
  final _leitor = LeitorMediaPipe();
  late final _controlador = Controlador(
    leitor: _leitor,
    voz: VozDoAparelho(),
    sons: SonsDoApp(),
    armazenamento: ArmazenamentoLocal(),
  );

  @override
  void initState() {
    super.initState();
    _controlador.iniciar();
    // Sem toque nem teclado, o sistema apagaria a tela no meio da conversa.
    WakelockPlus.enable().catchError(
      (Object e) => debugPrint('Não consegui manter a tela acesa: $e'),
    );
  }

  @override
  void dispose() {
    _controlador.dispose();
    _leitor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FalaFael',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Cores.verde,
        brightness: Brightness.dark,
      ),
    ),
    home: TelaPrincipal(controlador: _controlador),
  );
}
