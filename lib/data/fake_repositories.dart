import '../domain/conversation.dart';
import '../domain/journey.dart';
import '../domain/localized.dart';
import '../domain/member.dart';
import '../domain/profile.dart';
import 'fake_data.dart';
import 'repositories.dart';

/// Connexion fictive : tout code à six chiffres convient.
class FakeAuthRepository implements AuthRepository {
  const FakeAuthRepository();

  @override
  Future<void> requestCode(String phone) async {}

  @override
  Future<bool> verifyCode(String phone, String code) async => false;

  @override
  Future<bool> restore() async => false;

  @override
  Future<void> signOut() async {}
}

class FakeMemberRepository implements MemberRepository {
  const FakeMemberRepository();

  @override
  Future<Member?> me() async => null;

  @override
  Future<void> save(Member member) async {}

  @override
  Future<void> saveSettings({
    required Set<PrivacySetting> privacy,
    required AppLanguage language,
  }) async {}

  @override
  Future<void> deleteAccount() async {}
}

class FakeProfileRepository implements ProfileRepository {
  const FakeProfileRepository();

  @override
  Future<DailyProposals> dailyProposals({required Gender seeking}) async =>
      (profiles: fakeProfiles(seeking), answered: 0);

  @override
  Future<void> pass(String profileId) async {}

  @override
  Future<bool> sendInterest(String profileId) async => false;

  @override
  Future<void> undo(String profileId) async {}
}

/// Le partenaire fictif répond à tout et accepte toujours.
class FakeConversationRepository implements ConversationRepository {
  FakeConversationRepository({
    this.replyDelay = const Duration(milliseconds: 1800),
  });

  /// Temps que met le partenaire fictif à répondre.
  final Duration replyDelay;
  int _turn = 0;
  final Map<String, int> _daysLeft = {};

  @override
  Future<List<Conversation>> activeConversations({
    required Gender seeking,
  }) async {
    final conversations = fakeConversations(seeking);
    for (final c in conversations) {
      _daysLeft[c.id] = c.daysLeft;
    }
    return conversations;
  }

  @override
  Future<Message> send(String conversationId, Message message) async => message;

  @override
  Future<void> markRead(String conversationId, int lastMessageId) async {}

  @override
  Future<Message?> nextReply(String conversationId) async {
    final turn = _turn++;
    final (seconds, text) = fakeReplies[turn % fakeReplies.length];
    await Future<void>.delayed(replyDelay);
    return Message(
      id: 0,
      clientId: 'reply-$turn',
      fromMe: false,
      text: text,
      voiceSeconds: seconds,
    );
  }

  @override
  Future<bool> requestPhoto(String conversationId) async {
    await Future<void>.delayed(replyDelay);
    return true;
  }

  @override
  Future<void> showMyPhoto(
    String conversationId, {
    required bool shown,
  }) async {}

  @override
  Future<JourneyStage> agree(String conversationId, JourneyStage to) async =>
      to;

  @override
  Future<int> extend(String conversationId) async =>
      _daysLeft[conversationId] = (_daysLeft[conversationId] ?? 0) + 15;

  @override
  Future<void> close(String conversationId, {String? farewell}) async {}

  @override
  Future<void> report(String memberId, ReportReason reason) async {}
}
