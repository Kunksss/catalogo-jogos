import 'package:catalogo_jogos/core/ui_state.dart';
import 'package:catalogo_jogos/core/falhas.dart';
import 'package:catalogo_jogos/models/jogo.dart';
import 'package:catalogo_jogos/repositories/auth_repository.dart';
import 'package:catalogo_jogos/repositories/catalogo_externo_repository.dart';
import 'package:catalogo_jogos/repositories/jogo_repository.dart';
import 'package:catalogo_jogos/services/cache_service.dart';
import 'package:catalogo_jogos/services/foto_service.dart';
import 'package:catalogo_jogos/viewmodels/auth_viewmodel.dart';
import 'package:catalogo_jogos/viewmodels/busca_viewmodel.dart';
import 'package:catalogo_jogos/viewmodels/foto_viewmodel.dart';
import 'package:catalogo_jogos/viewmodels/lista_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fakes.dart';

void main() {
  late FakeRemote remoto;
  late CacheService cache;
  late JogoRepository repo;

  setUp(() {
    remoto = FakeRemote();
    cache = novoCache();
    repo = JogoRepository(remoto: remoto, cache: cache);
  });

  group('JogoRepository (estratégia offline)', () {
    test('online: devolve origem remota e grava o cache', () async {
      remoto.dados['a'] = {'1': zelda};
      final r = await repo.carregar('a');

      expect(r.origem, OrigemDados.remoto);
      expect((await cache.ler('a'))!.jogos.single.titulo, 'Zelda');
    });

    test('sem rede e com cache: devolve dados do cache', () async {
      remoto.dados['a'] = {'1': zelda};
      await repo.carregar('a');
      remoto.falha = semRede;

      final r = await repo.carregar('a');
      expect(r.origem, OrigemDados.cache);
      expect(r.jogos.single.titulo, 'Zelda');
      expect(r.salvoEm, isNotNull);
    });

    test('sem rede e sem cache: Falha de conexão', () async {
      remoto.falha = semRede;
      expect(() => repo.carregar('a'), throwsA(isA<Falha>()));
    });

    test('permissão negada NÃO cai para o cache', () async {
      remoto.dados['a'] = {'1': zelda};
      await repo.carregar('a');
      remoto.falha = negado;
      expect(
        () => repo.carregar('a'),
        throwsA(isA<Falha>().having((f) => f.semConexao, 'semConexao', false)),
      );
    });

    test('cache é separado por UID', () async {
      remoto.dados['a'] = {'1': zelda};
      await repo.carregar('a');
      remoto.falha = semRede;
      expect(() => repo.carregar('b'), throwsA(isA<Falha>()));
    });
  });

  group('ListaViewModel (transições de estado)', () {
    test('Carregando → Sucesso', () async {
      remoto.dados['a'] = {'1': zelda, '2': hades};
      final vm = ListaViewModel(repositorio: repo, uid: 'a');
      final estados = <Type>[];
      vm.addListener(() => estados.add(vm.estado.runtimeType));

      await vm.carregar();
      expect(estados, [Carregando<List<Jogo>>, Sucesso<List<Jogo>>]);
      expect(vm.jogos.map((j) => j.titulo), ['Hades', 'Zelda']);
    });

    test('Carregando → Vazio quando não há jogos', () async {
      final vm = ListaViewModel(repositorio: repo, uid: 'a');
      await vm.carregar();
      expect(vm.estado, isA<Vazio<List<Jogo>>>());
    });

    test('Erro → tentar novamente → Sucesso', () async {
      remoto.falha = semRede;
      final vm = ListaViewModel(repositorio: repo, uid: 'a');
      await vm.carregar();
      expect(vm.estado, isA<Erro<List<Jogo>>>());

      remoto
        ..falha = null
        ..dados['a'] = {'1': zelda};
      await vm.carregar();
      expect(vm.estado, isA<Sucesso<List<Jogo>>>());
    });

    test('CRUD: criar, editar e remover atualizam o estado', () async {
      final vm = ListaViewModel(repositorio: repo, uid: 'a');
      await vm.carregar();

      expect(await vm.salvar(hades), isNull);
      expect(vm.jogos.single.titulo, 'Hades');

      expect(await vm.salvar(hades.copyWith(titulo: 'Hades II')), isNull);
      expect(vm.jogos.single.titulo, 'Hades II');
      expect(remoto.dados['a']!.length, 1);

      expect(await vm.remover(hades.id), isNull);
      expect(vm.estado, isA<Vazio<List<Jogo>>>());
    });

    test('offline (dados do cache) bloqueia escrita', () async {
      remoto.dados['a'] = {'1': zelda};
      final vm = ListaViewModel(repositorio: repo, uid: 'a');
      await vm.carregar();
      remoto.falha = semRede;
      await vm.carregar();

      expect(vm.offline, isTrue);
      expect(await vm.salvar(hades), contains('offline'));
      remoto.falha = null;
      expect(remoto.dados['a']!.containsKey(hades.id), isFalse);
    });

    test('falha ao gravar devolve mensagem e mantém a lista', () async {
      remoto.dados['a'] = {'1': zelda};
      final vm = ListaViewModel(repositorio: repo, uid: 'a');
      await vm.carregar();
      remoto.falha = negado;

      expect(await vm.salvar(hades), contains('negado'));
      expect(vm.jogos.single.titulo, 'Zelda');
    });
  });

  group('AuthViewModel', () {
    test('credencial errada expõe mensagem e não cria sessão', () async {
      final auth = FakeAuthService();
      final vm = AuthViewModel(AuthRepository(service: auth, cache: cache));

      expect(await vm.entrar('ana@teste.com', 'errada'), isFalse);
      expect(vm.erro, 'E-mail ou senha incorretos.');
      expect(vm.usuario, isNull);
    });

    test('login cria sessão e logout apaga o cache do UID', () async {
      final auth = FakeAuthService();
      final vm = AuthViewModel(AuthRepository(service: auth, cache: cache));

      expect(await vm.entrar('ana@teste.com', 'segredo1'), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(vm.usuario?.uid, 'ana');

      await cache.salvar('ana', [zelda]);
      await vm.sair();
      await Future<void>.delayed(Duration.zero);
      expect(vm.usuario, isNull);
      expect(await cache.ler('ana'), isNull);
    });
  });

  group('BuscaViewModel', () {
    test('termo curto vira erro sem chamar a API', () async {
      final vm = BuscaViewModel(
        CatalogoExternoRepository(cheapSharkFixo('[]')),
      );
      await vm.buscar('a');
      expect(vm.estado, isA<Erro<Object>>());
    });

    test('falha do serviço vira Erro; resposta vazia vira Vazio', () async {
      final erro = BuscaViewModel(
        CatalogoExternoRepository(cheapSharkFixo('x', status: 503)),
      );
      await erro.buscar('zelda');
      expect(erro.estado, isA<Erro<Object>>());

      final vazio = BuscaViewModel(
        CatalogoExternoRepository(cheapSharkFixo('[]')),
      );
      await vazio.buscar('zelda');
      expect(vazio.estado, isA<Vazio<Object>>());
    });
  });

  group('FotoViewModel (permissão da câmera)', () {
    late FakeFotoService fotos;
    late FotoViewModel vm;
    setUp(() {
      fotos = FakeFotoService();
      vm = FotoViewModel(service: fotos, uid: 'a', jogoId: '1');
    });

    test('permissão concedida → foto pronta', () async {
      await vm.usarCamera();
      expect(vm.etapa, EtapaFoto.pronta);
      expect(vm.caminho, isNotNull);
    });

    test('permissão negada → alternativa pela galeria funciona', () async {
      fotos.permissao = PermissaoCamera.negada;
      await vm.usarCamera();
      expect(vm.etapa, EtapaFoto.permissaoNegada);
      expect(vm.caminho, isNull);

      await vm.usarGaleria();
      expect(vm.etapa, EtapaFoto.pronta);
    });

    test('permissão bloqueada → oferece configurações', () async {
      fotos.permissao = PermissaoCamera.bloqueada;
      await vm.usarCamera();
      expect(vm.etapa, EtapaFoto.permissaoBloqueada);
      await vm.abrirConfiguracoes();
      expect(fotos.aberturasConfiguracoes, 1);
    });

    test('câmera indisponível e cancelamento não quebram o fluxo', () async {
      fotos.cameraQuebrada = true;
      await vm.usarCamera();
      expect(vm.etapa, EtapaFoto.indisponivel);

      fotos.cancelar = true;
      await vm.usarGaleria();
      expect(vm.etapa, EtapaFoto.inicial);
    });
  });
}
