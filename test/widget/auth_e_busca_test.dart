import 'package:catalogo_jogos/app.dart';
import 'package:catalogo_jogos/repositories/catalogo_externo_repository.dart';
import 'package:catalogo_jogos/viewmodels/busca_viewmodel.dart';
import 'package:catalogo_jogos/views/busca_screen.dart';
import 'package:catalogo_jogos/widgets/jogo_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fakes.dart';

void main() {
  group('AuthGate e sessão', () {
    testWidgets('sem sessão mostra login; dados não são carregados', (
      tester,
    ) async {
      final amb = Ambiente();
      amb.remoto.dados['ana'] = {zelda.id: zelda};
      await tester.pumpWidget(CatalogoJogosApp(deps: amb.deps));

      expect(find.byKey(const Key('botao_entrar')), findsOneWidget);
      expect(find.byType(JogoCard), findsNothing);
    });

    testWidgets('valida campos antes de chamar o serviço', (tester) async {
      final amb = Ambiente();
      await tester.pumpWidget(CatalogoJogosApp(deps: amb.deps));

      await tester.tap(find.byKey(const Key('botao_entrar')));
      await tester.pump();

      expect(find.text('Informe o e-mail'), findsOneWidget);
      expect(
        find.text('A senha precisa ter pelo menos 6 caracteres'),
        findsOneWidget,
      );
    });

    testWidgets('senha errada mostra erro e mantém na tela de login', (
      tester,
    ) async {
      final amb = Ambiente();
      await tester.pumpWidget(CatalogoJogosApp(deps: amb.deps));

      await tester.enterText(
        find.byKey(const Key('campo_email')),
        'ana@teste.com',
      );
      await tester.enterText(find.byKey(const Key('campo_senha')), 'errada1');
      await tester.tap(find.byKey(const Key('botao_entrar')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('erro_login')), findsOneWidget);
      expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
    });

    testWidgets('login abre a lista do UID e logout volta ao login', (
      tester,
    ) async {
      final amb = Ambiente();
      amb.remoto.dados['ana'] = {zelda.id: zelda};
      amb.remoto.dados['outro'] = {hades.id: hades};
      await tester.pumpWidget(CatalogoJogosApp(deps: amb.deps));

      await tester.enterText(
        find.byKey(const Key('campo_email')),
        'ana@teste.com',
      );
      await tester.enterText(find.byKey(const Key('campo_senha')), 'segredo1');
      await tester.tap(find.byKey(const Key('botao_entrar')));
      await tester.pumpAndSettle();

      expect(find.text('Meus Jogos'), findsOneWidget);
      expect(find.text('Zelda'), findsOneWidget);
      expect(find.text('Hades'), findsNothing); // jogo de outro UID

      await tester.tap(find.byKey(const Key('botao_sair')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmar_sair')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('botao_entrar')), findsOneWidget);
      expect(await amb.cache.ler('ana'), isNull);
    });
  });

  group('BuscaScreen (serviço Web)', () {
    Future<void> montar(WidgetTester tester, String corpo, {int status = 200}) {
      final vm = BuscaViewModel(
        CatalogoExternoRepository(cheapSharkFixo(corpo, status: status)),
      );
      return tester.pumpWidget(MaterialApp(home: BuscaScreen(viewModel: vm)));
    }

    testWidgets('mostra resultados convertidos com preço', (tester) async {
      await montar(
        tester,
        '[{"gameID":"1","cheapest":"3.99","external":"Hades","thumb":""}]',
      );
      await tester.enterText(find.byKey(const Key('campo_busca')), 'hades');
      await tester.tap(find.byKey(const Key('botao_buscar')));
      await tester.pumpAndSettle();

      expect(find.text('Hades'), findsOneWidget);
      expect(find.text('A partir de US\$ 3.99'), findsOneWidget);
    });

    testWidgets('falha do serviço mostra erro com nova tentativa', (
      tester,
    ) async {
      await montar(tester, 'fora do ar', status: 503);
      await tester.enterText(find.byKey(const Key('campo_busca')), 'hades');
      await tester.tap(find.byKey(const Key('botao_buscar')));
      await tester.pumpAndSettle();

      expect(find.textContaining('HTTP 503'), findsOneWidget);
      expect(find.byKey(const Key('botao_tentar_novamente')), findsOneWidget);
    });
  });
}
