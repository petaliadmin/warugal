/// Ce qui peut empêcher une action, traduit pour le membre dans `Strings`.
enum Failure {
  offline,
  invalidPhone,
  countryNotSupported,
  invalidCode,
  tooManyRequests,
  smsUnavailable,
  signedOut,
  profileRequired,
  identityRequired,
  tooManyExchanges,
  alreadyExtended,
  exchangeClosed,

  /// Photo illisible, vocal abîmé ou fichier trop lourd.
  invalidMedia,

  /// Le micro est refusé ou indisponible.
  microphoneDenied,

  /// L'identité est déjà vérifiée : rien à renvoyer.
  alreadyVerified,
  notFound,
  unknown,
}

class FailureException implements Exception {
  const FailureException(this.failure);

  final Failure failure;

  @override
  String toString() => 'FailureException(${failure.name})';
}
