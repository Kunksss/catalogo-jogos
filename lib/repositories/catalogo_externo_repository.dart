import '../models/jogo_externo.dart';
import '../services/cheapshark_service.dart';

/// Acesso ao catálogo externo (CheapShark). Remove resultados repetidos
/// pelo título para a tela não exibir o mesmo jogo várias vezes.
class CatalogoExternoRepository {
  CatalogoExternoRepository(this.service);

  final CheapSharkService service;

  Future<List<JogoExterno>> buscar(String termo) async {
    final itens = await service.buscar(termo);
    final vistos = <String>{};
    return [
      for (final i in itens)
        if (vistos.add(i.titulo.toLowerCase())) i,
    ];
  }
}
