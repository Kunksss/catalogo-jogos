import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/falhas.dart';
import '../models/jogo_externo.dart';

/// Integração com a API pública CheapShark (sem chave de acesso).
/// Documentação: https://apidocs.cheapshark.com/
///
/// Responsabilidade única: fazer a requisição HTTP, converter o JSON em
/// [JogoExterno] e transformar qualquer falha em [Falha] com mensagem segura.
class CheapSharkService {
  CheapSharkService({
    http.Client? cliente,
    this.timeout = const Duration(seconds: 8),
  }) : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  final Duration timeout;

  static const _host = 'www.cheapshark.com';

  Future<List<JogoExterno>> buscar(String titulo) async {
    final termo = titulo.trim();
    if (termo.isEmpty) {
      return const [];
    }
    final uri = Uri.https(_host, '/api/1.0/games', {
      'title': termo,
      'limit': '15',
    });

    final http.Response resposta;
    try {
      resposta = await _cliente.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const Falha(
        'O serviço de preços demorou para responder. Tente novamente.',
        semConexao: true,
      );
    } on http.ClientException {
      throw const Falha(
        'Sem conexão com o serviço de preços.',
        semConexao: true,
      );
    }

    if (resposta.statusCode != 200) {
      throw Falha(
        'Serviço de preços indisponível (HTTP ${resposta.statusCode}).',
      );
    }

    final Object? corpo;
    try {
      corpo = jsonDecode(utf8.decode(resposta.bodyBytes));
    } on FormatException {
      throw const Falha('Resposta inválida do serviço de preços.');
    }
    if (corpo is! List) {
      throw const Falha('Resposta inválida do serviço de preços.');
    }

    // Itens malformados são descartados individualmente; o restante é usado.
    final resultados = <JogoExterno>[];
    for (final item in corpo) {
      if (item is Map<String, dynamic>) {
        try {
          resultados.add(JogoExterno.fromJson(item));
        } on FormatException {
          continue;
        }
      }
    }
    return resultados;
  }
}
