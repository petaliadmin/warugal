import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/data/device.dart';
import 'package:warugal/data/fake_repositories.dart';
import 'package:warugal/domain/conversation.dart';
import 'package:warugal/domain/failure.dart';
import 'package:warugal/domain/journey.dart';
import 'package:warugal/domain/profile.dart';
import 'package:warugal/state/conversations.dart';
import 'package:warugal/state/media.dart';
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
    await conversations.setOnline(false);
    await conversations.sendVoice('ibrahima', 9);
    expect(conversations.byId('ibrahima')!.messages.last.pending, isTrue);
    await conversations.setOnline(true);
    expect(conversations.byId('ibrahima')!.messages.last.pending, isFalse);
  });

  test('un envoi coupé attend, puis part une seule fois', () async {
    final network = _Network();
    final conversations = Conversations(network);
    await conversations.load(Gender.man);
    network.up = false;
    await conversations.sendText('ibrahima', 'Salam');
    expect(conversations.byId('ibrahima')!.messages.last.pending, isTrue);
    expect(conversations.online, isFalse);
    await conversations.refresh();
    expect(conversations.byId('ibrahima')!.messages.last.pending, isTrue);

    network.up = true;
    await conversations.refresh();
    expect(conversations.online, isTrue);
    final last = conversations.byId('ibrahima')!.messages.last;
    expect(last.pending, isFalse);
    expect(last.text!.fr, 'Salam');
    expect(network.sent, [last.clientId]);
  });

  test(
    'un vocal coupé garde son son, part une fois, sans retéléchargement',
    () async {
      final network = _Network();
      final conversations = Conversations(network);
      await conversations.load(Gender.man);
      final loader = MediaLoader(const FakeMediaRepository(), const NoFiles());
      MediaLoader.current = loader;
      final sound = Uint8List.fromList([0, 0, 0, 24, 1, 2, 3]);
      network.up = false;
      await conversations.sendVoice('ibrahima', 200, bytes: sound);
      final waiting = conversations.byId('ibrahima')!.messages.last;
      expect(waiting.pending, isTrue);
      expect(waiting.voiceSeconds, 120, reason: 'deux minutes au plus');
      expect(waiting.voiceBytes, same(sound));

      network.up = true;
      await conversations.refresh();
      expect(network.voices, [sound]);
      expect(await loader.read('vocal-1'), same(sound));
      MediaLoader.current = null;
    },
  );

  test('clore un échange le retire de la liste', () async {
    await conversations.close('ibrahima');
    expect(conversations.byId('ibrahima'), isNull);
    expect(conversations.items, hasLength(1));
  });

  test('le parcours suit les étapes dans l’ordre', () async {
    expect(
      () => conversations.advance('ibrahima', JourneyStage.engaged),
      throwsA(isA<JourneyException>()),
    );
    await conversations.advance('ibrahima', JourneyStage.families);
    await conversations.advance('ibrahima', JourneyStage.engaged);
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

/// Serveur que l'on peut couper, qui retient ce qu'il a reçu.
class _Network extends FakeConversationRepository {
  _Network() : super(replyDelay: Duration.zero);

  bool up = true;
  final List<String?> sent = [];
  final List<Uint8List> voices = [];

  void _check() {
    if (!up) throw const FailureException(Failure.offline);
  }

  @override
  Future<List<Conversation>> activeConversations({
    required Gender seeking,
  }) async {
    _check();
    return super.activeConversations(seeking: seeking);
  }

  @override
  Future<Message> send(String conversationId, Message message) async {
    _check();
    sent.add(message.clientId);
    final voice = message.voiceBytes;
    if (voice == null) return message;
    voices.add(voice);
    // Comme l'API : le son est rangé sous un identifiant, sans être renvoyé.
    return Message(
      id: message.id,
      clientId: message.clientId,
      fromMe: true,
      text: null,
      voiceSeconds: message.voiceSeconds,
      voiceId: 'vocal-${voices.length}',
    );
  }

  @override
  Future<Message?> nextReply(String conversationId) async => null;
}
