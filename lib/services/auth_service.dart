import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../core/falhas.dart';

class Usuario {
  const Usuario({required this.uid, required this.email});

  final String uid;
  final String? email;
}

/// Contrato de autenticação. A implementação real usa Firebase Auth;
/// os testes usam um fake em memória.
abstract class AuthService {
  Stream<Usuario?> get mudancas;
  Usuario? get atual;
  Future<void> entrar(String email, String senha);
  Future<void> cadastrar(String email, String senha);
  Future<void> sair();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static Usuario? _converter(User? user) =>
      user == null ? null : Usuario(uid: user.uid, email: user.email);

  @override
  Stream<Usuario?> get mudancas => _auth.authStateChanges().map(_converter);

  @override
  Usuario? get atual => _converter(_auth.currentUser);

  @override
  Future<void> entrar(String email, String senha) => _executar(
    () => _auth.signInWithEmailAndPassword(email: email, password: senha),
  );

  @override
  Future<void> cadastrar(String email, String senha) => _executar(
    () => _auth.createUserWithEmailAndPassword(email: email, password: senha),
  );

  @override
  Future<void> sair() => _auth.signOut();

  Future<void> _executar(Future<Object?> Function() acao) async {
    try {
      await acao().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const Falha(
        'Sem resposta do servidor. Verifique a conexão.',
        semConexao: true,
      );
    } on FirebaseAuthException catch (e) {
      throw Falha(
        mensagemAuth(e.code),
        semConexao: e.code == 'network-request-failed',
      );
    }
  }

  /// Mensagens genéricas: não revelam se o e-mail existe (evita enumeração).
  static String mensagemAuth(String codigo) => switch (codigo) {
    'invalid-email' => 'E-mail inválido.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'E-mail ou senha incorretos.',
    'email-already-in-use' => 'Este e-mail já possui cadastro.',
    'weak-password' => 'A senha precisa ter pelo menos 6 caracteres.',
    'too-many-requests' => 'Muitas tentativas. Aguarde e tente novamente.',
    'network-request-failed' => 'Sem conexão com a internet.',
    _ => 'Não foi possível autenticar. Tente novamente.',
  };
}
