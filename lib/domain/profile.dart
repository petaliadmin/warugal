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
    required this.occupation,
    required this.highlight,
    required this.quote,
    required this.practice,
    this.status = MaritalStatus.never,
    this.delay = MarriageDelay.withinYear,
    this.children = 0,
    this.openToPolygamy = false,
    this.familyInformed = true,
    this.voiceSeconds = 28,
    this.photoBlurred = false,
  });

  final String id;
  final String firstName;
  final int age;
  final Gender gender;
  final PortraitId portrait;
  final Localized occupation;

  /// Ce qui rapproche ce profil du membre.
  final Localized highlight;
  final Localized quote;
  final Localized practice;
  final MaritalStatus status;
  final MarriageDelay delay;
  final int children;
  final bool openToPolygamy;
  final bool familyInformed;
  final int voiceSeconds;

  /// Cette personne a choisi de flouter sa photo. Visible par défaut.
  final bool photoBlurred;
}
