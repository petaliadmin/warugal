import '../domain/conversation.dart';
import '../domain/profile.dart';

/// Profils du jour, choisis côté serveur.
abstract interface class ProfileRepository {
  Future<List<Profile>> dailyProposals({required Gender seeking});
}

/// Échanges en cours.
abstract interface class ConversationRepository {
  Future<List<Conversation>> activeConversations({required Gender seeking});

  /// Réponse suivante du partenaire. Remplacée par un flux temps réel quand le
  /// serveur existera.
  Future<Message> nextReply({required String conversationId, required int id});
}
