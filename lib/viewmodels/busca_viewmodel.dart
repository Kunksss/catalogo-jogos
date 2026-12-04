import 'package:flutter/foundation.dart';

import '../core/falhas.dart';
import '../core/ui_state.dart';
import '../models/jogo_externo.dart';
import '../repositories/catalogo_externo_repository.dart';

/// Busca no serviço Web. Começa em [Vazio] (nada pesquisado ainda).
class BuscaViewModel extends ChangeNotifier {
  BuscaViewModel(this.repositorio);

  final CatalogoExternoRepository repositorio;

  UiState<List<JogoExterno>> _estado = const Vazio();
  UiState<List<JogoExterno>> get estado => _estado;

  String _ultimoTermo = '';
  String get ultimoTermo => _ultimoTermo;

  Future<void> buscar(String termo) async {
    _ultimoTermo = termo.trim();
    if (_ultimoTermo.length < 2) {
      _definir(const Erro('Digite pelo menos 2 letras.'));
      return;
    }
    _definir(const Carregando());
    try {
      final itens = await repositorio.buscar(_ultimoTermo);
      _definir(itens.isEmpty ? const Vazio() : Sucesso(itens));
    } on Falha catch (f) {
      _definir(Erro(f.mensagem));
    }
  }

  Future<void> tentarNovamente() => buscar(_ultimoTermo);

  void _definir(UiState<List<JogoExterno>> novo) {
    _estado = novo;
    notifyListeners();
  }
}
