import 'package:material_ui/material_ui.dart';

import '../casca/controlador.dart';
import '../nucleo/perfis.dart';
import 'componentes.dart';
import 'cores.dart';

/// Quem usa o app. Os nomes ficam só no aparelho.
class TelaPerfis extends StatefulWidget {
  const TelaPerfis({super.key, required this.controlador});

  final Controlador controlador;

  @override
  State<TelaPerfis> createState() => _TelaPerfisState();
}

class _TelaPerfisState extends State<TelaPerfis> {
  Controlador get _controlador => widget.controlador;

  Future<void> _fazer(Future<void> mudanca) async {
    await mudanca;
    if (mounted) setState(() {});
  }

  Future<void> _criar() async {
    final nome = await _pedirNome('Novo perfil', '');
    if (nome != null) await _fazer(_controlador.criarPerfil(nome));
  }

  Future<void> _renomear(Perfil p) async {
    final nome = await _pedirNome('Mudar o nome', p.nome, exceto: p.id);
    if (nome != null) await _fazer(_controlador.renomearPerfil(p.id, nome));
  }

  Future<String?> _pedirNome(String titulo, String inicial, {int? exceto}) =>
      showDialog<String>(
        context: context,
        builder: (_) => _DialogoDoNome(
          titulo: titulo,
          inicial: inicial,
          problema: (n) =>
              _controlador.perfis.problemaDoNome(n, exceto: exceto),
        ),
      );

  Future<void> _apagar(Perfil p) async {
    final sim = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text('Apagar ${p.nome}?'),
        content: const Text(
          'A calibração, os ajustes, as frases e as palavras aprendidas deste '
          'perfil serão apagados. Não dá para desfazer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (sim ?? false) await _fazer(_controlador.apagarPerfil(p.id));
  }

  @override
  Widget build(BuildContext context) {
    final perfis = _controlador.perfis;
    return Scaffold(
      backgroundColor: Cores.fundo,
      appBar: AppBar(
        backgroundColor: Cores.painel,
        foregroundColor: Cores.texto,
        toolbarHeight: 72,
        title: const Text('Perfis'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Cada perfil tem a sua calibração, seus ajustes, suas frases e '
                'suas palavras. Toque em um nome para usá-lo. Um perfil novo '
                'começa com os ajustes iniciais: calibre antes de usar.',
                style: TextStyle(color: Cores.textoSuave, fontSize: 16),
              ),
              for (final p in perfis.lista) _perfil(p, perfis),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: estiloDeBotao,
                onPressed: _criar,
                icon: const Icon(Icons.person_add),
                label: const Text('Novo perfil'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _perfil(Perfil p, Perfis perfis) {
    final emUso = p.id == perfis.atual.id;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: Cores.painel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: emUso
              ? const BorderSide(color: Cores.verde, width: 3)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          selected: emUso,
          selectedColor: Cores.verde,
          textColor: Cores.texto,
          iconColor: Cores.texto,
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          leading: Icon(emUso ? Icons.check_circle : Icons.person),
          title: Text(p.nome, style: const TextStyle(fontSize: 18)),
          subtitle: emUso ? const Text('Em uso') : null,
          onTap: emUso ? null : () => _fazer(_controlador.usarPerfil(p.id)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Mudar o nome',
                color: Cores.texto,
                onPressed: () => _renomear(p),
                icon: const Icon(Icons.edit),
              ),
              IconButton(
                tooltip: 'Apagar',
                color: Cores.vermelho,
                onPressed: perfis.lista.length == 1 ? null : () => _apagar(p),
                icon: const Icon(Icons.delete),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogoDoNome extends StatefulWidget {
  const _DialogoDoNome({
    required this.titulo,
    required this.inicial,
    required this.problema,
  });

  final String titulo;
  final String inicial;
  final String? Function(String nome) problema;

  @override
  State<_DialogoDoNome> createState() => _DialogoDoNomeState();
}

class _DialogoDoNomeState extends State<_DialogoDoNome> {
  late final _texto = TextEditingController(text: widget.inicial);
  String? _erro;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _salvar() {
    final erro = widget.problema(_texto.text);
    if (erro == null) {
      Navigator.pop(context, _texto.text);
    } else {
      setState(() => _erro = erro);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    content: TextField(
      controller: _texto,
      autofocus: true,
      maxLength: Perfis.tamanhoDoNome,
      decoration: InputDecoration(labelText: 'Nome', errorText: _erro),
      onSubmitted: (_) => _salvar(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _salvar, child: const Text('Salvar')),
    ],
  );
}
