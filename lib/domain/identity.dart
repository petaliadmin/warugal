/// Où en est la vérification d'identité du membre.
enum IdentityState { none, pending, approved, rejected }

class IdentityStatus {
  const IdentityStatus(this.state, {this.note});

  static const none = IdentityStatus(IdentityState.none);

  final IdentityState state;

  /// Raison d'un refus, écrite par l'équipe (pièce illisible, photo floue…).
  final String? note;
}
