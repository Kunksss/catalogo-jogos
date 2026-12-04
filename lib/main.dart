import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalogo_externo_repository.dart';
import 'repositories/jogo_repository.dart';
import 'services/auth_service.dart';
import 'services/cache_service.dart';
import 'services/cheapshark_service.dart';
import 'services/foto_service.dart';
import 'services/jogos_remote_service.dart';

/// Monta as dependências reais (Firebase, HTTP, SharedPreferences, câmera).
Future<Dependencias> criarDependencias() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // O offline é tratado pelo nosso cache explícito (CacheService), e não
  // pela fila interna do Firestore: assim a origem do dado é sempre visível.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: false,
  );
  final cache = CacheService();
  return Dependencias(
    auth: AuthRepository(service: FirebaseAuthService(), cache: cache),
    jogos: JogoRepository(remoto: FirestoreJogosService(), cache: cache),
    catalogo: CatalogoExternoRepository(CheapSharkService()),
    fotos: DeviceFotoService(),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await criarDependencias();
  runApp(CatalogoJogosApp(deps: deps));
}
