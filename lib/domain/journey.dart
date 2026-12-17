/// Étapes du parcours vers le mariage.
enum JourneyStage { interest, exchange, families, engaged, closed }

/// Raison pour laquelle une étape ne peut pas être franchie.
enum JourneyError {
  invalidTransition,
  identityRequired,
  mutualConsentRequired,
  tooManyExchanges,
}

class JourneyException implements Exception {
  const JourneyException(this.error);

  final JourneyError error;

  @override
  String toString() => 'JourneyException(${error.name})';
}

/// Un des deux membres engagés dans un parcours.
class JourneyMember {
  const JourneyMember({
    required this.id,
    required this.identityVerified,
    this.activeExchanges = 0,
  });

  final String id;
  final bool identityVerified;
  final int activeExchanges;
}

/// Nombre de personnes avec qui un membre peut échanger en même temps.
const maxActiveExchanges = 2;

const Map<JourneyStage, Set<JourneyStage>> _next = {
  JourneyStage.interest: {JourneyStage.exchange, JourneyStage.closed},
  JourneyStage.exchange: {JourneyStage.families, JourneyStage.closed},
  JourneyStage.families: {JourneyStage.engaged, JourneyStage.closed},
  JourneyStage.engaged: {JourneyStage.closed},
  JourneyStage.closed: {},
};

/// Applique les règles du parcours et renvoie l'étape atteinte.
///
/// [consents] contient les identifiants des membres ayant accepté **cette**
/// étape. Clore reste possible seul, à tout moment. La même règle devra être
/// imposée côté serveur : ce contrôle ne protège que l'interface.
JourneyStage advanceJourney({
  required JourneyStage from,
  required JourneyStage to,
  required (JourneyMember, JourneyMember) members,
  required Set<String> consents,
}) {
  if (!_next[from]!.contains(to)) {
    throw const JourneyException(JourneyError.invalidTransition);
  }
  if (to == JourneyStage.closed) return to;

  final both = [members.$1, members.$2];
  if (!both.every((m) => m.identityVerified)) {
    throw const JourneyException(JourneyError.identityRequired);
  }
  if (!both.every((m) => consents.contains(m.id))) {
    throw const JourneyException(JourneyError.mutualConsentRequired);
  }
  if (to == JourneyStage.exchange &&
      both.any((m) => m.activeExchanges >= maxActiveExchanges)) {
    throw const JourneyException(JourneyError.tooManyExchanges);
  }
  return to;
}
