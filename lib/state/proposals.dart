import 'package:flutter/foundation.dart';

import '../data/repositories.dart';
import '../domain/failure.dart';
import '../domain/profile.dart';

/// Les profils du jour, présentés un par un.
class Proposals extends ChangeNotifier {
  Proposals(this._repository);

  final ProfileRepository _repository;
  List<Profile> _profiles = const [];
  int _index = 0;
  bool _loaded = false;

  /// Dernier profil passé, que l'on peut encore revoir.
  Profile? _passed;
  Future<void>? _sending;

  List<Profile> get all => List.unmodifiable(_profiles);

  /// Faux tant qu'aucune réponse n'est arrivée du serveur.
  bool get loaded => _loaded;

  int get total => _profiles.length;

  /// Rang du profil affiché, à partir de 1.
  int get position => _index + 1;

  bool get finished => _index >= _profiles.length;

  Profile? get current => finished ? null : _profiles[_index];

  /// Profil suivant, visible sous la carte quand elle glisse.
  Profile? get upcoming =>
      _index + 1 < _profiles.length ? _profiles[_index + 1] : null;

  bool get canUndo => _passed != null;

  Future<void> load(Gender seeking) async {
    final today = await _repository.dailyProposals(seeking: seeking);
    _profiles = today.profiles;
    _index = today.answered;
    _passed = null;
    _loaded = true;
    notifyListeners();
  }

  void _moveTo(int index, {Profile? passed}) {
    _index = index;
    _passed = passed;
    notifyListeners();
  }

  /// Passe le profil affiché. Sans réseau, il revient à l'écran.
  Future<Failure?> pass() async {
    final profile = current;
    if (profile == null) return null;
    final index = _index;
    _moveTo(index + 1, passed: profile);
    try {
      await (_sending = _repository.pass(profile.id));
      return null;
    } on FailureException catch (error) {
      if (_passed == profile) _moveTo(index);
      return error.failure;
    }
  }

  /// Revoit le profil passé par erreur.
  Future<Failure?> undo() async {
    final profile = _passed;
    if (profile == null) return null;
    final index = _index;
    _moveTo(index - 1);
    try {
      // Le refus doit être arrivé avant d'être annulé.
      await _sending?.catchError((_) {});
      await _repository.undo(profile.id);
      return null;
    } on FailureException catch (error) {
      _moveTo(index, passed: profile);
      return error.failure;
    }
  }

  /// Envoie un intérêt et avance. [matched] est vrai s'il est réciproque.
  Future<({Failure? failure, bool matched})> sendInterest(String id) async {
    try {
      final matched = await _repository.sendInterest(id);
      if (current?.id == id) _moveTo(_index + 1);
      return (failure: null, matched: matched);
    } on FailureException catch (error) {
      return (failure: error.failure, matched: false);
    }
  }
}
