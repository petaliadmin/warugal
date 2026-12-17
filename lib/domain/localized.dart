/// Langues de l'application.
enum AppLanguage {
  fr('Français'),
  en('English');

  const AppLanguage(this.label);

  final String label;
}

/// Contenu (et non libellé d'interface) disponible dans les deux langues.
class Localized {
  const Localized({required this.fr, required this.en});

  final String fr;
  final String en;

  String of(AppLanguage language) => switch (language) {
    AppLanguage.fr => fr,
    AppLanguage.en => en,
  };
}
