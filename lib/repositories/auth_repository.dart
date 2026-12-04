import '../services/auth_service.dart';
import '../services/cache_service.dart';

/// Sessão do usuário. No logout, apaga o cache local daquele UID para que
/// outra pessoa que use o mesmo aparelho não veja a lista offline.
class AuthRepository {
  AuthRepository({required this.service, required this.cache});

  final AuthService service;
  final CacheService cache;

  Stream<Usuario?> get mudancas => service.mudancas;
  Usuario? get atual => service.atual;

  Future<void> entrar(String email, String senha) =>
      service.entrar(email.trim(), senha);

  Future<void> cadastrar(String email, String senha) =>
      service.cadastrar(email.trim(), senha);

  Future<void> sair() async {
    final uid = service.atual?.uid;
    if (uid != null) {
      await cache.limpar(uid);
    }
    await service.sair();
  }
}
