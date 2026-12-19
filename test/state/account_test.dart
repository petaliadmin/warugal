import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/data/fake_repositories.dart';
import 'package:warugal/domain/failure.dart';
import 'package:warugal/domain/member.dart';
import 'package:warugal/domain/phone/phone_number.dart';
import 'package:warugal/domain/profile.dart';
import 'package:warugal/state/account.dart';
import 'package:warugal/state/app_scope.dart';

/// Connexion simulée qui note ce qu'on lui demande.
class _Auth extends FakeAuthRepository {
  final calls = <String>[];
  Failure? failure;

  @override
  Future<void> requestCode(String phone) async => calls.add('code $phone');

  @override
  Future<bool> verifyCode(String phone, String code) async {
    calls.add('connexion $phone');
    return true;
  }

  @override
  Future<void> requestPhoneChange(String phone) async {
    if (failure case final failure?) throw FailureException(failure);
    calls.add('nouveau $phone');
  }

  @override
  Future<void> confirmPhoneChange(String phone, String code) async =>
      calls.add('confirme $phone $code');
}

void main() {
  test('changer de numéro passe par le compte connecté', () async {
    final auth = _Auth();
    final account = Account(auth);
    account.setPhone(PhoneNumber(defaultCountry, '771234567'));
    await account.verify('123456');
    account.startPhoneChange();
    expect(account.changingPhone, isTrue);
    expect(account.phone.national, isEmpty, reason: 'le champ repart vide');
    account.setPhone(PhoneNumber(defaultCountry, '775550101'));
    expect(await account.requestCode(), isNull);
    final answer = await account.verify('654321');
    expect(answer.failure, isNull);
    expect(account.changingPhone, isFalse);
    expect(auth.calls, [
      'connexion +221771234567',
      'nouveau +221775550101',
      'confirme +221775550101 654321',
    ]);
  });

  test(
    'abandonner garde l’ancien numéro ; un numéro pris est refusé',
    () async {
      final auth = _Auth()..failure = Failure.phoneTaken;
      final account = Account(auth);
      account.setPhone(PhoneNumber(defaultCountry, '771234567'));
      account.startPhoneChange();
      account.setPhone(PhoneNumber(defaultCountry, '775550101'));
      expect(await account.requestCode(), Failure.phoneTaken);
      account.cancelPhoneChange();
      expect(account.changingPhone, isFalse);
      expect(account.phone.e164, '+221771234567');
    },
  );

  test('profil modifié, critères, et suspension signalée par l’API', () async {
    final app = AppState();
    app.session.setDetails(
      firstName: '  Awa ',
      age: 31,
      status: MaritalStatus.divorced,
      delay: MarriageDelay.asap,
      occupation: 'Infirmière à Thiès',
      quote: 'La confiance d’abord.',
      practice: Practice.fivePrayers,
      children: 1,
      familyInformed: true,
    );
    final member = app.session.member;
    expect(member.firstName, 'Awa');
    expect(member.occupation, 'Infirmière à Thiès');
    expect(member.children, 1);
    expect(await app.saveSeeking((minAge: 25, maxAge: 35)), isNull);
    expect(app.session.seeking, (minAge: 25, maxAge: 35));

    expect(app.session.suspended, isFalse);
    app.check(Failure.suspended);
    expect(app.session.suspended, isTrue);
    expect(app.notice.value, isNull, reason: 'l’écran de suspension explique');
  });
}
