import 'dart:async';

import 'package:catalogo_jogos/app.dart';
import 'package:catalogo_jogos/core/falhas.dart';
import 'package:catalogo_jogos/models/jogo.dart';
import 'package:catalogo_jogos/repositories/auth_repository.dart';
import 'package:catalogo_jogos/repositories/catalogo_externo_repository.dart';
import 'package:catalogo_jogos/repositories/jogo_repository.dart';
import 'package:catalogo_jogos/services/auth_service.dart';
import 'package:catalogo_jogos/services/cache_service.dart';
import 'package:catalogo_jogos/services/cheapshark_service.dart';
import 'package:catalogo_jogos/services/foto_service.dart';
import 'package:catalogo_jogos/services/jogos_remote_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const semRede = Falha('Sem conexão com o servidor.', semConexao: true);
const negado = Falha('Acesso negado pelas regras de segurança.');

class FakeAuthService implements AuthService {
  final _controle = StreamController<Usuario?>.broadcast();
  final Map<String, String> contas = {'ana@teste.com': 'segredo1'};
  Usuario? _atual;

  void logar(String uid) {
    _atual = Usuario(uid: uid, email: '$uid@teste.com');
    _controle.add(_atual);
  }

  @override
  Stream<Usuario?> get mudancas => _controle.stream;

  @override
  Usuario? get atual => _atual;

  @override
  Future<void> entrar(String email, String senha) async {
    if (contas[email] != senha) {
      throw const Falha('E-mail ou senha incorretos.');
    }
    logar(email.split('@').first);
  }

  @override
  Future<void> cadastrar(String email, String senha) async {
    if (contas.containsKey(email)) {
      throw const Falha('Este e-mail já possui cadastro.');
    }
    contas[email] = senha;
    logar(email.split('@').first);
  }

  @override
  Future<void> sair() async {
    _atual = null;
    _controle.add(null);
  }
}

/// Firestore em memória, separado por UID, com falha configurável.
class FakeRemote implements JogosRemoteService {
  final Map<String, Map<String, Jogo>> dados = {};
  Falha? falha;
  Completer<void>? segurar;

  @override
  Future<List<Jogo>> listar(String uid) async {
    if (segurar != null) await segurar!.future;
    if (falha != null) throw falha!;
    final lista = (dados[uid] ?? {}).values.toList()
      ..sort((a, b) => a.titulo.compareTo(b.titulo));
    return lista;
  }

  @override
  Future<void> salvar(String uid, Jogo jogo) async {
    if (falha != null) throw falha!;
    (dados[uid] ??= {})[jogo.id] = jogo;
  }

  @override
  Future<void> remover(String uid, String id) async {
    if (falha != null) throw falha!;
    dados[uid]?.remove(id);
  }
}

class FakeFotoService implements FotoService {
  PermissaoCamera permissao = PermissaoCamera.concedida;
  bool cancelar = false;
  bool cameraQuebrada = false;
  final Set<String> salvas = {};
  int aberturasConfiguracoes = 0;

  @override
  Future<PermissaoCamera> pedirPermissaoCamera() async => permissao;

  @override
  Future<String?> tirarFoto(String uid, String jogoId) async {
    if (cameraQuebrada) throw Exception('sem câmera');
    return _salvar(uid, jogoId);
  }

  @override
  Future<String?> escolherDaGaleria(String uid, String jogoId) async =>
      _salvar(uid, jogoId);

  String? _salvar(String uid, String jogoId) {
    if (cancelar) return null;
    final c = '/fake/$uid/$jogoId.jpg';
    salvas.add(c);
    return c;
  }

  @override
  Future<String?> fotoExistente(String uid, String jogoId) async {
    final c = '/fake/$uid/$jogoId.jpg';
    return salvas.contains(c) ? c : null;
  }

  @override
  Future<void> apagar(String uid, String jogoId) async =>
      salvas.remove('/fake/$uid/$jogoId.jpg');

  @override
  Future<bool> abrirConfiguracoes() async {
    aberturasConfiguracoes++;
    return true;
  }
}

CacheService novoCache([Map<String, Object> inicial = const {}]) {
  SharedPreferences.setMockInitialValues(inicial);
  return CacheService();
}

CheapSharkService cheapSharkFixo(String corpo, {int status = 200}) =>
    CheapSharkService(
      cliente: MockClient((_) async => http.Response(corpo, status)),
    );

const zelda = Jogo(
  id: '1',
  titulo: 'Zelda',
  plataforma: 'Switch',
  status: StatusJogo.jogando,
  descricao: 'Aventura em Hyrule',
);
const hades = Jogo(
  id: '2',
  titulo: 'Hades',
  plataforma: 'PC',
  status: StatusJogo.zerado,
);

class Ambiente {
  Ambiente() {
    cache = novoCache();
    deps = Dependencias(
      auth: AuthRepository(service: auth, cache: cache),
      jogos: JogoRepository(remoto: remoto, cache: cache),
      catalogo: CatalogoExternoRepository(cheapSharkFixo('[]')),
      fotos: fotos,
    );
  }

  final auth = FakeAuthService();
  final remoto = FakeRemote();
  final fotos = FakeFotoService();
  late final CacheService cache;
  late final Dependencias deps;
}
