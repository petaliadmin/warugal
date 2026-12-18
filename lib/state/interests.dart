import 'package:flutter/foundation.dart';

import '../data/repositories.dart';
import '../domain/failure.dart';
import '../domain/interest.dart';
import '../domain/profile.dart';

/// Intérêts reçus et envoyés.
class Interests extends ChangeNotifier {
  Interests(this._repository);

  final ProfileRepository _repository;
  List<InterestItem> _received = const [];
  List<InterestItem> _sent = const [];
  bool _loaded = false;

  /// Réponses en cours, pour ne pas répondre deux fois.
  final _busy = <String>{};

  /// Profils acceptés depuis l'ouverture de l'app : l'écran de l'accord les
  /// montre encore, même s'ils ont quitté la liste.
  final _accepted = <Profile>[];
  List<Profile> get accepted => List.unmodifiable(_accepted);

  List<InterestItem> get received => List.unmodifiable(_received);
  List<InterestItem> get sent => List.unmodifiable(_sent);
  bool get loaded => _loaded;

  /// Intérêts reçus qui attendent une réponse.
  int get waiting => _received.length;

  bool isBusy(String memberId) => _busy.contains(memberId);

  Future<void> load(Gender seeking) async {
    final lists = await _repository.interests(seeking: seeking);
    _received = lists.received;
    _sent = lists.sent;
    _loaded = true;
    notifyListeners();
  }

  /// Répond oui. [matched] est vrai si l'échange s'est ouvert.
  Future<({Failure? failure, bool matched})> accept(String memberId) async {
    var matched = false;
    final profile = _received
        .where((item) => item.profile.id == memberId)
        .firstOrNull
        ?.profile;
    final failure = await _answer(
      memberId,
      () async => matched = await _repository.acceptInterest(memberId),
    );
    if (failure == null && profile != null) _accepted.add(profile);
    return (failure: failure, matched: matched);
  }

  Future<Failure?> decline(String memberId) =>
      _answer(memberId, () => _repository.declineInterest(memberId));

  /// Retire un intérêt envoyé : il quitte la liste.
  Future<Failure?> withdraw(String memberId) async {
    if (!_busy.add(memberId)) return null;
    notifyListeners();
    try {
      await _repository.withdrawInterest(memberId);
      _sent = [
        for (final item in _sent)
          if (item.profile.id != memberId) item,
      ];
      return null;
    } on FailureException catch (error) {
      return error.failure;
    } finally {
      _busy.remove(memberId);
      notifyListeners();
    }
  }

  /// Une réponse retire l'intérêt reçu de la liste, une fois confirmée.
  Future<Failure?> _answer(
    String memberId,
    Future<void> Function() send,
  ) async {
    if (!_busy.add(memberId)) return null;
    notifyListeners();
    try {
      await send();
      _received = [
        for (final item in _received)
          if (item.profile.id != memberId) item,
      ];
      return null;
    } on FailureException catch (error) {
      return error.failure;
    } finally {
      _busy.remove(memberId);
      notifyListeners();
    }
  }

  /// Après la déconnexion, rien ne doit rester du membre précédent.
  void clear() {
    _received = const [];
    _sent = const [];
    _accepted.clear();
    _loaded = false;
    notifyListeners();
  }
}
