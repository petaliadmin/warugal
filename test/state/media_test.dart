import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/data/device.dart';
import 'package:warugal/data/repositories.dart';
import 'package:warugal/domain/failure.dart';
import 'package:warugal/domain/identity.dart';
import 'package:warugal/domain/localized.dart';
import 'package:warugal/domain/member.dart';
import 'package:warugal/domain/profile.dart';
import 'package:warugal/state/app_scope.dart';
import 'package:warugal/state/media.dart';

/// Serveur de fichiers simulé : compte les appels, peut tomber en panne.
class Files implements MediaRepository {
  final reads = <String>[];
  final uploads = <Uint8List>[];
  final devices = <String>[];
  final forgotten = <String>[];
  Failure? failure;
  int removed = 0;

  @override
  Future<Uint8List> read(String id, {bool preview = false}) async {
    reads.add(preview ? '$id (floue)' : id);
    await Future<void>.delayed(Duration.zero);
    return Uint8List.fromList(id.codeUnits);
  }

  @override
  Future<String> uploadPhoto(Uint8List jpeg) async {
    if (failure case final failure?) throw FailureException(failure);
    uploads.add(jpeg);
    return 'photo-${uploads.length}';
  }

  @override
  Future<void> removePhoto() async => removed++;

  final voices = <int>[];

  @override
  Future<String> uploadVoice(Uint8List m4a, int seconds) async {
    if (failure case final failure?) throw FailureException(failure);
    voices.add(seconds);
    return 'voix-${voices.length}';
  }

  @override
  Future<void> removeVoice() async => removed++;

  final identities = <int>[];
  final messages = <String>[];

  @override
  Future<IdentityStatus> submitIdentity(
    Uint8List document,
    Uint8List selfie,
  ) async {
    if (failure case final failure?) throw FailureException(failure);
    identities.add(document.length + selfie.length);
    return const IdentityStatus(IdentityState.pending);
  }

  IdentityStatus status = const IdentityStatus(
    IdentityState.rejected,
    note: 'Pièce illisible',
  );

  @override
  Future<IdentityStatus> identityStatus() async => status;

  @override
  Future<void> contactTeam(String message) async => messages.add(message);

  @override
  Future<void> reportByVoice(
    String memberId,
    Uint8List m4a,
    int seconds,
  ) async => messages.add('signalement $memberId');

  @override
  Future<void> registerDevice(String token, String platform) async =>
      devices.add('$token $platform');

  @override
  Future<void> forgetDevice(String token) async => forgotten.add(token);
}

class Disk implements FileCache {
  final stored = <String, Uint8List>{};

  @override
  Future<Uint8List?> read(String key) async => stored[key];

  @override
  Future<void> write(String key, Uint8List bytes) async => stored[key] = bytes;
}

class Camera implements PhotoSource {
  Uint8List? next = Uint8List.fromList([1, 2, 3]);

  @override
  Future<Uint8List?> pick({required bool camera, bool front = true}) async =>
      next;
}

class Push implements PushChannel {
  final refresh = StreamController<String>.broadcast();
  final receivedController = StreamController<Map<String, String>>.broadcast();
  final openedController = StreamController<Map<String, String>>.broadcast();
  String? granted = 'jeton-1';
  int forgets = 0;

  @override
  String get platform => 'android';

  @override
  Future<String?> token() async => granted;

  @override
  Stream<String> get tokenRefresh => refresh.stream;

  @override
  Stream<Map<String, String>> get received => receivedController.stream;

  @override
  Stream<Map<String, String>> get opened => openedController.stream;

  @override
  Future<Map<String, String>?> initial() async => null;

  @override
  Future<void> forget() async => forgets++;
}

/// Membre déjà inscrit sur le serveur.
class Registered implements MemberRepository {
  Registered({this.exists = true});

  bool exists;
  int saves = 0;

  @override
  Future<Member?> me() async => exists
      ? const Member(
          firstName: 'Awa',
          age: 28,
          gender: Gender.woman,
          status: MaritalStatus.never,
          delay: MarriageDelay.withinYear,
          language: AppLanguage.fr,
          privacy: {},
          photoId: 'photo-0',
        )
      : null;

  @override
  Future<void> save(Member member) async {
    saves++;
    exists = true;
  }

  @override
  Future<void> saveSettings({
    required Set<PrivacySetting> privacy,
    required AppLanguage language,
  }) async {}

  @override
  Future<void> deleteAccount() async {}

  @override
  Future<void> saveSeeking(Seeking seeking) async {}
}

/// Connexion API simulée sur des dépôts fictifs.
AppState connected({
  required Files files,
  Registered? members,
  Camera? camera,
  Push? push,
}) => AppState(
  members: members ?? Registered(),
  media: files,
  device: Device(photos: camera ?? Camera(), push: push, files: Disk()),
  connected: true,
);

/// Laisse passer les tâches en attente : flux, envois.
Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  test(
    'un fichier est téléchargé une seule fois, même demandé deux fois',
    () async {
      final files = Files();
      final disk = Disk();
      final loader = MediaLoader(files, disk);
      final both = await Future.wait([loader.read('a'), loader.read('a')]);
      expect(both.first, same(both.last));
      expect(await loader.read('a', preview: true), isNotEmpty);
      expect(files.reads, ['a', 'a (floue)']);
      await Future<void>.delayed(Duration.zero);
      expect(disk.stored.keys, containsAll(['a', 'a-floue']));

      // Au démarrage suivant, le disque suffit.
      final next = MediaLoader(files, disk);
      expect(await next.read('a'), both.first);
      expect(files.reads, hasLength(2));
    },
  );

  test('un vocal envoyé d’ici n’est pas retéléchargé', () async {
    final files = Files();
    final loader = MediaLoader(files, Disk());
    final bytes = Uint8List.fromList([9, 9]);
    loader.remember('v1', bytes);
    expect(await loader.read('v1'), same(bytes));
    expect(files.reads, isEmpty);
  });

  test('pendant l’inscription, la photo attend la fin pour partir', () async {
    final files = Files();
    final members = Registered(exists: false);
    final app = connected(files: files, members: members);
    await app.account.verify('123456');
    expect(await app.choosePhoto(camera: true), isNull);
    expect(app.session.newPhoto, [1, 2, 3]);
    expect(files.uploads, isEmpty, reason: 'le profil n’existe pas encore');

    expect(await app.completeSignUp(), isNull);
    expect(files.uploads.single, [1, 2, 3]);
    expect(app.session.photoId, 'photo-1');
    expect(app.session.newPhoto, isNull);
  });

  test(
    'une fois inscrit, la photo part tout de suite ; sinon elle attend',
    () async {
      final files = Files();
      final camera = Camera();
      final app = connected(files: files, camera: camera);
      await app.account.verify('123456');
      expect(await app.enter(), isNull);
      expect(app.session.photoId, 'photo-0');

      files.failure = Failure.offline;
      expect(await app.choosePhoto(camera: false), Failure.offline);
      expect(app.session.newPhoto, isNotNull, reason: 'gardée pour réessayer');
      expect(app.session.photoId, 'photo-0');

      files.failure = null;
      expect(await app.retryPhoto(), isNull);
      expect(app.session.photoId, 'photo-1');

      camera.next = null;
      expect(
        await app.choosePhoto(camera: true),
        isNull,
        reason: 'le membre renonce',
      );
      expect(files.uploads, hasLength(1));

      expect(await app.removePhoto(), isNull);
      expect(files.removed, 1);
      expect(app.session.photoId, isNull);
    },
  );

  test(
    'notifications : inscrites à l’entrée, oubliées à la déconnexion',
    () async {
      final files = Files();
      final push = Push();
      final app = connected(files: files, push: push);
      final opened = <String?>[];
      final pushes = <Map<String, String>>[];
      app.openedFromPush.listen(opened.add);
      app.pushes.listen(pushes.add);
      await app.account.verify('123456');
      await app.enter();
      await flush();
      expect(files.devices, ['jeton-1 android']);

      push.refresh.add('jeton-2');
      push.receivedController.add({'type': 'message', 'exchangeId': 'e1'});
      push.openedController.add({'type': 'match', 'exchangeId': 'e2'});
      await flush();
      expect(files.devices, ['jeton-1 android', 'jeton-2 android']);
      expect(pushes.map((p) => p['type']), ['message', 'match']);
      expect(opened, ['e2']);

      await app.account.signOut();
      await flush();
      expect(push.forgets, 1);
      push.refresh.add('jeton-3');
      await flush();
      expect(
        files.devices,
        hasLength(2),
        reason: 'plus rien après la déconnexion',
      );
    },
  );

  test('sans autorisation de notifier, l’app fonctionne quand même', () async {
    final files = Files();
    final push = Push()..granted = null;
    final app = connected(files: files, push: push);
    await app.account.verify('123456');
    expect(await app.enter(), isNull);
    await flush();
    expect(files.devices, isEmpty);
  });

  test('données fictives : la photo reste sur le téléphone', () async {
    final app = AppState(device: Device(photos: Camera()));
    expect(await app.choosePhoto(camera: true), isNull);
    expect(app.session.newPhoto, [1, 2, 3]);
  });

  test('la présentation vocale suit le même chemin que la photo', () async {
    final files = Files();
    final members = Registered(exists: false);
    final app = connected(files: files, members: members);
    await app.account.verify('123456');
    final voice = RecordedVoice(Uint8List.fromList([0, 0, 0, 24]), 21);
    expect(await app.saveIntro(voice), isNull);
    expect(files.voices, isEmpty, reason: 'pas avant la fin de l’inscription');
    expect(app.session.voiceSeconds, 21);
    expect(await app.completeSignUp(), isNull);
    expect(files.voices, [21]);
    expect(app.session.voiceId, 'voix-1');
    expect(app.session.newVoice, isNull);

    files.failure = Failure.offline;
    expect(await app.saveIntro(voice), Failure.offline);
    expect(app.session.newVoice, isNotNull, reason: 'gardée pour réessayer');
    files.failure = null;
    expect(await app.removeIntro(), isNull);
    expect(app.session.hasVoice, isFalse);
  });

  test('identité : état chargé à l’entrée, envoi des deux photos', () async {
    final files = Files();
    final app = connected(files: files);
    await app.account.verify('123456');
    await app.enter();
    expect(app.session.identity.state, IdentityState.rejected);
    expect(app.session.identity.note, 'Pièce illisible');
    final bytes = Uint8List.fromList([1, 2]);
    expect(await app.submitIdentity(bytes, bytes), isNull);
    expect(files.identities, [4]);
    expect(app.session.identity.state, IdentityState.pending);
    expect(await app.contactTeam('  Bonjour  '), isNull);
    expect(files.messages, ['Bonjour']);
  });
}
