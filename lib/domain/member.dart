import 'localized.dart';
import 'profile.dart';

/// Pratique religieuse, telle que le membre la décrit.
enum Practice { fivePrayers, mostPrayers, learning }

/// Âges recherchés ; nuls : pas de limite.
typedef Seeking = ({int? minAge, int? maxAge});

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
    this.occupation,
    this.quote,
    this.practice,
    this.children,
    this.familyInformed,
    this.seeking = (minAge: null, maxAge: null),
    this.suspended = false,
    this.suspensionNote,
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

  /// Métier et ville, en une ligne : « Infirmière à Thiès ».
  final String? occupation;

  /// Sa phrase, montrée sur sa carte.
  final String? quote;
  final Practice? practice;
  final int? children;
  final bool? familyInformed;
  final Seeking seeking;

  /// Compte suspendu par l'équipe, et la raison donnée.
  final bool suspended;
  final String? suspensionNote;
}
