/// Resultado convertido da API pública CheapShark (`/api/1.0/games`).
class JogoExterno {
  const JogoExterno({
    required this.idExterno,
    required this.titulo,
    required this.capaUrl,
    required this.precoMinimo,
  });

  final String idExterno;
  final String titulo;
  final String? capaUrl;
  final double? precoMinimo;

  /// Converte um item do JSON. Lança [FormatException] se faltar campo
  /// obrigatório, para que o Service transforme em erro seguro.
  factory JogoExterno.fromJson(Map<String, dynamic> json) {
    final id = json['gameID'];
    final titulo = json['external'];
    if (id is! String || titulo is! String || titulo.isEmpty) {
      throw const FormatException('Item sem gameID ou título');
    }
    final thumb = json['thumb'];
    return JogoExterno(
      idExterno: id,
      titulo: titulo,
      capaUrl: thumb is String && thumb.startsWith('https://') ? thumb : null,
      precoMinimo: double.tryParse('${json['cheapest']}'),
    );
  }
}
