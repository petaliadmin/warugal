import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/data/fake_repositories.dart';
import 'package:warugal/domain/journey.dart';
import 'package:warugal/domain/profile.dart';
import 'package:warugal/state/conversations.dart';
import 'package:warugal/state/session.dart';

void main() {
  late Conversations conversations;

  setUp(() async {
    conversations = Conversations(
      FakeConversationRepository(replyDelay: Duration.zero),
    );
    await conversations.load(Gender.man);
  });

  test('un message envoyé reçoit une réponse vocale', () async {
    final before = conversations.byId('ibrahima')!.messages.length;
    await conversations.sendText('ibrahima', '  Salam  ');
    final messages = conversations.byId('ibrahima')!.messages;
    expect(messages, hasLength(before + 2));
    expect(messages[before].text!.fr, 'Salam');
    expect(messages.last.fromMe, isFalse);
    expect(messages.last.isVoice, isTrue);
    expect(conversations.isReplying('ibrahima'), isFalse);
  });

  test('un message vide n’est pas envoyé', () async {
    final before = conversations.byId('ibrahima')!.messages.length;
    await conversations.sendText('ibrahima', '   ');
    expect(conversations.byId('ibrahima')!.messages, hasLength(before));
  });

  test('hors ligne, les messages attendent le retour du réseau', () async {
    conversations.setOnline(false);
    await conversations.sendVoice('ibrahima', 9);
    expect(conversations.byId('ibrahima')!.messages.last.pending, isTrue);
    conversations.setOnline(true);
    expect(conversations.byId('ibrahima')!.messages.last.pending, isFalse);
  });

  test('clore un échange le retire de la liste', () {
    conversations.close('ibrahima');
    expect(conversations.byId('ibrahima'), isNull);
    expect(conversations.items, hasLength(1));
  });

  test('le parcours suit les étapes dans l’ordre', () {
    expect(
      () => conversations.advance('ibrahima', JourneyStage.engaged),
      throwsA(isA<JourneyException>()),
    );
    conversations
      ..advance('ibrahima', JourneyStage.families)
      ..advance('ibrahima', JourneyStage.engaged);
    expect(conversations.byId('ibrahima')!.stage, JourneyStage.engaged);
  });

  test(
    'une photo floutée n’apparaît qu’avec l’accord de la personne',
    () async {
      expect(conversations.byId('ibrahima')!.partnerPhotoHidden, isFalse);
      expect(conversations.byId('cheikh')!.partnerPhotoHidden, isTrue);
      final answer = conversations.requestPhoto('cheikh');
      expect(conversations.byId('cheikh')!.photoRequested, isTrue);
      expect(conversations.byId('cheikh')!.partnerPhotoHidden, isTrue);
      await answer;
      expect(conversations.byId('cheikh')!.partnerPhotoHidden, isFalse);
    },
  );

  test('ma photo est visible tant que je ne choisis pas le flou', () {
    final session = Session();
    expect(session.isOn(PrivacySetting.blurPhoto), isFalse);
    session.setPhotoBlurred(true);
    expect(session.isOn(PrivacySetting.blurPhoto), isTrue);
  });
}
