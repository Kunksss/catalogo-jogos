import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/jogo.dart';

class CacheJogos {
  const CacheJogos({required this.jogos, required this.salvoEm});

  final List<Jogo> jogos;
  final DateTime salvoEm;
}

/// Cópia local da última lista lida do Firestore, separada por UID.
/// Usada apenas para leitura quando não há conexão.
class CacheService {
  CacheService({Future<SharedPreferences>? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance();

  final Future<SharedPreferences> _prefs;

  static String chave(String uid) => 'cache_jogos_$uid';

  Future<void> salvar(String uid, List<Jogo> jogos, {DateTime? agora}) async {
    final conteudo = jsonEncode({
      'salvoEm': (agora ?? DateTime.now()).millisecondsSinceEpoch,
      'itens': [
        for (final j in jogos) {'id': j.id, ...j.toMap(ownerId: uid)},
      ],
    });
    await (await _prefs).setString(chave(uid), conteudo);
  }

  Future<CacheJogos?> ler(String uid) async {
    final bruto = (await _prefs).getString(chave(uid));
    if (bruto == null) {
      return null;
    }
    try {
      final mapa = jsonDecode(bruto) as Map<String, dynamic>;
      final itens = (mapa['itens'] as List).cast<Map<String, dynamic>>();
      return CacheJogos(
        jogos: [for (final i in itens) Jogo.fromMap(i['id'] as String, i)],
        salvoEm: DateTime.fromMillisecondsSinceEpoch(mapa['salvoEm'] as int),
      );
    } on Object {
      // Cache corrompido é descartado em vez de derrubar a tela.
      await limpar(uid);
      return null;
    }
  }

  Future<void> limpar(String uid) async {
    await (await _prefs).remove(chave(uid));
  }
}
