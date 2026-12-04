import 'package:flutter/material.dart';

import 'repositories/auth_repository.dart';
import 'repositories/catalogo_externo_repository.dart';
import 'repositories/jogo_repository.dart';
import 'services/foto_service.dart';
import 'theme/app_theme.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/lista_viewmodel.dart';
import 'views/lista_screen.dart';
import 'views/login_screen.dart';

/// Dependências montadas em `main.dart` (reais) ou nos testes (fakes).
class Dependencias {
  const Dependencias({
    required this.auth,
    required this.jogos,
    required this.catalogo,
    required this.fotos,
  });

  final AuthRepository auth;
  final JogoRepository jogos;
  final CatalogoExternoRepository catalogo;
  final FotoService fotos;
}

class CatalogoJogosApp extends StatefulWidget {
  const CatalogoJogosApp({super.key, required this.deps});

  final Dependencias deps;

  @override
  State<CatalogoJogosApp> createState() => _CatalogoJogosAppState();
}

class _CatalogoJogosAppState extends State<CatalogoJogosApp> {
  late final AuthViewModel _auth = AuthViewModel(widget.deps.auth);

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catálogo de Jogos',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      darkTheme: AppTheme.escuro,
      home: ListenableBuilder(
        listenable: _auth,
        builder: (context, _) {
          final usuario = _auth.usuario;
          // AuthGate: sem sessão, nenhuma tela de dados é construída.
          if (usuario == null) {
            return LoginScreen(viewModel: _auth);
          }
          return AreaLogada(
            key: ValueKey(usuario.uid),
            uid: usuario.uid,
            email: usuario.email,
            deps: widget.deps,
            onSair: _auth.sair,
          );
        },
      ),
    );
  }
}

/// Cria o ViewModel da lista para o UID da sessão e o descarta no logout.
class AreaLogada extends StatefulWidget {
  const AreaLogada({
    super.key,
    required this.uid,
    required this.email,
    required this.deps,
    required this.onSair,
  });

  final String uid;
  final String? email;
  final Dependencias deps;
  final Future<void> Function() onSair;

  @override
  State<AreaLogada> createState() => _AreaLogadaState();
}

class _AreaLogadaState extends State<AreaLogada> {
  late final ListaViewModel _lista = ListaViewModel(
    repositorio: widget.deps.jogos,
    uid: widget.uid,
  )..carregar();

  @override
  void dispose() {
    _lista.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListaScreen(
      viewModel: _lista,
      email: widget.email,
      catalogo: widget.deps.catalogo,
      fotos: widget.deps.fotos,
      onSair: widget.onSair,
    );
  }
}
