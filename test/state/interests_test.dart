import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/data/fake_data.dart';
import 'package:warugal/data/fake_repositories.dart';
import 'package:warugal/domain/failure.dart';
import 'package:warugal/domain/interest.dart';
import 'package:warugal/domain/profile.dart';
import 'package:warugal/state/interests.dart';

/// Profils fictifs, avec un réseau qui peut tomber.
class _Network extends FakeProfileRepository {
  _Network();

  bool up = true;
  bool matches = true;
  final answers = <String>[];

  void _check() {
    if (!up) throw const FailureException(Failure.offline);
  }

  @override
  Future<bool> acceptInterest(String memberId) async {
    _check();
    answers.add('oui $memberId');
    return matches;
  }

  @override
  Future<void> declineInterest(String memberId) async {
    _check();
    answers.add('non $memberId');
  }

  @override
  Future<void> withdrawInterest(String memberId) async {
    _check();
    answers.add('retrait $memberId');
  }
}

void main() {
  late _Network network;
  late Interests interests;
  final women = fakeProfiles(Gender.woman);

  setUp(() async {
    network = _Network();
    interests = Interests(network);
    await interests.load(Gender.woman);
  });

  test('charge les intérêts reçus et envoyés', () {
    expect(interests.loaded, isTrue);
    expect(interests.waiting, 1);
    expect(interests.received.single.profile.id, women[1].id);
    expect(interests.sent.map((i) => i.status), [
      InterestStatus.pending,
      InterestStatus.closed,
    ]);
  });

  test('accepter ouvre l’échange et retire l’intérêt de la liste', () async {
    final id = women[1].id;
    final answer = await interests.accept(id);
    expect(answer.failure, isNull);
    expect(answer.matched, isTrue);
    expect(interests.received, isEmpty);
    expect(interests.accepted.single.id, id);
    expect(network.answers, ['oui $id']);
  });

  test('sans réseau, l’intérêt reste pour réessayer', () async {
    network.up = false;
    final id = women[1].id;
    expect((await interests.accept(id)).failure, Failure.offline);
    expect(await interests.decline(id), Failure.offline);
    expect(interests.waiting, 1);
    expect(interests.isBusy(id), isFalse);
  });

  test('décliner et retirer', () async {
    expect(await interests.decline(women[1].id), isNull);
    expect(interests.received, isEmpty);
    expect(await interests.withdraw(women[2].id), isNull);
    expect(interests.sent.map((i) => i.profile.id), [women[0].id]);
    expect(network.answers, ['non ${women[1].id}', 'retrait ${women[2].id}']);
  });

  test('un double appui ne répond qu’une fois', () async {
    final id = women[1].id;
    await Future.wait([interests.accept(id), interests.accept(id)]);
    expect(network.answers, ['oui $id']);
  });

  test('la déconnexion efface tout', () async {
    await interests.accept(women[1].id);
    interests.clear();
    expect(interests.loaded, isFalse);
    expect(interests.sent, isEmpty);
    expect(interests.accepted, isEmpty);
  });
}
