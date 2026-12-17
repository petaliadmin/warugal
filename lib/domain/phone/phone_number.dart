import '../localized.dart';
import 'countries.dart';
import 'country.dart';

/// Pays proposé à l'ouverture de l'app.
final defaultCountry = countryByIso('SN');

/// Pays les plus utiles en premier : le Sénégal, ses voisins, la diaspora.
final suggestedCountries = [
  for (final iso in const [
    'SN', 'GM', 'ML', 'MR', 'GN', 'GW', 'CI', //
    'FR', 'IT', 'ES', 'US', 'CA',
  ])
    countryByIso(iso),
];

Country countryByIso(String iso) =>
    allCountries.firstWhere((c) => c.iso == iso);

/// Ce qui empêche d'utiliser un numéro.
enum PhoneIssue { empty, tooShort, notMobile }

/// Numéro mobile en cours de saisie dans un pays donné.
class PhoneNumber {
  const PhoneNumber(this.country, this.digits);

  final Country country;

  /// Chiffres tels que tapés, préfixe national compris.
  final String digits;

  /// Interprète une saisie ou un collage. Un indicatif (`+33`, `0033`) change
  /// de pays.
  factory PhoneNumber.parse(String input, Country current) {
    final text = input.trim();
    final digits = digitsOf(text);
    final international = text.startsWith('+')
        ? digits
        : text.startsWith('00')
        ? digits.substring(2)
        : null;
    if (international == null) return PhoneNumber(current, digits);
    return _fromInternational(international, current) ??
        PhoneNumber(current, digits);
  }

  static PhoneNumber? _fromInternational(String digits, Country current) {
    PhoneNumber? partial;
    for (final country in [current, ...suggestedCountries, ...allCountries]) {
      if (!digits.startsWith(country.dialCode)) continue;
      final number = PhoneNumber(
        country,
        digits.substring(country.dialCode.length),
      );
      if (number.issue == null) return number;
      partial ??= number;
    }
    return partial;
  }

  bool get _hasTrunk {
    final trunk = country.trunk;
    if (trunk.isEmpty || !digits.startsWith(trunk)) return false;
    return !digitsOf(country.example).startsWith(trunk);
  }

  /// Chiffres sans le préfixe national.
  String get national =>
      _hasTrunk ? digits.substring(country.trunk.length) : digits;

  PhoneIssue? get issue {
    if (national.isEmpty) return PhoneIssue.empty;
    if (RegExp('^(?:${country.mobilePattern})\$').hasMatch(national)) {
      return null;
    }
    return national.length < digitsOf(country.example).length
        ? PhoneIssue.tooShort
        : PhoneIssue.notMobile;
  }

  bool get isValid => issue == null;

  /// Format international, celui qu'attend le serveur.
  String get e164 => '+${country.dialCode}$national';

  /// Chiffres groupés comme dans le pays.
  String get formatted {
    final grouped = _group(national, country.example);
    if (!_hasTrunk) return grouped;
    return country.trunk == '0' ? '0$grouped' : '${country.trunk} $grouped';
  }

  /// Pour l'affichage, sur une seule ligne : +221 77 123 45 67.
  String get international =>
      '+${country.dialCode} ${_group(national, country.example)}'.replaceAll(
        ' ',
        '\u00a0',
      );

  static String _group(String digits, String example) {
    final buffer = StringBuffer();
    var used = 0;
    for (final char in example.split('')) {
      if (used == digits.length) break;
      buffer.write(char == ' ' ? ' ' : digits[used++]);
    }
    return '$buffer${digits.substring(used)}'.trim();
  }

  static String digitsOf(String text) => text.replaceAll(RegExp(r'\D'), '');
}

/// Pays dont le nom, dans les deux langues, ou l'indicatif commence par
/// [query]. Les accents et la casse ne comptent pas.
List<Country> searchCountries(String query, AppLanguage language) {
  final sorted = [...allCountries]
    ..sort(
      (a, b) => _plain(a.name(language)).compareTo(_plain(b.name(language))),
    );
  final wanted = _plain(query.trim());
  if (wanted.isEmpty) return sorted;
  final digits = PhoneNumber.digitsOf(wanted);
  return [
    for (final country in sorted)
      if (digits.isNotEmpty
          ? country.dialCode.startsWith(digits)
          : country.iso.toLowerCase() == wanted ||
                AppLanguage.values.any(
                  (l) =>
                      _plain(' ${country.name(l)}')
                          .replaceAll(RegExp('[-’(]'), ' ')
                          .contains(' $wanted'),
                ))
        country,
  ];
}

String _plain(String text) {
  const from = 'àâäáãåçéèêëíîïñóôöõúùûüÿ';
  const to = 'aaaaaaceeeeiiinoooouuuuy';
  final lower = text.toLowerCase().replaceAll("'", '’');
  return String.fromCharCodes([
    for (final unit in lower.codeUnits)
      switch (from.codeUnits.indexOf(unit)) {
        -1 => unit,
        final i => to.codeUnitAt(i),
      },
  ]);
}
