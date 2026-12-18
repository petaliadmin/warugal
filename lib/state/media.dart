import 'dart:async';
import 'dart:typed_data';

import '../data/device.dart';
import '../data/repositories.dart';

/// Photos et vocaux, téléchargés une seule fois.
///
/// Un fichier ne change jamais (une nouvelle photo a un nouvel identifiant) :
/// il est gardé en mémoire pour l'écran en cours, et sur le téléphone pour les
/// fois suivantes. Le forfait du membre n'est utilisé qu'une fois par fichier.
class MediaLoader {
  MediaLoader(this._repository, this._files);

  final MediaRepository _repository;
  final FileCache _files;

  /// Les plus récents ; une photo nette pèse environ 60 Ko.
  static const _keep = 40;
  final _memory = <String, Uint8List>{};
  final _loading = <String, Future<Uint8List>>{};

  /// Le chargeur de l'application en cours, pour les images de l'écran.
  static MediaLoader? current;

  MediaRepository get repository => _repository;

  Future<Uint8List> read(String id, {bool preview = false}) {
    final key = preview ? '$id-floue' : id;
    final known = _memory.remove(key);
    if (known != null) {
      _memory[key] = known;
      return Future.value(known);
    }
    // Accolades : renvoyer le futur retiré le ferait s'attendre lui-même.
    return _loading[key] ??= _fetch(key, id, preview).whenComplete(() {
      _loading.remove(key);
    });
  }

  Future<Uint8List> _fetch(String key, String id, bool preview) async {
    var bytes = await _files.read(key);
    if (bytes == null) {
      bytes = await _repository.read(id, preview: preview);
      // Sans attendre : un disque plein ne doit pas bloquer l'affichage.
      unawaited(_files.write(key, bytes).catchError((Object _) {}));
    }
    _memory[key] = bytes;
    if (_memory.length > _keep) _memory.remove(_memory.keys.first);
    return bytes;
  }

  /// Garde un fichier qu'on vient d'envoyer, pour ne pas le retélécharger.
  void remember(String id, Uint8List bytes) {
    _memory[id] = bytes;
    unawaited(_files.write(id, bytes).catchError((Object _) {}));
  }
}
