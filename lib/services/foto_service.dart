import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

enum PermissaoCamera { concedida, negada, bloqueada }

/// Recurso nativo: câmera (com permissão em tempo de execução) e, como
/// alternativa sem permissão, o seletor de fotos do sistema.
///
/// Privacidade: a foto é reduzida (máx. 1024 px, qualidade 70), gravada só
/// no armazenamento privado do app e nunca enviada ao Firestore nem a logs.
abstract class FotoService {
  Future<PermissaoCamera> pedirPermissaoCamera();
  Future<String?> tirarFoto(String uid, String jogoId);
  Future<String?> escolherDaGaleria(String uid, String jogoId);
  Future<String?> fotoExistente(String uid, String jogoId);
  Future<void> apagar(String uid, String jogoId);
  Future<bool> abrirConfiguracoes();
}

class DeviceFotoService implements FotoService {
  DeviceFotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PermissaoCamera> pedirPermissaoCamera() async {
    final status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) {
      return PermissaoCamera.concedida;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return PermissaoCamera.bloqueada;
    }
    return PermissaoCamera.negada;
  }

  @override
  Future<String?> tirarFoto(String uid, String jogoId) =>
      _capturar(ImageSource.camera, uid, jogoId);

  @override
  Future<String?> escolherDaGaleria(String uid, String jogoId) =>
      _capturar(ImageSource.gallery, uid, jogoId);

  Future<String?> _capturar(ImageSource origem, String uid, String id) async {
    final arquivo = await _picker.pickImage(
      source: origem,
      maxWidth: 1024,
      imageQuality: 70,
      requestFullMetadata: false,
    );
    if (arquivo == null) {
      return null; // usuário cancelou
    }
    final destino = await _arquivo(uid, id);
    await destino.parent.create(recursive: true);
    await File(arquivo.path).copy(destino.path);
    return destino.path;
  }

  @override
  Future<String?> fotoExistente(String uid, String jogoId) async {
    final f = await _arquivo(uid, jogoId);
    return await f.exists() ? f.path : null;
  }

  @override
  Future<void> apagar(String uid, String jogoId) async {
    final f = await _arquivo(uid, jogoId);
    if (await f.exists()) {
      await f.delete();
    }
  }

  @override
  Future<bool> abrirConfiguracoes() => openAppSettings();

  Future<File> _arquivo(String uid, String jogoId) async {
    final base = await getApplicationDocumentsDirectory();
    return File('${base.path}/fotos/$uid/$jogoId.jpg');
  }
}
