import 'dart:typed_data';

import '../domain/conversation.dart';
import '../domain/failure.dart';
import '../domain/identity.dart';
import '../domain/interest.dart';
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

  @override
  Future<void> requestPhoneChange(String phone) async {}

  @override
  Future<void> confirmPhoneChange(String phone, String code) async {}
}

class FakeMemberRepository implements MemberRepository {
  const FakeMemberRepository();

  @override
  Future<void> saveSeeking(Seeking seeking) async {}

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

  /// Deux intérêts reçus et un envoyé, parmi les profils fictifs.
  @override
  Future<InterestLists> interests({required Gender seeking}) async {
    final now = DateTime.now();
    final people = fakeProfiles(seeking);
    InterestItem item(Profile p, int hours, [InterestStatus? status]) =>
        InterestItem(
          profile: p,
          status: status ?? InterestStatus.pending,
          sentAt: now.subtract(Duration(hours: hours)),
        );
    return (
      received: [item(people[1], 3)],
      sent: [item(people[2], 26), item(people[0], 50, InterestStatus.closed)],
    );
  }

  @override
  Future<bool> acceptInterest(String memberId) async => true;

  @override
  Future<void> declineInterest(String memberId) async {}

  @override
  Future<void> withdrawInterest(String memberId) async {}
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

/// Rien ne quitte le téléphone : la photo choisie reste affichée localement.
class FakeMediaRepository implements MediaRepository {
  const FakeMediaRepository();

  @override
  Future<String> uploadPhoto(Uint8List jpeg) async => 'locale';

  @override
  Future<void> removePhoto() async {}

  @override
  Future<String> uploadVoice(Uint8List m4a, int seconds) async => 'locale';

  @override
  Future<void> removeVoice() async {}

  @override
  Future<IdentityStatus> submitIdentity(
    Uint8List document,
    Uint8List selfie,
  ) async => const IdentityStatus(IdentityState.pending);

  @override
  Future<IdentityStatus> identityStatus() async => IdentityStatus.none;

  @override
  Future<void> contactTeam(String message) async {}

  @override
  Future<void> reportByVoice(
    String memberId,
    Uint8List m4a,
    int seconds,
  ) async {}

  @override
  Future<Uint8List> read(String id, {bool preview = false}) =>
      throw const FailureException(Failure.notFound);

  @override
  Future<void> registerDevice(String token, String platform) async {}

  @override
  Future<void> forgetDevice(String token) async {}
}
