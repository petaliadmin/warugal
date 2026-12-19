import 'dart:typed_data';

import '../../domain/conversation.dart';
import '../../domain/failure.dart';
import '../../domain/identity.dart';
import '../../domain/interest.dart';
import '../../domain/journey.dart';
import '../../domain/localized.dart';
import '../../domain/member.dart';
import '../../domain/profile.dart';
import '../repositories.dart';
import 'api_client.dart';
import 'api_mapping.dart';
import 'token_store.dart';

class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> requestCode(String phone) =>
      _api.open('auth/code', {'phone': phone});

  @override
  Future<bool> verifyCode(String phone, String code) async {
    final json = await _api.open('auth/verify', {'phone': phone, 'code': code});
    final answer = json! as Json;
    await _api.signIn(Tokens.fromJson(answer));
    return answer['hasProfile']! as bool;
  }

  @override
  Future<bool> restore() => _api.restore();

  @override
  Future<void> signOut() => _api.signOut();

  @override
  Future<void> requestPhoneChange(String phone) =>
      _api.post('me/phone', {'phone': phone});

  @override
  Future<void> confirmPhoneChange(String phone, String code) async {
    final json = await _api.post('me/phone/verify', {
      'phone': phone,
      'code': code,
    });
    // Les jetons d'avant portent encore l'ancien numéro.
    await _api.signIn(Tokens.fromJson(json! as Json));
  }
}

class ApiMemberRepository implements MemberRepository {
  const ApiMemberRepository(this._api);

  final ApiClient _api;

  @override
  Future<Member?> me() async {
    try {
      return memberFrom((await _api.get('me'))! as Json);
    } on FailureException catch (error) {
      if (error.failure == Failure.profileRequired) return null;
      rethrow;
    }
  }

  @override
  Future<void> save(Member member) => _api.put('me', memberToJson(member));

  @override
  Future<void> saveSeeking(Seeking seeking) => _api.put('me/seeking', {
    'minAge': seeking.minAge,
    'maxAge': seeking.maxAge,
  });

  @override
  Future<void> saveSettings({
    required Set<PrivacySetting> privacy,
    required AppLanguage language,
  }) => _api.patch('me/settings', {
    for (final setting in PrivacySetting.values)
      setting.name: privacy.contains(setting),
    'language': language.name,
  });

  @override
  Future<void> deleteAccount() async {
    await _api.delete('me');
    await _api.signOut();
  }
}

class ApiProfileRepository implements ProfileRepository {
  const ApiProfileRepository(this._api);

  final ApiClient _api;

  @override
  Future<DailyProposals> dailyProposals({required Gender seeking}) async {
    final json = (await _api.get('proposals/today'))! as Json;
    final items = (json['items']! as List<Object?>).cast<Json>();
    // Les profils déjà vus d'abord, sans changer l'ordre entre eux.
    final ordered = [
      for (final item in items)
        if (item['decision'] != null) item,
      for (final item in items)
        if (item['decision'] == null) item,
    ];
    return (
      profiles: [
        for (final item in ordered) profileFrom(item['profile']! as Json),
      ],
      answered: items.where((item) => item['decision'] != null).length,
    );
  }

  @override
  Future<void> pass(String profileId) => _api.post('proposals/$profileId/pass');

  @override
  Future<bool> sendInterest(String profileId) async {
    final json = await _api.post('proposals/$profileId/interest');
    return (json! as Json)['status'] == 'matched';
  }

  @override
  Future<void> undo(String profileId) =>
      _api.delete('proposals/$profileId/decision');

  @override
  Future<InterestLists> interests({required Gender seeking}) async {
    final json = (await _api.get('interests'))! as Json;
    List<InterestItem> items(String key) => [
      for (final item in (json[key]! as List<Object?>).cast<Json>())
        interestFrom(item),
    ];
    return (received: items('received'), sent: items('sent'));
  }

  @override
  Future<bool> acceptInterest(String memberId) async {
    final json = await _api.post('interests/$memberId/accept');
    return (json! as Json)['status'] == 'matched';
  }

  @override
  Future<void> declineInterest(String memberId) =>
      _api.post('interests/$memberId/decline');

  @override
  Future<void> withdrawInterest(String memberId) =>
      _api.delete('interests/$memberId');
}

class ApiConversationRepository implements ConversationRepository {
  const ApiConversationRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Conversation>> activeConversations({
    required Gender seeking,
  }) async => [
    for (final item in (await _api.get('exchanges'))! as List<Object?>)
      conversationFrom(item! as Json),
  ];

  @override
  Future<Message> send(String conversationId, Message message) async {
    final voice = message.voiceBytes;
    final json = voice != null
        ? await _api.upload(
            'POST',
            'exchanges/$conversationId/voice',
            field: 'audio',
            bytes: voice,
            filename: 'vocal.m4a',
            contentType: 'audio/mp4',
            fields: {
              'clientId': message.clientId!,
              'seconds': '${message.voiceSeconds ?? 1}',
            },
          )
        : await _api.post('exchanges/$conversationId/messages', {
            'clientId': message.clientId,
            'text': message.text!.fr,
          });
    return messageFrom(json! as Json);
  }

  @override
  Future<void> markRead(String conversationId, int lastMessageId) => _api.put(
    'exchanges/$conversationId/read',
    {'lastMessageId': lastMessageId},
  );

  @override
  Future<Message?> nextReply(String conversationId) async => null;

  @override
  Future<bool> requestPhoto(String conversationId) async {
    final json = await _api.post('exchanges/$conversationId/photo-request');
    return conversationFrom(json! as Json).partnerPhotoShown;
  }

  @override
  Future<void> showMyPhoto(String conversationId, {required bool shown}) =>
      _api.put('exchanges/$conversationId/my-photo', {'shown': shown});

  @override
  Future<JourneyStage> agree(String conversationId, JourneyStage to) async {
    final json = await _api.post('exchanges/$conversationId/agreements', {
      'stage': stageName(to),
    });
    return stageFrom(json! as Json);
  }

  @override
  Future<int> extend(String conversationId) async {
    final json = await _api.post('exchanges/$conversationId/extension');
    return conversationFrom(json! as Json).daysLeft;
  }

  @override
  Future<void> close(String conversationId, {String? farewell}) =>
      _api.post('exchanges/$conversationId/close', {'farewell': ?farewell});

  @override
  Future<void> report(String memberId, ReportReason reason) =>
      _api.post('reports', {'memberId': memberId, 'reason': reason.name});
}

class ApiMediaRepository implements MediaRepository {
  const ApiMediaRepository(this._api);

  final ApiClient _api;

  @override
  Future<String> uploadPhoto(Uint8List jpeg) async {
    final json = await _api.upload(
      'PUT',
      'me/photo',
      field: 'photo',
      bytes: jpeg,
      filename: 'photo.jpg',
      contentType: 'image/jpeg',
    );
    return (json! as Json)['photoId']! as String;
  }

  @override
  Future<void> removePhoto() => _api.delete('me/photo');

  @override
  Future<String> uploadVoice(Uint8List m4a, int seconds) async {
    final json = await _api.upload(
      'PUT',
      'me/voice',
      field: 'audio',
      bytes: m4a,
      filename: 'presentation.m4a',
      contentType: 'audio/mp4',
      fields: {'seconds': '${seconds.clamp(1, 60)}'},
    );
    return (json! as Json)['id']! as String;
  }

  @override
  Future<void> removeVoice() => _api.delete('me/voice');

  @override
  Future<IdentityStatus> submitIdentity(
    Uint8List document,
    Uint8List selfie,
  ) async => identityFrom(
    (await _api.uploadAll(
          'PUT',
          'me/identity',
          files: [
            (
              field: 'document',
              bytes: document,
              filename: 'piece.jpg',
              type: 'image/jpeg',
            ),
            (
              field: 'selfie',
              bytes: selfie,
              filename: 'selfie.jpg',
              type: 'image/jpeg',
            ),
          ],
        ))!
        as Json,
  );

  @override
  Future<IdentityStatus> identityStatus() async =>
      identityFrom((await _api.get('me/identity'))! as Json);

  @override
  Future<void> contactTeam(String message) =>
      _api.post('support', {'message': message});

  @override
  Future<void> reportByVoice(String memberId, Uint8List m4a, int seconds) =>
      _api.upload(
        'POST',
        'reports/voice',
        field: 'audio',
        bytes: m4a,
        filename: 'signalement.m4a',
        contentType: 'audio/mp4',
        fields: {'memberId': memberId, 'seconds': '${seconds.clamp(1, 120)}'},
      );

  @override
  Future<Uint8List> read(String id, {bool preview = false}) =>
      _api.download('media/$id${preview ? '?variant=preview' : ''}');

  @override
  Future<void> registerDevice(String token, String platform) =>
      _api.put('me/devices', {'token': token, 'platform': platform});

  @override
  Future<void> forgetDevice(String token) =>
      _api.delete('me/devices/${Uri.encodeComponent(token)}');
}
