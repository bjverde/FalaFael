import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../nucleo/ajustes.dart';
import '../nucleo/dicionario.dart';
import '../nucleo/perfis.dart';
import '../nucleo/registro.dart';

/// Onde os ajustes e o registro de detecções ficam guardados.
abstract class Armazenamento {
  Future<Perfis> carregarPerfis();
  Future<void> salvarPerfis(Perfis perfis);

  /// Apaga os ajustes e as palavras do perfil.
  Future<void> apagarDadosDoPerfil(int perfil);

  Future<Ajustes> carregar(int perfil);
  Future<void> salvar(int perfil, Ajustes ajustes);

  /// Palavras já usadas e quantas vezes.
  Future<Map<String, int>> carregarPalavras(int perfil);
  Future<void> salvarPalavras(int perfil, Map<String, int> usos);

  /// O dicionário que vem com o app.
  Future<Dicionario> carregarDicionario();
  Future<void> anotar(Anotacao anotacao);

  /// Caminho do registro de detecções, quando houver.
  Future<String?> caminhoDoRegistro();
}

Dicionario _lerDicionario(Uint8List bytes) =>
    Dicionario.deTexto(utf8.decode(gzip.decode(bytes)), diaADia: true);

/// Guarda tudo no próprio aparelho.
class ArmazenamentoLocal implements Armazenamento {
  static const _chaveDosPerfis = 'perfis';

  /// O perfil 0 fica nas chaves de antes de existirem perfis.
  static String _chave(int perfil) =>
      perfil == 0 ? 'ajustes' : 'ajustes_$perfil';
  static String _chaveDasPalavras(int perfil) =>
      perfil == 0 ? 'palavras' : 'palavras_$perfil';

  Future<void> _fila = Future.value();

  @override
  Future<Perfis> carregarPerfis() async {
    try {
      final texto = await SharedPreferencesAsync().getString(_chaveDosPerfis);
      if (texto == null) return Perfis.iniciais;
      return Perfis.deJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Perfis ilegíveis, usando o inicial: $e');
      return Perfis.iniciais;
    }
  }

  @override
  Future<void> salvarPerfis(Perfis perfis) async {
    try {
      await SharedPreferencesAsync().setString(
        _chaveDosPerfis,
        jsonEncode(perfis.paraJson()),
      );
    } catch (e) {
      debugPrint('Não consegui salvar os perfis: $e');
    }
  }

  @override
  Future<void> apagarDadosDoPerfil(int perfil) async {
    try {
      await SharedPreferencesAsync().clear(
        allowList: {_chave(perfil), _chaveDasPalavras(perfil)},
      );
    } catch (e) {
      debugPrint('Não consegui apagar os dados do perfil: $e');
    }
  }

  @override
  Future<Ajustes> carregar(int perfil) async {
    try {
      final texto = await SharedPreferencesAsync().getString(_chave(perfil));
      if (texto == null) return const Ajustes();
      return Ajustes.deJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Ajustes ilegíveis, usando os iniciais: $e');
      return const Ajustes();
    }
  }

  @override
  Future<void> salvar(int perfil, Ajustes ajustes) async {
    try {
      await SharedPreferencesAsync().setString(
        _chave(perfil),
        jsonEncode(ajustes.paraJson()),
      );
    } catch (e) {
      debugPrint('Não consegui salvar os ajustes: $e');
    }
  }

  @override
  Future<Map<String, int>> carregarPalavras(int perfil) async {
    try {
      final texto = await SharedPreferencesAsync().getString(
        _chaveDasPalavras(perfil),
      );
      if (texto == null) return {};
      return (jsonDecode(texto) as Map<String, dynamic>).cast<String, int>();
    } catch (e) {
      debugPrint('Palavras ilegíveis, começando de novo: $e');
      return {};
    }
  }

  @override
  Future<void> salvarPalavras(int perfil, Map<String, int> usos) async {
    try {
      await SharedPreferencesAsync().setString(
        _chaveDasPalavras(perfil),
        jsonEncode(usos),
      );
    } catch (e) {
      debugPrint('Não consegui salvar as palavras: $e');
    }
  }

  @override
  Future<Dicionario> carregarDicionario() async {
    try {
      final dados = await rootBundle.load('assets/dicionario/pt_br.txt.gz');
      final bytes = Uint8List.sublistView(dados);
      // Fora da linha principal, para a imagem da câmera não travar.
      return await compute(_lerDicionario, bytes);
    } catch (e) {
      debugPrint('Dicionário ilegível, usando só as palavras iniciais: $e');
      return Dicionario.inicial;
    }
  }

  // A pasta de dados do app não é copiada para a nuvem pelo OneDrive, ao
  // contrário de Documentos.
  Future<File> _arquivo() async => File(
    '${(await getApplicationSupportDirectory()).path}'
    '${Platform.pathSeparator}deteccoes.csv',
  );

  /// Uma escrita por vez, para as linhas saírem inteiras e em ordem.
  @override
  Future<void> anotar(Anotacao anotacao) => _fila = _fila.then((_) async {
    try {
      final arquivo = await _arquivo();
      final novo = !await arquivo.exists();
      // A marca inicial (BOM) faz o Excel reconhecer os acentos.
      final inicio = novo ? '\uFEFF${Anotacao.cabecalho}\r\n' : '';
      await arquivo.writeAsString(
        '$inicio${anotacao.paraCsv()}\r\n',
        mode: FileMode.append,
      );
    } catch (e) {
      debugPrint('Não consegui registrar a detecção: $e');
    }
  });

  @override
  Future<String?> caminhoDoRegistro() async {
    try {
      return (await _arquivo()).path;
    } catch (_) {
      return null;
    }
  }
}
