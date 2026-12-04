import '../core/falhas.dart';
import '../core/ui_state.dart';
import '../models/jogo.dart';
import '../services/cache_service.dart';
import '../services/jogos_remote_service.dart';

class ResultadoJogos {
  const ResultadoJogos(this.jogos, this.origem, {this.salvoEm});

  final List<Jogo> jogos;
  final OrigemDados origem;
  final DateTime? salvoEm;
}

/// Fonte única de verdade dos jogos para o ViewModel.
///
/// Estratégia offline ("rede primeiro, cache como reserva"):
/// 1. tenta o Firestore; se der certo, regrava o cache e devolve `remoto`;
/// 2. se a falha for de conexão e houver cache do mesmo UID, devolve `cache`;
/// 3. qualquer outra falha (ex.: permissão negada) é repassada.
/// Escritas exigem conexão: o cache nunca é editado sem confirmação remota,
/// por isso não há conflito a resolver na volta da rede.
class JogoRepository {
  JogoRepository({required this.remoto, required this.cache});

  final JogosRemoteService remoto;
  final CacheService cache;

  Future<ResultadoJogos> carregar(String uid) async {
    try {
      final jogos = await remoto.listar(uid);
      await cache.salvar(uid, jogos);
      return ResultadoJogos(jogos, OrigemDados.remoto);
    } on Falha catch (f) {
      if (!f.semConexao) {
        rethrow;
      }
      final local = await cache.ler(uid);
      if (local == null) {
        throw const Falha(
          'Sem conexão e nenhum dado salvo neste aparelho.',
          semConexao: true,
        );
      }
      return ResultadoJogos(
        local.jogos,
        OrigemDados.cache,
        salvoEm: local.salvoEm,
      );
    }
  }

  /// Grava no Firestore e, após a confirmação, atualiza o cache local.
  Future<void> salvar(String uid, Jogo jogo, List<Jogo> atuais) async {
    final atualizado = jogo.copyWith(atualizadoEm: DateTime.now());
    await remoto.salvar(uid, atualizado);
    final lista = [
      for (final j in atuais)
        if (j.id != jogo.id) j,
      atualizado,
    ]..sort((a, b) => a.titulo.toLowerCase().compareTo(b.titulo.toLowerCase()));
    await cache.salvar(uid, lista);
  }

  Future<void> remover(String uid, String id, List<Jogo> atuais) async {
    await remoto.remover(uid, id);
    await cache.salvar(uid, [
      for (final j in atuais)
        if (j.id != id) j,
    ]);
  }

  Future<void> limparLocal(String uid) => cache.limpar(uid);
}
