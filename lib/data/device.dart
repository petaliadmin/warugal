import 'dart:async';
import 'dart:typed_data';

/// Ce que l'application demande au téléphone : appareil photo, micro,
/// haut-parleur, notifications.
///
/// Les vraies implémentations sont dans `lib/platform/` ; celles-ci, sans
/// effet, servent aux données fictives et aux tests.
class Device {
  const Device({
    this.photos = const NoPhotos(),
    this.recorder = const NoRecorder(),
    this.player = const NoPlayer(),
    this.push,
    this.files = const NoFiles(),
  });

  final PhotoSource photos;
  final VoiceRecorder recorder;
  final VoicePlayer player;

  /// Nul si les notifications ne sont pas configurées pour cette version.
  final PushChannel? push;

  /// Fichiers déjà téléchargés : photos et vocaux ne changent jamais.
  final FileCache files;
}

abstract interface class PhotoSource {
  /// Photo réduite à 1280 px au plus, en JPEG ; nulle si le membre renonce.
  /// [front] : caméra de face (selfie), sinon celle de dos (une pièce).
  Future<Uint8List?> pick({required bool camera, bool front = true});
}

/// Un vocal enregistré, au format AAC dans un fichier .m4a.
class RecordedVoice {
  const RecordedVoice(this.bytes, this.seconds);

  final Uint8List bytes;
  final int seconds;
}

abstract interface class VoiceRecorder {
  /// Faux si le micro est refusé ou indisponible.
  Future<bool> start();

  /// Nul si rien n'a été enregistré.
  Future<RecordedVoice?> stop();

  Future<void> cancel();
}

abstract interface class VoicePlayer {
  /// Joue [bytes] ; [onDone] est appelé à la fin ou à l'arrêt.
  Future<void> play(Uint8List bytes, {void Function()? onDone});

  Future<void> stop();
}

/// Notifications reçues par Firebase Cloud Messaging.
abstract interface class PushChannel {
  /// `android` ou `ios`.
  String get platform;

  /// Demande l'autorisation si besoin. Nul si le membre refuse.
  Future<String?> token();

  Stream<String> get tokenRefresh;

  /// Notification reçue pendant que l'application est ouverte.
  Stream<Map<String, String>> get received;

  /// Notification touchée par le membre.
  Stream<Map<String, String>> get opened;

  /// Notification touchée alors que l'application était fermée.
  Future<Map<String, String>?> initial();

  Future<void> forget();
}

abstract interface class FileCache {
  Future<Uint8List?> read(String key);
  Future<void> write(String key, Uint8List bytes);
}

class NoPhotos implements PhotoSource {
  const NoPhotos();

  @override
  Future<Uint8List?> pick({required bool camera, bool front = true}) async =>
      null;
}

class NoRecorder implements VoiceRecorder {
  const NoRecorder();

  @override
  Future<bool> start() async => false;

  @override
  Future<RecordedVoice?> stop() async => null;

  @override
  Future<void> cancel() async {}
}

class NoPlayer implements VoicePlayer {
  const NoPlayer();

  @override
  Future<void> play(Uint8List bytes, {void Function()? onDone}) async =>
      onDone?.call();

  @override
  Future<void> stop() async {}
}

class NoFiles implements FileCache {
  const NoFiles();

  @override
  Future<Uint8List?> read(String key) async => null;

  @override
  Future<void> write(String key, Uint8List bytes) async {}
}
