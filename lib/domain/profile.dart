import 'localized.dart';

enum Gender {
  woman,
  man;

  Gender get other => this == woman ? man : woman;
}

enum MaritalStatus { never, divorced, widowed, married }

enum MarriageDelay { asap, withinYear, oneOrTwoYears }

/// Portraits illustrés disponibles dans cette phase.
enum PortraitId { ibrahima, cheikh, omar, awa, khady, mariama, moussa }

/// Profil vérifié proposé à un membre.
class Profile {
  const Profile({
    required this.id,
    required this.firstName,
    required this.age,
    required this.gender,
    required this.portrait,
    this.occupation,
    required this.highlight,
    this.quote,
    this.practice,
    this.status = MaritalStatus.never,
    this.delay = MarriageDelay.withinYear,
    this.children = 0,
    this.openToPolygamy = false,
    this.familyInformed = true,
    this.voiceSeconds = 28,
    this.identityVerified = true,
    this.photoBlurred = false,
    this.photoId,
    this.voiceId,
  });

  final String id;
  final String firstName;
  final int age;
  final Gender gender;
  final PortraitId portrait;

  // Nuls tant que la personne ne les a pas renseignés.
  final Localized? occupation;

  /// Ce qui rapproche ce profil du membre.
  final Localized highlight;
  final Localized? quote;
  final Localized? practice;
  final MaritalStatus status;
  final MarriageDelay delay;
  final int? children;
  final bool? openToPolygamy;
  final bool? familyInformed;

  /// Durée de la présentation vocale ; zéro s'il n'y en a pas.
  final int voiceSeconds;
  final bool identityVerified;

  /// Cette personne a choisi de flouter sa photo. Visible par défaut.
  final bool photoBlurred;

  /// Vraie photo envoyée par la personne ; nulle : son illustration.
  final String? photoId;

  /// Présentation vocale envoyée par la personne ; nulle avec les données
  /// fictives, dont l'écoute est simulée.
  final String? voiceId;
}
