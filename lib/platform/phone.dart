import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../data/device.dart';

/// Les vrais services du téléphone. Le seul fichier qui touche aux plugins :
/// le reste de l'application ne connaît que les interfaces de `device.dart`.
Future<Device> phoneDevice() async => Device(
  photos: _Photos(),
  recorder: _Recorder(),
  player: _Player(),
  files: _Files(),
  push: await _Push.start(),
);

class _Photos implements PhotoSource {
  final _picker = ImagePicker();

  /// Réduite ici : 1280 px suffisent pour un portrait, et l'envoi ne pèse
  /// plus que quelques centaines de Ko sur un réseau 3G.
  @override
  Future<Uint8List?> pick({required bool camera, bool front = true}) async {
    final file = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 82,
      preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }
}

class _Recorder implements VoiceRecorder {
  final _recorder = AudioRecorder();
  final _clock = Stopwatch();
  String? _path;

  /// AAC mono à 32 kbit/s : environ 4 Ko par seconde, voix bien claire,
  /// lisible par tous les téléphones.
  static const _config = RecordConfig(
    bitRate: 32000,
    sampleRate: 22050,
    numChannels: 1,
    noiseSuppress: true,
  );

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final folder = await getTemporaryDirectory();
    final path =
        '${folder.path}/vocal-${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _recorder.start(_config, path: path);
    _path = path;
    _clock
      ..reset()
      ..start();
    return true;
  }

  @override
  Future<RecordedVoice?> stop() async {
    _clock.stop();
    final path = await _recorder.stop() ?? _path;
    _path = null;
    if (path == null) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    unawaited(file.delete().then((_) {}, onError: (Object _) {}));
    if (bytes.isEmpty) return null;
    final seconds = (_clock.elapsedMilliseconds / 1000).round().clamp(1, 120);
    return RecordedVoice(bytes, seconds);
  }

  @override
  Future<void> cancel() async {
    _clock.stop();
    _path = null;
    await _recorder.cancel();
  }
}

class _Player implements VoicePlayer {
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _watch;
  void Function()? _onDone;

  @override
  Future<void> play(Uint8List bytes, {void Function()? onDone}) async {
    await stop();
    _onDone = onDone;
    // Le lecteur lit un fichier : le vocal est posé dans le cache temporaire.
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/lecture.m4a');
    await file.writeAsBytes(bytes, flush: true);
    await _player.setFilePath(file.path);
    _watch = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) unawaited(stop());
    });
    unawaited(_player.play());
  }

  @override
  Future<void> stop() async {
    await _watch?.cancel();
    _watch = null;
    final done = _onDone;
    _onDone = null;
    await _player.stop();
    done?.call();
  }
}

/// Fichiers téléchargés, rangés dans le cache : le système peut les effacer
/// si la place manque, ils seront alors simplement retéléchargés.
class _Files implements FileCache {
  Future<Directory>? _folder;

  Future<Directory> get _dir => _folder ??= () async {
    final root = await getApplicationCacheDirectory();
    return Directory('${root.path}/medias').create(recursive: true);
  }();

  @override
  Future<Uint8List?> read(String key) async {
    final file = File('${(await _dir).path}/$key');
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> write(String key, Uint8List bytes) async {
    final dir = await _dir;
    // Écrit à côté puis renomme : jamais de fichier à moitié écrit.
    final partial = File('${dir.path}/$key.part');
    await partial.writeAsBytes(bytes, flush: true);
    await partial.rename('${dir.path}/$key');
  }
}

/// Réglages Firebase, donnés à la construction de l'APK
/// (`--dart-define=FIREBASE_…`). Absents : pas de notifications.
const _firebase = (
  apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
  appId: String.fromEnvironment('FIREBASE_APP_ID'),
  senderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
  projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
);

/// Utilise les jetons FCM. Firebase leur préfère désormais l'inscription par
/// identifiant d'installation (`register`), mais elle reste désactivée par
/// défaut et l'envoi côté serveur n'est pas encore documenté pour elle : les
/// jetons, dépréciés mais pris en charge, restent le choix sûr pour l'instant.
// ignore_for_file: deprecated_member_use
class _Push implements PushChannel {
  _Push._();

  static Future<_Push?> start() async {
    if (_firebase.appId.isEmpty || kIsWeb) return null;
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: _firebase.apiKey,
          appId: _firebase.appId,
          messagingSenderId: _firebase.senderId,
          projectId: _firebase.projectId,
        ),
      );
      return _Push._();
    } on Exception catch (error) {
      debugPrint('Notifications indisponibles : $error');
      return null;
    }
  }

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  static Map<String, String> _data(RemoteMessage message) => {
    for (final entry in message.data.entries) entry.key: '${entry.value}',
  };

  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';

  @override
  Future<String?> token() async {
    // Android 13 et plus, iOS : le membre choisit.
    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return null;
    return _messaging.getToken();
  }

  @override
  Stream<String> get tokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<Map<String, String>> get received =>
      FirebaseMessaging.onMessage.map(_data);

  @override
  Stream<Map<String, String>> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(_data);

  @override
  Future<Map<String, String>?> initial() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _data(message);
  }

  @override
  Future<void> forget() => _messaging.deleteToken();
}
