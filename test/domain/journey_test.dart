import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/domain/journey.dart';

void main() {
  const awa = JourneyMember(id: 'awa', identityVerified: true);
  const ibrahima = JourneyMember(id: 'ibrahima', identityVerified: true);
  const both = {'awa', 'ibrahima'};

  Matcher fails(JourneyError error) =>
      throwsA(isA<JourneyException>().having((e) => e.error, 'error', error));

  test('un intérêt accepté des deux côtés ouvre un échange', () {
    expect(
      advanceJourney(
        from: JourneyStage.interest,
        to: JourneyStage.exchange,
        members: (awa, ibrahima),
        consents: both,
      ),
      JourneyStage.exchange,
    );
  });

  test('chacun peut arrêter seul, même sans identité vérifiée', () {
    expect(
      advanceJourney(
        from: JourneyStage.families,
        to: JourneyStage.closed,
        members: (awa, const JourneyMember(id: 'x', identityVerified: false)),
        consents: const {},
      ),
      JourneyStage.closed,
    );
  });

  test('on ne saute pas d’étape', () {
    expect(
      () => advanceJourney(
        from: JourneyStage.interest,
        to: JourneyStage.families,
        members: (awa, ibrahima),
        consents: both,
      ),
      fails(JourneyError.invalidTransition),
    );
  });

  test('l’identité et l’accord des deux membres sont exigés', () {
    expect(
      () => advanceJourney(
        from: JourneyStage.interest,
        to: JourneyStage.exchange,
        members: (awa, const JourneyMember(id: 'x', identityVerified: false)),
        consents: const {'awa', 'x'},
      ),
      fails(JourneyError.identityRequired),
    );
    expect(
      () => advanceJourney(
        from: JourneyStage.exchange,
        to: JourneyStage.families,
        members: (awa, ibrahima),
        consents: const {'awa'},
      ),
      fails(JourneyError.mutualConsentRequired),
    );
  });

  test('deux échanges actifs au maximum', () {
    expect(
      () => advanceJourney(
        from: JourneyStage.interest,
        to: JourneyStage.exchange,
        members: (
          awa,
          const JourneyMember(
            id: 'ibrahima',
            identityVerified: true,
            activeExchanges: maxActiveExchanges,
          ),
        ),
        consents: both,
      ),
      fails(JourneyError.tooManyExchanges),
    );
  });
}
