import 'localized.dart';
import 'profile.dart';

/// Réglages de discrétion du membre. La photo est visible tant que
/// [PrivacySetting.blurPhoto] n'est pas choisi.
enum PrivacySetting { blurPhoto, discreetAlerts, hidePresence, pause }

/// Le membre connecté, tel que le serveur le conserve.
class Member {
  const Member({
    required this.firstName,
    required this.age,
    required this.gender,
    required this.status,
    required this.delay,
    required this.language,
    required this.privacy,
    this.identityVerified = false,
    this.photoId,
    this.voiceId,
    this.voiceSeconds,
  });

  final String firstName;
  final int age;
  final Gender gender;
  final MaritalStatus status;
  final MarriageDelay delay;
  final AppLanguage language;
  final Set<PrivacySetting> privacy;
  final bool identityVerified;

  /// Photo envoyée au serveur ; nulle tant qu'il n'y en a pas.
  final String? photoId;

  /// Présentation vocale, si le membre en a enregistré une.
  final String? voiceId;
  final int? voiceSeconds;
}
