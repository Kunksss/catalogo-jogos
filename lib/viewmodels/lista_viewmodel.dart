import 'package:flutter/foundation.dart';

import '../core/falhas.dart';
import '../core/ui_state.dart';
import '../models/jogo.dart';
import '../repositories/jogo_repository.dart';

/// Estado da lista de jogos do usuário autenticado.
///
/// Transições: [Carregando] → [Sucesso] | [Vazio] | [Erro];
/// [Erro] → (tentar novamente) → [Carregando] → ...
class ListaViewModel extends ChangeNotifier {
  ListaViewModel({required this.repositorio, required this.uid});

  final JogoRepository repositorio;
  final String uid;

  UiState<List<Jogo>> _estado = const Carregando();
  UiState<List<Jogo>> get estado => _estado;

  bool _ocupado = false;
  bool get ocupado => _ocupado;

  bool get offline => switch (_estado) {
    Sucesso(:final origem) ||
    Vazio(:final origem) => origem == OrigemDados.cache,
    _ => false,
  };

  List<Jogo> get jogos => switch (_estado) {
    Sucesso(:final dados) => dados,
    _ => const [],
  };

  Jogo? buscar(String id) {
    for (final j in jogos) {
      if (j.id == id) {
        return j;
      }
    }
    return null;
  }

  Future<void> carregar() async {
    _definir(const Carregando());
    try {
      final r = await repositorio.carregar(uid);
      _definir(
        r.jogos.isEmpty
            ? Vazio(origem: r.origem)
            : Sucesso(r.jogos, origem: r.origem, salvoEm: r.salvoEm),
      );
    } on Falha catch (f) {
      _definir(Erro(f.mensagem));
    }
  }

  /// Cria ou atualiza. Devolve `null` em caso de sucesso ou a mensagem de
  /// erro para a View exibir.
  Future<String?> salvar(Jogo jogo) =>
      _escrever(() => repositorio.salvar(uid, jogo, jogos));

  Future<String?> remover(String id) =>
      _escrever(() => repositorio.remover(uid, id, jogos));

  Future<String?> _escrever(Future<void> Function() acao) async {
    if (offline) {
      return 'Você está offline. Reconecte para alterar seus jogos.';
    }
    _ocupado = true;
    notifyListeners();
    try {
      await acao();
      final r = await repositorio.carregar(uid);
      _definir(
        r.jogos.isEmpty
            ? Vazio(origem: r.origem)
            : Sucesso(r.jogos, origem: r.origem, salvoEm: r.salvoEm),
      );
      return null;
    } on Falha catch (f) {
      return f.mensagem;
    } finally {
      _ocupado = false;
      notifyListeners();
    }
  }

  void _definir(UiState<List<Jogo>> novo) {
    _estado = novo;
    notifyListeners();
  }
}
