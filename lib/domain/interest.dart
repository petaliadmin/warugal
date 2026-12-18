import 'profile.dart';

/// En attente d'une réponse, ou resté sans suite (décliné ou expiré : on ne
/// dit pas lequel, pour ménager chacun).
enum InterestStatus { pending, closed }

/// Un intérêt envoyé ou reçu.
class InterestItem {
  const InterestItem({
    required this.profile,
    required this.status,
    required this.sentAt,
  });

  final Profile profile;
  final InterestStatus status;
  final DateTime sentAt;
}

/// Ceux qui s'intéressent à moi, et ceux à qui j'ai dit mon intérêt. Une fois
/// réciproque, un intérêt devient un échange et quitte ces listes.
typedef InterestLists = ({
  List<InterestItem> received,
  List<InterestItem> sent,
});
