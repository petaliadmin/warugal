import 'package:flutter/foundation.dart';

import '../data/device.dart';
import '../domain/identity.dart';
import '../domain/localized.dart';
import '../domain/member.dart';
import '../domain/profile.dart';

export '../domain/member.dart' show PrivacySetting;

/// Le membre connecté : réponses d'inscription, langue et réglages.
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
  bool _identityVerified = true;
  String? _photoId;
  Uint8List? _newPhoto;
  String? _voiceId;
  RecordedVoice? _newVoice;
  IdentityStatus _identity = IdentityStatus.none;
  String? _occupation;
  String? _quote;
  Practice? _practice;
  int? _children;
  bool? _familyInformed;
  Seeking _seeking = (minAge: null, maxAge: null);
  bool _suspended = false;
  String? _suspensionNote;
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
  bool get identityVerified => _identityVerified;

  /// Photo conservée par le serveur.
  String? get photoId => _photoId;

  /// Vérification d'identité : vérifiée, en cours, à refaire, ou pas faite.
  IdentityStatus get identity => _identityVerified
      ? const IdentityStatus(IdentityState.approved)
      : _identity;

  /// Présentation vocale conservée par le serveur.
  String? get voiceId => _voiceId;

  /// Présentation enregistrée ici, pas encore envoyée.
  RecordedVoice? get newVoice => _newVoice;

  /// Il y a une présentation vocale : réelle, en attente, ou fictive.
  bool get hasVoice => _voiceSeconds > 0;

  /// Photo choisie sur le téléphone, pas encore envoyée (pendant
  /// l'inscription, ou si le réseau a manqué).
  Uint8List? get newPhoto => _newPhoto;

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

  /// Réponses et réglages à conserver sur le serveur.
  Member get member => Member(
    firstName: firstName,
    age: _age,
    gender: _gender,
    status: _status,
    delay: _delay,
    language: _language,
    privacy: {..._privacy},
    occupation: _occupation,
    quote: _quote,
    practice: _practice,
    children: _children,
    familyInformed: _familyInformed,
    seeking: _seeking,
  );

  String? get occupation => _occupation;
  String? get quote => _quote;
  Practice? get practice => _practice;
  int? get children => _children;
  bool? get familyInformed => _familyInformed;
  Seeking get seeking => _seeking;

  /// Compte suspendu par l'équipe : seuls le contact et la suppression
  /// restent possibles.
  bool get suspended => _suspended;
  String? get suspensionNote => _suspensionNote;

  /// Le prénom n'a pas d'exemple par défaut quand il sera vraiment enregistré.
  bool get hasFirstName => _firstName.trim().isNotEmpty;

  /// Reprend le profil conservé par le serveur. L'identité n'y
  /// sont pas encore gérés : rien ne doit laisser croire le contraire.
  void restore(Member member) => _set(() {
    _firstName = member.firstName;
    _age = member.age;
    _gender = member.gender;
    _status = member.status;
    _delay = member.delay;
    _language = member.language;
    _identityVerified = member.identityVerified;
    _photoId = member.photoId;
    _occupation = member.occupation;
    _quote = member.quote;
    _practice = member.practice;
    _children = member.children;
    _familyInformed = member.familyInformed;
    _seeking = member.seeking;
    _suspended = member.suspended;
    _suspensionNote = member.suspensionNote;
    _voiceId = member.voiceId;
    // Une présentation enregistrée pendant l'inscription attend encore l'envoi.
    _voiceSeconds = _newVoice?.seconds ?? member.voiceSeconds ?? 0;
    _privacy
      ..clear()
      ..addAll(member.privacy);
  });

  void setLanguage(AppLanguage value) => _set(() => _language = value);
  void setNewPhoto(Uint8List? bytes) => _set(() => _newPhoto = bytes);

  void setIdentity(IdentityStatus status) => _set(() {
    _identity = status;
    _identityVerified = status.state == IdentityState.approved;
  });

  /// Présentation tout juste enregistrée.
  void setNewVoice(RecordedVoice voice) => _set(() {
    _newVoice = voice;
    _voiceSeconds = voice.seconds;
  });

  /// La présentation est arrivée sur le serveur, ou a été retirée.
  void voiceSaved(String? id, int seconds) => _set(() {
    _voiceId = id;
    _voiceSeconds = seconds;
    _newVoice = null;
  });

  /// La photo choisie est arrivée sur le serveur sous l'identifiant [id].
  void photoSaved(String? id) => _set(() {
    _photoId = id;
    _newPhoto = null;
  });

  /// Détails du profil, modifiables après l'inscription.
  void setDetails({
    required String firstName,
    required int age,
    required MaritalStatus status,
    required MarriageDelay delay,
    required String occupation,
    required String quote,
    required Practice? practice,
    required int children,
    required bool familyInformed,
  }) => _set(() {
    _firstName = firstName.trim();
    _age = age.clamp(minAge, maxAge);
    _status = status;
    _delay = delay;
    _occupation = occupation.trim();
    _quote = quote.trim();
    _practice = practice;
    _children = children;
    _familyInformed = familyInformed;
  });

  void setSeeking(Seeking value) => _set(() => _seeking = value);

  /// L'API a refusé une action : le compte est suspendu.
  void markSuspended() => _set(() => _suspended = true);
  void setGender(Gender value) => _set(() => _gender = value);
  void setFirstName(String value) => _set(() => _firstName = value);
  void changeAge(int by) =>
      _set(() => _age = (_age + by).clamp(minAge, maxAge));
  void setStatus(MaritalStatus value) => _set(() => _status = value);
  void setDelay(MarriageDelay value) => _set(() => _delay = value);
  void setVoiceSeconds(int value) => _set(() => _voiceSeconds = value);
  void setPhotoBlurred(bool value) => _set(() {
    value
        ? _privacy.add(PrivacySetting.blurPhoto)
        : _privacy.remove(PrivacySetting.blurPhoto);
  });
  void togglePrivacy(PrivacySetting setting) => _set(() {
    if (!_privacy.remove(setting)) _privacy.add(setting);
  });
}
