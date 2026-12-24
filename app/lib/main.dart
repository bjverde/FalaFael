import 'package:material_ui/material_ui.dart';

import 'casca/leitor_mediapipe.dart';
import 'tela/cores.dart';
import 'tela/tela_painel.dart';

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

  @override
  void dispose() {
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
    home: TelaPainel(leitor: _leitor),
  );
}
