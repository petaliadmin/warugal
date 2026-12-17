import 'package:flutter/foundation.dart';

import '../data/repositories.dart';
import '../domain/profile.dart';

/// Les profils du jour, présentés un par un.
class Proposals extends ChangeNotifier {
  Proposals(this._repository);

  final ProfileRepository _repository;
  List<Profile> _profiles = const [];
  int _index = 0;

  List<Profile> get all => List.unmodifiable(_profiles);

  int get total => _profiles.length;

  /// Rang du profil affiché, à partir de 1.
  int get position => _index + 1;

  bool get finished => _index >= _profiles.length;

  Profile? get current => finished ? null : _profiles[_index];

  Future<void> load(Gender seeking) async {
    _profiles = await _repository.dailyProposals(seeking: seeking);
    _index = 0;
    notifyListeners();
  }

  /// Passe au profil suivant, que l'intérêt ait été envoyé ou non.
  void next() {
    if (finished) return;
    _index++;
    notifyListeners();
  }

  /// Revient au profil précédent quand un intérêt est annulé.
  void undo() {
    if (_index == 0) return;
    _index--;
    notifyListeners();
  }
}
