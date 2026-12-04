import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/falhas.dart';
import '../repositories/auth_repository.dart';
import '../services/auth_service.dart';

/// Sessão: expõe o usuário atual (ou `null`) e o estado do formulário de
/// login/cadastro. O AuthGate decide qual tela mostrar a partir de [usuario].
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this.repositorio) : _usuario = repositorio.atual {
    _assinatura = repositorio.mudancas.listen((u) {
      _usuario = u;
      notifyListeners();
    });
  }

  final AuthRepository repositorio;
  late final StreamSubscription<Usuario?> _assinatura;

  Usuario? _usuario;
  Usuario? get usuario => _usuario;

  bool _carregando = false;
  bool get carregando => _carregando;

  String? _erro;
  String? get erro => _erro;

  Future<bool> entrar(String email, String senha) =>
      _executar(() => repositorio.entrar(email, senha));

  Future<bool> cadastrar(String email, String senha) =>
      _executar(() => repositorio.cadastrar(email, senha));

  Future<void> sair() => repositorio.sair();

  void limparErro() {
    if (_erro != null) {
      _erro = null;
      notifyListeners();
    }
  }

  Future<bool> _executar(Future<void> Function() acao) async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      await acao();
      return true;
    } on Falha catch (f) {
      _erro = f.mensagem;
      return false;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _assinatura.cancel();
    super.dispose();
  }
}
