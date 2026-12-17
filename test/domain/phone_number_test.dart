import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/domain/localized.dart';
import 'package:warugal/domain/phone/countries.dart';
import 'package:warugal/domain/phone/phone_number.dart';

void main() {
  PhoneNumber parse(String text, [String iso = 'SN']) =>
      PhoneNumber.parse(text, countryByIso(iso));

  test('le Sénégal est proposé par défaut', () {
    expect(defaultCountry.iso, 'SN');
    expect(defaultCountry.dialCode, '221');
    expect(suggestedCountries.first, defaultCountry);
  });

  test('un mobile sénégalais est accepté et mis en forme', () {
    final number = parse('771234567');
    expect(number.issue, isNull);
    expect(number.formatted, '77 123 45 67');
    expect(number.e164, '+221771234567');
  });

  test('les numéros incomplets, fixes ou trop longs sont refusés', () {
    expect(parse('').issue, PhoneIssue.empty);
    expect(parse('77 123').issue, PhoneIssue.tooShort);
    expect(parse('33 821 00 00').issue, PhoneIssue.notMobile);
    expect(parse('77 123 45 678').issue, PhoneIssue.notMobile);
  });

  test('le 0 national est retiré de l’envoi', () {
    final number = parse('06 12 34 56 78', 'FR');
    expect(number.issue, isNull);
    expect(number.formatted, '06 12 34 56 78');
    expect(number.e164, '+33612345678');
  });

  test('coller un numéro international change de pays', () {
    expect(parse('+33 6 12 34 56 78').country.iso, 'FR');
    expect(parse('0039 312 345 6789').country.iso, 'IT');
    expect(parse('+221 77 123 45 67', 'FR').e164, '+221771234567');
  });

  test('chaque pays accepte son propre exemple', () {
    for (final country in allCountries) {
      final number = PhoneNumber(
        country,
        PhoneNumber.digitsOf(country.example),
      );
      expect(number.issue, isNull, reason: country.iso);
      expect(number.formatted, country.example, reason: country.iso);
    }
  });

  test('la recherche ignore accents et casse', () {
    List<String> find(String query) => [
      for (final c in searchCountries(query, AppLanguage.fr)) c.iso,
    ];
    expect(find('senegal'), ['SN']);
    expect(find('+221'), ['SN']);
    expect(find('ivoire'), ['CI']);
    expect(find('états'), contains('US'));
    expect(find(''), hasLength(allCountries.length));
  });
}
