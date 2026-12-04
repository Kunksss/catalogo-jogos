enum StatusJogo {
  queroJogar('Quero jogar'),
  jogando('Jogando'),
  zerado('Zerado'),
  abandonado('Abandonado');

  const StatusJogo(this.rotulo);

  final String rotulo;

  static StatusJogo porNome(String? nome) {
    return StatusJogo.values.firstWhere(
      (s) => s.name == nome,
      orElse: () => StatusJogo.queroJogar,
    );
  }
}

class Jogo {
  const Jogo({
    required this.id,
    required this.titulo,
    required this.plataforma,
    required this.status,
    this.descricao = '',
    this.capaUrl,
    this.precoMinimo,
    this.atualizadoEm,
  });

  final String id;
  final String titulo;
  final String plataforma;
  final StatusJogo status;
  final String descricao;

  /// Capa vinda do serviço Web (CheapShark). A foto tirada com a câmera
  /// nunca é enviada ao Firestore: fica só no aparelho (ver FotoLocalService).
  final String? capaUrl;

  /// Menor preço encontrado no serviço Web, em dólares.
  final double? precoMinimo;
  final DateTime? atualizadoEm;

  static int _sequencia = 0;

  static String gerarId() {
    _sequencia++;
    return '${DateTime.now().microsecondsSinceEpoch}-$_sequencia';
  }

  Jogo copyWith({
    String? titulo,
    String? plataforma,
    StatusJogo? status,
    String? descricao,
    String? capaUrl,
    double? precoMinimo,
    DateTime? atualizadoEm,
  }) {
    return Jogo(
      id: id,
      titulo: titulo ?? this.titulo,
      plataforma: plataforma ?? this.plataforma,
      status: status ?? this.status,
      descricao: descricao ?? this.descricao,
      capaUrl: capaUrl ?? this.capaUrl,
      precoMinimo: precoMinimo ?? this.precoMinimo,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    );
  }

  /// Formato gravado no Firestore e no cache local. O [ownerId] é exigido
  /// pelas regras de segurança e precisa ser igual ao UID do caminho.
  Map<String, dynamic> toMap({required String ownerId}) {
    return {
      'titulo': titulo,
      'plataforma': plataforma,
      'status': status.name,
      'descricao': descricao,
      'capaUrl': capaUrl,
      'precoMinimo': precoMinimo,
      'ownerId': ownerId,
      'atualizadoEm': (atualizadoEm ?? DateTime.now()).millisecondsSinceEpoch,
    };
  }

  factory Jogo.fromMap(String id, Map<String, dynamic> mapa) {
    final atualizado = mapa['atualizadoEm'];
    return Jogo(
      id: id,
      titulo: (mapa['titulo'] as String?) ?? '',
      plataforma: (mapa['plataforma'] as String?) ?? '',
      status: StatusJogo.porNome(mapa['status'] as String?),
      descricao: (mapa['descricao'] as String?) ?? '',
      capaUrl: mapa['capaUrl'] as String?,
      precoMinimo: (mapa['precoMinimo'] as num?)?.toDouble(),
      atualizadoEm: atualizado is int
          ? DateTime.fromMillisecondsSinceEpoch(atualizado)
          : null,
    );
  }
}
