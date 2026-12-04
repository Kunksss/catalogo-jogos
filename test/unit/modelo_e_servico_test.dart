import 'package:catalogo_jogos/core/falhas.dart';
import 'package:catalogo_jogos/models/jogo.dart';
import 'package:catalogo_jogos/services/cheapshark_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../fakes/fakes.dart';

void main() {
  group('Jogo (conversão Firestore/cache)', () {
    test('toMap e fromMap preservam os campos e gravam ownerId', () {
      const original = Jogo(
        id: 'x',
        titulo: 'Celeste',
        plataforma: 'PC',
        status: StatusJogo.zerado,
        descricao: 'Plataforma',
        capaUrl: 'https://img/celeste.jpg',
        precoMinimo: 4.99,
      );
      final mapa = original.toMap(ownerId: 'uid-a');
      final volta = Jogo.fromMap('x', mapa);

      expect(mapa['ownerId'], 'uid-a');
      expect(mapa['status'], 'zerado');
      expect(volta.titulo, 'Celeste');
      expect(volta.status, StatusJogo.zerado);
      expect(volta.precoMinimo, 4.99);
      expect(volta.capaUrl, 'https://img/celeste.jpg');
    });

    test('status desconhecido vira "Quero jogar" em vez de quebrar', () {
      final j = Jogo.fromMap('y', {'titulo': 'A', 'status': '???'});
      expect(j.status, StatusJogo.queroJogar);
    });
  });

  group('CheapSharkService', () {
    const json = '''
[
 {"gameID":"612","cheapest":"3.99","external":"Hades",
  "thumb":"https://cdn.cloudflare.steamstatic.com/hades.jpg"},
 {"gameID":"99","cheapest":"abc","external":""}
]''';

    test('converte JSON válido e descarta item malformado', () async {
      final r = await cheapSharkFixo(json).buscar('hades');
      expect(r, hasLength(1));
      expect(r.first.titulo, 'Hades');
      expect(r.first.precoMinimo, 3.99);
      expect(r.first.capaUrl, startsWith('https://'));
    });

    test('HTTP 500 vira Falha com mensagem segura', () async {
      expect(
        () => cheapSharkFixo('erro', status: 500).buscar('hades'),
        throwsA(
          isA<Falha>().having((f) => f.mensagem, 'mensagem', contains('500')),
        ),
      );
    });

    test('resposta que não é lista vira Falha', () async {
      expect(
        () => cheapSharkFixo('{"erro":true}').buscar('hades'),
        throwsA(isA<Falha>()),
      );
    });

    test('timeout vira Falha de conexão', () async {
      final lento = CheapSharkService(
        timeout: const Duration(milliseconds: 10),
        cliente: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.Response('[]', 200);
        }),
      );
      expect(
        () => lento.buscar('hades'),
        throwsA(isA<Falha>().having((f) => f.semConexao, 'semConexao', true)),
      );
    });

    test('sem rede (ClientException) vira Falha de conexão', () async {
      final offline = CheapSharkService(
        cliente: MockClient((_) => throw http.ClientException('offline')),
      );
      expect(
        () => offline.buscar('hades'),
        throwsA(isA<Falha>().having((f) => f.semConexao, 'semConexao', true)),
      );
    });

    test('termo vazio não faz requisição', () async {
      var chamadas = 0;
      final s = CheapSharkService(
        cliente: MockClient((_) async {
          chamadas++;
          return http.Response('[]', 200);
        }),
      );
      expect(await s.buscar('   '), isEmpty);
      expect(chamadas, 0);
    });
  });
}
