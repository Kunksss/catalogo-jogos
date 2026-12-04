import 'package:flutter/foundation.dart';

import '../services/foto_service.dart';

enum EtapaFoto {
  inicial,
  carregando,
  pronta,

  /// Permissão negada agora: oferecer galeria ou nova tentativa.
  permissaoNegada,

  /// Negada permanentemente: oferecer galeria ou abrir configurações.
  permissaoBloqueada,

  /// Câmera ausente/indisponível: oferecer galeria.
  indisponivel,
}

/// Fluxo do recurso nativo para a foto de capa de um jogo.
class FotoViewModel extends ChangeNotifier {
  FotoViewModel({
    required this.service,
    required this.uid,
    required this.jogoId,
  });

  final FotoService service;
  final String uid;
  final String jogoId;

  EtapaFoto _etapa = EtapaFoto.inicial;
  EtapaFoto get etapa => _etapa;

  String? _caminho;
  String? get caminho => _caminho;

  /// Muda a cada nova foto para a View descartar a imagem antiga do cache.
  int _versao = 0;
  int get versao => _versao;

  Future<void> carregarExistente() async {
    _caminho = await service.fotoExistente(uid, jogoId);
    _etapa = _caminho == null ? EtapaFoto.inicial : EtapaFoto.pronta;
    notifyListeners();
  }

  Future<void> usarCamera() async {
    _mudar(EtapaFoto.carregando);
    final permissao = await service.pedirPermissaoCamera();
    switch (permissao) {
      case PermissaoCamera.negada:
        _mudar(EtapaFoto.permissaoNegada);
        return;
      case PermissaoCamera.bloqueada:
        _mudar(EtapaFoto.permissaoBloqueada);
        return;
      case PermissaoCamera.concedida:
        break;
    }
    try {
      _aplicar(await service.tirarFoto(uid, jogoId));
    } on Exception {
      _mudar(EtapaFoto.indisponivel);
    }
  }

  /// Alternativa sem permissão de câmera (seletor de fotos do sistema).
  Future<void> usarGaleria() async {
    _mudar(EtapaFoto.carregando);
    try {
      _aplicar(await service.escolherDaGaleria(uid, jogoId));
    } on Exception {
      _mudar(EtapaFoto.indisponivel);
    }
  }

  Future<void> abrirConfiguracoes() => service.abrirConfiguracoes();

  Future<void> remover() async {
    await service.apagar(uid, jogoId);
    _caminho = null;
    _mudar(EtapaFoto.inicial);
  }

  void _aplicar(String? novo) {
    if (novo != null) {
      _caminho = novo;
      _versao++;
    }
    // Cancelar mantém a foto anterior, se houver.
    _mudar(_caminho == null ? EtapaFoto.inicial : EtapaFoto.pronta);
  }

  void _mudar(EtapaFoto e) {
    _etapa = e;
    notifyListeners();
  }
}
