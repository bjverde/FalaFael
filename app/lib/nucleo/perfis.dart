/// Quem usa o app neste aparelho. Cada pessoa tem a sua calibração, seus
/// ajustes, suas frases e suas palavras.
library;

class Perfil {
  const Perfil(this.id, this.nome);

  final int id;
  final String nome;
}

/// Lista de perfis, com um deles em uso. Nunca fica vazia.
class Perfis {
  const Perfis._(this.lista, this._idAtual);

  /// O perfil 0 é o de quem já usava o app antes de existirem perfis.
  static const iniciais = Perfis._([Perfil(0, 'Pessoa 1')], 0);

  static const tamanhoDoNome = 30;

  final List<Perfil> lista;
  final int _idAtual;

  Perfil get atual => lista.firstWhere((p) => p.id == _idAtual);

  /// Por que o nome não serve, ou `null` se ele serve. [exceto] é o perfil que
  /// está sendo renomeado.
  String? problemaDoNome(String nome, {int? exceto}) {
    final limpo = nome.trim().toLowerCase();
    if (limpo.isEmpty) return 'Escreva um nome';
    final repetido = lista.any(
      (p) => p.id != exceto && p.nome.toLowerCase() == limpo,
    );
    return repetido ? 'Já existe um perfil com esse nome' : null;
  }

  /// O novo perfil fica no fim da lista, sem entrar em uso.
  Perfis incluir(String nome) {
    if (problemaDoNome(nome) != null) return this;
    final maior = lista.map((p) => p.id).reduce((a, b) => a > b ? a : b);
    return Perfis._([...lista, Perfil(maior + 1, _limpar(nome))], _idAtual);
  }

  Perfis renomear(int id, String nome) =>
      problemaDoNome(nome, exceto: id) != null
      ? this
      : Perfis._([
          for (final p in lista) p.id == id ? Perfil(id, _limpar(nome)) : p,
        ], _idAtual);

  Perfis usar(int id) =>
      lista.any((p) => p.id == id) ? Perfis._(lista, id) : this;

  /// O último perfil não pode ser apagado.
  Perfis apagar(int id) {
    final restantes = [
      for (final p in lista)
        if (p.id != id) p,
    ];
    if (restantes.isEmpty) return this;
    return Perfis._(restantes, id == _idAtual ? restantes.first.id : _idAtual);
  }

  static String _limpar(String nome) {
    final limpo = nome.trim();
    return limpo.length > tamanhoDoNome
        ? limpo.substring(0, tamanhoDoNome).trim()
        : limpo;
  }

  Map<String, dynamic> paraJson() => {
    'atual': _idAtual,
    'perfis': [
      for (final p in lista) {'id': p.id, 'nome': p.nome},
    ],
  };

  factory Perfis.deJson(Map<String, dynamic> json) {
    final lista = <Perfil>[
      if (json['perfis'] case final List<dynamic> lidos)
        for (final lido in lidos)
          if (lido case {'id': final int id, 'nome': final String nome})
            Perfil(id, nome),
    ];
    if (lista.isEmpty) return iniciais;
    final atual = json['atual'];
    return Perfis._(
      lista,
      atual is int && lista.any((p) => p.id == atual) ? atual : lista.first.id,
    );
  }
}
