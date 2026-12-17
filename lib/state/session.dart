import 'package:flutter/foundation.dart';

import '../domain/localized.dart';
import '../domain/profile.dart';

/// Réglages de discrétion du membre. La photo est visible tant que
/// [PrivacySetting.blurPhoto] n'est pas choisi.
enum PrivacySetting { blurPhoto, discreetAlerts, hidePresence, pause }

/// Le membre connecté : réponses d'inscription, langue, wali et réglages.
class Session extends ChangeNotifier {
  Session({this._language = AppLanguage.fr});

  static const minAge = 18;
  static const maxAge = 99;

  AppLanguage _language;
  Gender _gender = Gender.woman;
  String _firstName = '';
  int _age = 28;
  MaritalStatus _status = MaritalStatus.never;
  MarriageDelay _delay = MarriageDelay.withinYear;
  int _voiceSeconds = 28;
  bool _hasWali = true;
  bool _waliCanRead = true;
  final Set<PrivacySetting> _privacy = {
    PrivacySetting.discreetAlerts,
    PrivacySetting.hidePresence,
  };

  AppLanguage get language => _language;
  Gender get gender => _gender;
  int get age => _age;
  MaritalStatus get status => _status;
  MarriageDelay get delay => _delay;
  int get voiceSeconds => _voiceSeconds;
  bool get hasWali => _hasWali;
  bool get waliCanRead => _hasWali && _waliCanRead;

  /// Prénom saisi, ou celui du membre fictif tant que le champ est vide.
  String get firstName => _firstName.trim().isEmpty
      ? (_gender == Gender.woman ? 'Awa' : 'Ibrahima')
      : _firstName.trim();

  PortraitId get portrait =>
      _gender == Gender.woman ? PortraitId.awa : PortraitId.ibrahima;

  bool isOn(PrivacySetting setting) => _privacy.contains(setting);

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }

  void setLanguage(AppLanguage value) => _set(() => _language = value);
  void setGender(Gender value) => _set(() => _gender = value);
  void setFirstName(String value) => _set(() => _firstName = value);
  void changeAge(int by) =>
      _set(() => _age = (_age + by).clamp(minAge, maxAge));
  void setStatus(MaritalStatus value) => _set(() => _status = value);
  void setDelay(MarriageDelay value) => _set(() => _delay = value);
  void setVoiceSeconds(int value) => _set(() => _voiceSeconds = value);
  void setHasWali(bool value) => _set(() => _hasWali = value);
  void toggleWaliReading() => _set(() => _waliCanRead = !_waliCanRead);
  void setPhotoBlurred(bool value) => _set(() {
    value
        ? _privacy.add(PrivacySetting.blurPhoto)
        : _privacy.remove(PrivacySetting.blurPhoto);
  });
  void togglePrivacy(PrivacySetting setting) => _set(() {
    if (!_privacy.remove(setting)) _privacy.add(setting);
  });
}
