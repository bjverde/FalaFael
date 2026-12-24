/// Linhas do registro de detecções, em um CSV que as planilhas em português
/// abrem direto: separado por ponto e vírgula e com vírgula decimal.
library;

import 'sinais.dart';

enum TipoDeRegistro {
  sinal('sinal'),
  ativacao('ativação'),
  desativacao('desativação'),
  ajuda('pedido de ajuda'),
  fimDaAjuda('fim da ajuda'),
  falsoPositivo('falso positivo');

  const TipoDeRegistro(this.nome);
  final String nome;
}

class Anotacao {
  const Anotacao({
    required this.momento,
    required this.tipo,
    required this.sinal,
    required this.regra,
    required this.valor,
    required this.emTeste,
  });

  static const cabecalho =
      'data;hora;tipo;sinal;expressão;valor;limiar;permanência (ms);tela';

  final DateTime momento;
  final TipoDeRegistro tipo;
  final Sinal sinal;
  final RegraDeSinal regra;
  final double valor;

  /// Se veio do painel de medição, e não do uso normal.
  final bool emTeste;

  /// A mesma detecção, marcada como engano.
  Anotacao comoFalsoPositivo() => Anotacao(
    momento: momento,
    tipo: TipoDeRegistro.falsoPositivo,
    sinal: sinal,
    regra: regra,
    valor: valor,
    emTeste: emTeste,
  );

  String paraCsv() {
    String n(int v) => v.toString().padLeft(2, '0');
    String decimal(double v) => v.toStringAsFixed(3).replaceAll('.', ',');
    return [
      '${momento.year}-${n(momento.month)}-${n(momento.day)}',
      '${n(momento.hour)}:${n(momento.minute)}:${n(momento.second)}',
      tipo.nome,
      sinal.nome,
      regra.expressao.descricao,
      decimal(valor),
      decimal(regra.limiar),
      regra.permanencia.inMilliseconds,
      emTeste ? 'medição' : 'uso',
    ].join(';');
  }
}
