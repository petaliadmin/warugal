import 'package:flutter/foundation.dart';

import '../data/repositories.dart';
import '../domain/failure.dart';
import '../domain/phone/country.dart';
import '../domain/phone/phone_number.dart';

/// Connexion du membre : pays, numéro, code, et issue du dernier essai.
class Account extends ChangeNotifier {
  Account(this._repository);

  final AuthRepository _repository;

  PhoneNumber _phone = PhoneNumber(defaultCountry, '');
  bool _busy = false;
  bool _signedIn = false;

  PhoneNumber get phone => _phone;
  Country get country => _phone.country;

  /// Une demande est en cours : les boutons attendent.
  bool get busy => _busy;
  bool get signedIn => _signedIn;

  void setPhone(PhoneNumber value) {
    _phone = value;
    notifyListeners();
  }

  void setCountry(Country value) =>
      setPhone(PhoneNumber(value, _phone.national));

  /// Nul si le SMS est parti.
  Future<Failure?> requestCode() =>
      _run(() => _repository.requestCode(_phone.e164));

  /// Vérifie le code. [hasProfile] est vrai si l'inscription est déjà faite.
  Future<({Failure? failure, bool hasProfile})> verify(String code) async {
    var hasProfile = false;
    final failure = await _run(() async {
      hasProfile = await _repository.verifyCode(_phone.e164, code);
      _signedIn = true;
    });
    return (failure: failure, hasProfile: hasProfile);
  }

  Future<bool> restore() async => _signedIn = await _repository.restore();

  /// La connexion n'est plus valable, ou le compte n'existe plus.
  Future<void> signOut() async {
    await _repository.signOut();
    _signedIn = false;
    _phone = PhoneNumber(country, '');
    notifyListeners();
  }

  Future<Failure?> _run(Future<void> Function() action) async {
    _busy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on FailureException catch (error) {
      return error.failure;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
