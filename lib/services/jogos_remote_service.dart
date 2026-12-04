import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/falhas.dart';
import '../models/jogo.dart';

/// CRUD remoto dos jogos de um usuário.
abstract class JogosRemoteService {
  Future<List<Jogo>> listar(String uid);
  Future<void> salvar(String uid, Jogo jogo);
  Future<void> remover(String uid, String id);
}

/// Implementação Firestore. Cada usuário só tem a própria subcoleção:
/// `users/{uid}/jogos/{jogoId}` (ver `firestore.rules`).
class FirestoreJogosService implements JogosRemoteService {
  FirestoreJogosService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _timeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> _colecao(String uid) =>
      _db.collection('users').doc(uid).collection('jogos');

  @override
  Future<List<Jogo>> listar(String uid) => _executar(() async {
    final snap = await _colecao(uid)
        .orderBy('titulo')
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    return [for (final doc in snap.docs) Jogo.fromMap(doc.id, doc.data())];
  });

  @override
  Future<void> salvar(String uid, Jogo jogo) => _executar(
    () => _colecao(
      uid,
    ).doc(jogo.id).set(jogo.toMap(ownerId: uid)).timeout(_timeout),
  );

  @override
  Future<void> remover(String uid, String id) =>
      _executar(() => _colecao(uid).doc(id).delete().timeout(_timeout));

  Future<T> _executar<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } on TimeoutException {
      throw const Falha('Sem conexão com o servidor.', semConexao: true);
    } on FirebaseException catch (e) {
      throw switch (e.code) {
        'unavailable' => const Falha(
          'Sem conexão com o servidor.',
          semConexao: true,
        ),
        'permission-denied' => const Falha(
          'Acesso negado pelas regras de segurança.',
        ),
        _ => const Falha('Erro ao acessar seus jogos. Tente novamente.'),
      };
    }
  }
}
