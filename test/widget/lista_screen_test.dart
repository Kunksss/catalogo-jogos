import 'dart:async';

import 'package:catalogo_jogos/models/jogo.dart';
import 'package:catalogo_jogos/repositories/jogo_repository.dart';
import 'package:catalogo_jogos/services/foto_service.dart';
import 'package:catalogo_jogos/theme/app_theme.dart';
import 'package:catalogo_jogos/viewmodels/lista_viewmodel.dart';
import 'package:catalogo_jogos/views/lista_screen.dart';
import 'package:catalogo_jogos/widgets/jogo_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fakes.dart';

class _Tela {
  _Tela(this.vm, this.remoto, this.fotos);
  final ListaViewModel vm;
  final FakeRemote remoto;
  final FakeFotoService fotos;
}

Future<_Tela> _montar(
  WidgetTester tester, {
  List<Jogo> iniciais = const [],
  FakeRemote? remoto,
  bool carregar = true,
}) async {
  final r = remoto ?? FakeRemote();
  r.dados['u'] = {for (final j in iniciais) j.id: j};
  final fotos = FakeFotoService();
  final vm = ListaViewModel(
    repositorio: JogoRepository(remoto: r, cache: novoCache()),
    uid: 'u',
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: ListaScreen(viewModel: vm, onSair: () async {}, fotos: fotos),
    ),
  );
  if (carregar) {
    await vm.carregar();
    await tester.pumpAndSettle();
  }
  return _Tela(vm, r, fotos);
}

void main() {
  group('estados da lista', () {
    testWidgets('mostra indicador enquanto carrega', (tester) async {
      final remoto = FakeRemote()..segurar = Completer<void>();
      final t = await _montar(tester, remoto: remoto, carregar: false);
      unawaited(t.vm.carregar());
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Carregando seus jogos...'), findsOneWidget);

      remoto.segurar!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Nenhum jogo cadastrado'), findsOneWidget);
    });

    testWidgets('mostra o estado vazio quando não há jogos', (tester) async {
      await _montar(tester);

      expect(find.text('Nenhum jogo cadastrado'), findsOneWidget);
      expect(find.byType(JogoCard), findsNothing);
    });

    testWidgets('erro mostra mensagem e "Tentar novamente" recupera', (
      tester,
    ) async {
      final remoto = FakeRemote()..falha = semRede;
      final t = await _montar(tester, remoto: remoto);

      expect(find.byKey(const Key('mensagem_erro')), findsOneWidget);
      expect(
        find.text('Sem conexão e nenhum dado salvo neste aparelho.'),
        findsOneWidget,
      );

      t.remoto
        ..falha = null
        ..dados['u'] = {zelda.id: zelda};
      await tester.tap(find.byKey(const Key('botao_tentar_novamente')));
      await tester.pumpAndSettle();

      expect(find.byType(JogoCard), findsOneWidget);
      expect(find.byKey(const Key('mensagem_erro')), findsNothing);
    });

    testWidgets('offline com cache mostra faixa e bloqueia novo jogo', (
      tester,
    ) async {
      final t = await _montar(tester, iniciais: const [zelda]);
      t.remoto.falha = semRede;
      await t.vm.carregar();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('banner_offline')), findsOneWidget);
      expect(find.byType(JogoCard), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Novo jogo'), findsOneWidget); // continua na lista
      expect(find.textContaining('Você está offline'), findsOneWidget);
    });
  });

  testWidgets('mostra um card para cada jogo da coleção', (tester) async {
    await _montar(tester, iniciais: const [zelda, hades]);

    expect(find.byType(JogoCard), findsNWidgets(2));
    expect(find.text('Zelda'), findsOneWidget);
    expect(find.text('Hades'), findsOneWidget);
  });

  testWidgets('rejeita título vazio e mostra mensagem de erro', (tester) async {
    final t = await _montar(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('botao_salvar')));
    await tester.pump();

    expect(find.text('Informe o título'), findsOneWidget);
    expect(t.remoto.dados['u'], isEmpty);
  });

  testWidgets('cria um jogo e ele é persistido no repositório remoto', (
    tester,
  ) async {
    final t = await _montar(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('campo_titulo')), 'Celeste');
    await tester.enterText(find.byKey(const Key('campo_plataforma')), 'PC');
    await tester.tap(find.byKey(const Key('botao_salvar')));
    await tester.pumpAndSettle();

    expect(t.remoto.dados['u']!.values.single.titulo, 'Celeste');
    expect(find.byType(JogoCard), findsOneWidget);
    expect(find.text('Jogo salvo'), findsOneWidget);
  });

  testWidgets('tocar no card abre o detalhe com os dados do jogo', (
    tester,
  ) async {
    await _montar(tester, iniciais: const [zelda, hades]);

    await tester.tap(find.text('Zelda'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes'), findsOneWidget);
    expect(find.text('Switch'), findsOneWidget);
    expect(find.text('Jogando'), findsOneWidget);
    expect(find.text('Aventura em Hyrule'), findsOneWidget);
  });

  testWidgets('detalhe de jogo sem descrição mostra o aviso', (tester) async {
    await _montar(tester, iniciais: const [zelda, hades]);

    await tester.tap(find.text('Hades'));
    await tester.pumpAndSettle();

    expect(find.text('Sem descrição'), findsOneWidget);
  });

  testWidgets('editar pela lista preserva o id e não duplica o item', (
    tester,
  ) async {
    final t = await _montar(tester, iniciais: const [zelda, hades]);

    await tester.tap(find.byTooltip('Editar Zelda'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('campo_titulo')),
      'Zelda Tears of the Kingdom',
    );
    await tester.tap(find.byKey(const Key('botao_salvar')));
    await tester.pumpAndSettle();

    expect(find.byType(JogoCard), findsNWidgets(2));
    expect(find.text('Zelda Tears of the Kingdom'), findsOneWidget);
    expect(t.vm.buscar('1')!.descricao, 'Aventura em Hyrule');
    expect(t.remoto.dados['u']!.length, 2);
  });

  testWidgets('editar pelo detalhe atualiza o detalhe e a lista', (
    tester,
  ) async {
    final t = await _montar(tester, iniciais: const [zelda, hades]);

    await tester.tap(find.text('Zelda'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar jogo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('campo_titulo')),
      'Zelda Remix',
    );
    await tester.enterText(
      find.byKey(const Key('campo_descricao')),
      'Nova descrição',
    );
    await tester.tap(find.byKey(const Key('botao_salvar')));
    await tester.pumpAndSettle();

    expect(find.text('Zelda Remix'), findsOneWidget);
    expect(find.text('Nova descrição'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(JogoCard), findsNWidgets(2));
    expect(t.remoto.dados['u']!['1']!.descricao, 'Nova descrição');
  });

  testWidgets('cancelar o formulário não altera a coleção', (tester) async {
    final t = await _montar(tester, iniciais: const [zelda, hades]);

    await tester.tap(find.byTooltip('Editar Zelda'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('campo_titulo')), 'Alterado');
    await tester.tap(find.byKey(const Key('botao_cancelar')));
    await tester.pumpAndSettle();

    expect(t.remoto.dados['u']!['1']!.titulo, 'Zelda');
    expect(find.text('Alterado'), findsNothing);
  });

  testWidgets('remover pelo detalhe volta à lista sem o item', (tester) async {
    final t = await _montar(tester, iniciais: const [zelda, hades]);

    await tester.tap(find.text('Hades'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remover jogo'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes'), findsNothing);
    expect(find.byType(JogoCard), findsOneWidget);
    expect(t.remoto.dados['u']!.containsKey('2'), isFalse);
  });

  testWidgets('câmera negada mostra aviso e a galeria continua disponível', (
    tester,
  ) async {
    final t = await _montar(tester, iniciais: const [hades]);
    t.fotos.permissao = PermissaoCamera.negada;

    await tester.tap(find.text('Hades'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('botao_camera')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('aviso_permissao')), findsOneWidget);
    expect(find.textContaining('Permissão de câmera negada'), findsOneWidget);

    await tester.tap(find.byKey(const Key('botao_galeria')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aviso_permissao')), findsNothing);
    expect(find.byKey(const Key('botao_remover_foto')), findsOneWidget);
  });

  testWidgets('usa lista em tela estreita e grade em tela larga', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 800);

    await _montar(tester, iniciais: const [zelda, hades]);

    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(GridView), findsNothing);

    tester.view.physicalSize = const Size(900, 800);
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
