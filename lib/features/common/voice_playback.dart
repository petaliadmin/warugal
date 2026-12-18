import 'dart:async';
import 'dart:typed_data';

import '../../data/device.dart';
import '../../domain/failure.dart';
import '../../state/media.dart';

/// Écoute d'une voix : la vraie si elle existe, sinon quelques secondes
/// simulées (données fictives).
///
/// Un seul son à la fois par écran : en lancer un autre arrête le premier.
class VoicePlayback {
  VoicePlayback(this._player, this._media);

  final VoicePlayer _player;
  final MediaLoader _media;
  Timer? _timer;
  int _turn = 0;

  /// [onDone] : fin de l'écoute, arrêt, ou échec. Lève [FailureException] si
  /// le son ne peut pas être téléchargé.
  Future<void> play({
    String? id,
    Uint8List? bytes,
    required void Function() onDone,
  }) async {
    await stop();
    final turn = ++_turn;
    if (id == null && bytes == null) {
      _timer = Timer(const Duration(seconds: 4), onDone);
      return;
    }
    try {
      final sound = bytes ?? await _media.read(id!);
      // Arrêté pendant le téléchargement : rien ne doit partir.
      if (turn != _turn) return;
      await _player.play(
        sound,
        onDone: () {
          if (turn == _turn) onDone();
        },
      );
    } on FailureException {
      onDone();
      rethrow;
    } on Exception {
      onDone();
      throw const FailureException(Failure.invalidMedia);
    }
  }

  Future<void> stop() async {
    _turn++;
    _timer?.cancel();
    _timer = null;
    await _player.stop();
  }
}
