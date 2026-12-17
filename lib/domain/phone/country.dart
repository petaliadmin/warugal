import '../localized.dart';

/// Pays d'un numéro de téléphone, avec le format de ses mobiles.
class Country {
  const Country(
    this.iso,
    this.dialCode,
    this._fr,
    this._en,
    this.mobilePattern,
    this.trunk,
    this.maxDigits,
    this.example,
  );

  /// Code ISO 3166 à deux lettres.
  final String iso;

  /// Indicatif, sans le « + ».
  final String dialCode;
  final String _fr;
  final String _en;

  /// Expression d'un numéro mobile national complet, sans préfixe [trunk].
  final String mobilePattern;

  /// Préfixe tapé seulement dans le pays, comme le 0 en France.
  final String trunk;
  final int maxDigits;

  /// Numéro d'exemple ; ses espaces donnent les groupes de chiffres.
  final String example;

  String name(AppLanguage language) => language == AppLanguage.fr ? _fr : _en;

  /// Drapeau, obtenu en traduisant les deux lettres du code ISO.
  String get flag => String.fromCharCodes([
    for (final letter in iso.codeUnits) 0x1F1E6 + letter - 0x41,
  ]);
}
