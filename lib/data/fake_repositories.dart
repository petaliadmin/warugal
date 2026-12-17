import '../domain/conversation.dart';
import '../domain/profile.dart';
import 'fake_data.dart';
import 'repositories.dart';

class FakeProfileRepository implements ProfileRepository {
  const FakeProfileRepository();

  @override
  Future<List<Profile>> dailyProposals({required Gender seeking}) async =>
      fakeProfiles(seeking);
}

class FakeConversationRepository implements ConversationRepository {
  FakeConversationRepository({
    this.replyDelay = const Duration(milliseconds: 1800),
  });

  /// Temps que met le partenaire fictif à enregistrer sa réponse.
  final Duration replyDelay;
  int _turn = 0;

  @override
  Future<List<Conversation>> activeConversations({
    required Gender seeking,
  }) async => fakeConversations(seeking);

  @override
  Future<Message> nextReply({
    required String conversationId,
    required int id,
  }) async {
    final (seconds, text) = fakeReplies[_turn++ % fakeReplies.length];
    await Future<void>.delayed(replyDelay);
    return Message(id: id, fromMe: false, text: text, voiceSeconds: seconds);
  }

  @override
  Future<bool> requestPhoto(String conversationId) async {
    await Future<void>.delayed(replyDelay);
    return true;
  }
}
