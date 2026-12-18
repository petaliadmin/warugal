import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../state/media.dart';

/// Vraie photo d'une personne, à la place de son illustration.
sealed class Picture {
  const Picture();

  /// La version floutée quand [blurred] : une photo que la personne n'a pas
  /// montrée n'arrive jamais nette sur ce téléphone.
  ImageProvider provider({required bool blurred});
}

/// Photo conservée par le serveur.
class RemotePicture extends Picture {
  const RemotePicture(this.id);

  final String id;

  @override
  ImageProvider provider({required bool blurred}) =>
      RemotePhoto(id, preview: blurred);

  @override
  bool operator ==(Object other) => other is RemotePicture && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Photo qui vient d'être prise ou choisie, pas encore envoyée.
class LocalPicture extends Picture {
  LocalPicture(this.bytes);

  final Uint8List bytes;

  @override
  ImageProvider provider({required bool blurred}) => MemoryImage(bytes);

  @override
  bool operator ==(Object other) =>
      other is LocalPicture && identical(other.bytes, bytes);

  @override
  int get hashCode => identityHashCode(bytes);
}

/// Image chargée par l'API, avec le jeton du membre et le cache de
/// [MediaLoader].
@immutable
class RemotePhoto extends ImageProvider<RemotePhoto> {
  const RemotePhoto(this.id, {this.preview = false});

  final String id;
  final bool preview;

  @override
  Future<RemotePhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    RemotePhoto key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _load(key, decode),
    scale: 1,
    debugLabel: 'media/${key.id}',
  );

  static Future<ui.Codec> _load(
    RemotePhoto key,
    ImageDecoderCallback decode,
  ) async {
    final loader = MediaLoader.current;
    if (loader == null) throw StateError('Aucune API pour charger ${key.id}');
    final bytes = await loader.read(key.id, preview: key.preview);
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) =>
      other is RemotePhoto && other.id == id && other.preview == preview;

  @override
  int get hashCode => Object.hash(id, preview);
}
