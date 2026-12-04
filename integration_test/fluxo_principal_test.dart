// Jornada crítica no aparelho/emulador contra o Firebase real (Auth +
// Firestore + regras). Cria uma conta descartável, executa o CRUD, faz
// logout/login e, na limpeza, apaga os documentos e a própria conta.
//
// Executar:  flutter test integration_test -d <id-do-emulador>
import 'dart:math';

import 'package:catalogo_jogos/app.dart';
import 'package:catalogo_jogos/main.dart' as app;
import 'package:catalogo_jogos/widgets/jogo_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> _esperar(
  WidgetTester tester,
  Finder alvo, {
  Duration limite = const Duration(seconds: 20),
}) async {
  final fim = DateTime.now().add(limite);
  while (DateTime.now().isBefore(fim)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (alvo.evaluate().isNotEmpty) {
      return;
    }
  }
  final naTela = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .join(' | ');
  throw TestFailure('Tempo esgotado esperando $alvo. Na tela: $naTela');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cadastro → CRUD no Firestore → logout → login → limpeza', (
    tester,
  ) async {
    final sufixo = Random().nextInt(1 << 32).toRadixString(16);
    final email = 'it-$sufixo@exemplo-teste.com';
    final senha = 'Teste-$sufixo';

    final Dependencias deps = await app.criarDependencias();
    // Garante início sem sessão (aparelho pode ter login anterior).
    await FirebaseAuth.instance.signOut();
    await tester.pumpWidget(CatalogoJogosApp(deps: deps));
    await _esperar(tester, find.byKey(const Key('botao_entrar')));

    try {
      // 1. Cadastro
      await tester.tap(find.byKey(const Key('alternar_cadastro')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo_email')), email);
      await tester.enterText(find.byKey(const Key('campo_senha')), senha);
      await tester.tap(find.byKey(const Key('botao_entrar')));
      await _esperar(tester, find.text('Nenhum jogo cadastrado'));
      final uid = FirebaseAuth.instance.currentUser!.uid;

      // 2. Create
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo_titulo')), 'Hades');
      await tester.enterText(find.byKey(const Key('campo_plataforma')), 'PC');
      await tester.tap(find.byKey(const Key('botao_salvar')));
      await _esperar(tester, find.byType(JogoCard));

      final docs = await FirebaseFirestore.instance
          .collection('users/$uid/jogos')
          .get();
      expect(docs.docs, hasLength(1));
      expect(docs.docs.single.data()['ownerId'], uid);

      // 3. Update
      await tester.tap(find.byTooltip('Editar Hades'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo_titulo')), 'Hades II');
      await tester.tap(find.byKey(const Key('botao_salvar')));
      await _esperar(tester, find.text('Hades II'));

      // 4. Logout e novo login: dado continua no Firestore
      await tester.tap(find.byKey(const Key('botao_sair')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmar_sair')));
      await _esperar(tester, find.byKey(const Key('botao_entrar')));

      await tester.enterText(find.byKey(const Key('campo_email')), email);
      await tester.enterText(find.byKey(const Key('campo_senha')), senha);
      await tester.tap(find.byKey(const Key('botao_entrar')));
      await _esperar(tester, find.text('Hades II'));

      // 5. Delete
      await tester.tap(find.byTooltip('Remover Hades II'));
      await _esperar(tester, find.text('Nenhum jogo cadastrado'));
      final depois = await FirebaseFirestore.instance
          .collection('users/$uid/jogos')
          .get();
      expect(depois.docs, isEmpty);
    } finally {
      // Limpeza: remove documentos restantes e a conta de teste.
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final restantes = await FirebaseFirestore.instance
            .collection('users/${user.uid}/jogos')
            .get();
        for (final d in restantes.docs) {
          await d.reference.delete();
        }
        await user.delete();
      }
    }
  });
}
