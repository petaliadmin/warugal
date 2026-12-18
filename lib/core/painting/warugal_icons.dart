/// Icônes Warugal, dessinées sur une grille de 24 : traits coupés droit,
/// angles vifs, et un losange (le « témoin » du logo) sur ce qui compte.
library;

/// Description vectorielle d'une icône.
class WarugalIconData {
  const WarugalIconData(
    this.strokes, {
    this.circles = const [],
    this.diamonds = const [],
    this.strokeWidth = 2,
    this.filled = false,
  });

  /// Tracés SVG (attribut `d`) dessinés au trait.
  final List<String> strokes;

  /// Cercles au trait : (centre x, centre y, rayon).
  final List<(double, double, double)> circles;

  /// Losanges pleins : (centre x, centre y, demi-diagonale).
  final List<(double, double, double)> diamonds;

  final double strokeWidth;

  /// Remplit aussi l'intérieur des tracés.
  final bool filled;
}

abstract final class WarugalIcons {
  /// Propositions.
  static const proposals = WarugalIconData(
    ['M4 8h11v13H4z', 'M8 4h12v13'],
    diamonds: [(9.5, 14.5, 2.6)],
  );

  /// Intérêt.
  static const interest = WarugalIconData(
    ['M12 20L3.5 11.5V7L7 4h2.5L12 7l2.5-3H17l3.500 3v4.500z'],
    diamonds: [(12, 12, 2.6)],
  );

  /// Échange.
  static const exchange = WarugalIconData(
    ['M3 4h13v9H8l-5 4z', 'M19 8h2v12l-4-3h-6'],
    diamonds: [(9.5, 8.5, 2.6)],
  );

  /// Familles.
  static const families = WarugalIconData(
    ['M3 21v-5l3-3h2l3 3M21 21v-5l-3-3h-2l-3 3M8.500 21h7'],
    circles: [(7, 7.5, 2.5), (17, 7.5, 2.5)],
    diamonds: [(12, 17.5, 2.2)],
  );

  /// Fiançailles.
  static const engagement = WarugalIconData(
    ['M9.500 9.500L12 7l2.500 2.500'],
    circles: [(12, 15, 6)],
    diamonds: [(12, 4, 2.6)],
  );

  /// Wali.
  static const wali = WarugalIconData(
    [
      'M4 21v-4l4-4h8l4 4v4',
      'M8 7.500V5l4-2 4 2v2.500a4 4 0 01-8 0zM8 6.500h8',
    ],
    diamonds: [(12, 18, 2.4)],
  );

  /// Identité vérifiée.
  static const verifiedId = WarugalIconData(
    ['M3 5h18v14H3z', 'M13.500 12l2 2 3.500-4'],
    diamonds: [(8, 12, 3)],
  );

  /// Photo floutée.
  static const blurredPhoto = WarugalIconData(
    ['M2.500 12L7 7.500h10l4.500 4.500L17 16.500H7z', 'M4 21L20 3'],
    diamonds: [(9, 11.3, 2)],
  );

  /// Appareil photo.
  static const camera = WarugalIconData(
    ['M3 8h4l2-3h6l2 3h4v12H3z'],
    circles: [(12, 13.5, 3.8)],
    diamonds: [(18, 10.5, 1.4)],
  );

  /// Galerie de photos.
  static const gallery = WarugalIconData(
    ['M3 4h18v16H3z', 'M3 17l5-5 4 4 3-3 6 6'],
    diamonds: [(15.5, 8.5, 2)],
  );

  /// Compatibilité.
  static const compatibility = WarugalIconData(
    ['M3 5l5 14h2l5-14', 'M21 5l-5 14h-2l-1.600-4.500M9 5l1.200 3.400'],
    diamonds: [(12, 3.6, 2.1)],
  );

  /// Parcours.
  static const journey = WarugalIconData(
    ['M5 21V10h14V4', 'M2.500 21h5M16 4l3-2.500L22 4'],
    diamonds: [(12, 10, 2.8)],
  );

  /// Conseil religieux.
  static const religiousAdvice = WarugalIconData(
    ['M12 6L9 4H3v14h6l3 2 3-2h6V4h-6z', 'M12 13v7'],
    diamonds: [(12, 9.5, 2.4)],
  );

  /// Mosquée.
  static const mosque = WarugalIconData(
    ['M3 21V11l4-4 4 4v10M3 21h18M16 21V7h4v14M16 11h4', 'M7 21v-5'],
    diamonds: [(18, 3.6, 2.2)],
  );

  /// Rendez-vous.
  static const appointment = WarugalIconData(
    ['M3 5h18v16H3zM3 10h18M8 2.500V7M16 2.500V7'],
    diamonds: [(12, 15.5, 2.6)],
  );

  /// Message vocal.
  static const voiceMessage = WarugalIconData(
    ['M3 4h18v13h-9l-5 4v-4H3z', 'M7.500 9v3M16.500 9v3'],
    diamonds: [(12, 10.5, 2.6)],
  );

  /// Documents.
  static const documents = WarugalIconData(
    ['M5 3h9l5 5v13H5zM14 3v5h5M8.500 17.500h7'],
    diamonds: [(10, 12, 2.4)],
  );

  /// Lieu.
  static const place = WarugalIconData(
    ['M12 21.500L5 13V7l4-4h6l4 4v6z'],
    diamonds: [(12, 9.8, 2.8)],
  );

  /// Notifications.
  static const notifications = WarugalIconData(
    ['M4 17l2-3V8l3-4h6l3 4v6l2 3zM9.500 21h5'],
    diamonds: [(12, 10.8, 2.6)],
  );

  /// Confidentialité.
  static const privacy = WarugalIconData(
    ['M4 10h16v11H4zM8 10V6l2-3h4l2 3v4'],
    diamonds: [(12, 15.5, 2.6)],
  );

  /// Filtres.
  static const filters = WarugalIconData(
    ['M3 6h9M17 6h4M3 12h3M11 12h10M3 18h11M19 18h2'],
    diamonds: [(14.5, 6, 2.4), (8.5, 12, 2.4), (16.5, 18, 2.4)],
  );

  /// Signaler.
  static const report = WarugalIconData(
    ['M5 22V3h14l-4 5.500 4 5.500H5'],
    diamonds: [(10, 8.5, 2.5)],
  );

  /// Retour.
  static const back = WarugalIconData(['M14 5l-7 7 7 7']);

  /// Suite.
  static const next = WarugalIconData(['M9 5l7 7-7 7']);

  /// Fermer.
  static const undo = WarugalIconData([
    'M8 5L3 10l5 5M3 10h11c4 0 7 2.500 7 5.500c0 3-3 5.500-7 5.500h-3',
  ]);
  static const close = WarugalIconData(['M5 5l14 14M19 5L5 19']);

  /// Oui.
  static const check = WarugalIconData(['M4 12.500l5.500 5.500L20 6.500']);

  /// Lire.
  static const play = WarugalIconData(['M7 4l12 8-12 8z'], filled: true);

  /// Pause.
  static const pause = WarugalIconData(['M8 5v14M16 5v14'], strokeWidth: 4);

  /// Micro.
  static const mic = WarugalIconData([
    'M9 3h6v10l-3 2-3-2zM5 11v3l4 4h6l4-4v-3M12 18v4',
  ]);

  /// Envoyer.
  static const send = WarugalIconData(['M3 4l18 8-18 8 4-8zM7 12h8']);

  /// Écouter.
  static const listen = WarugalIconData([
    'M4 9h4l5-5v16l-5-5H4z',
    'M17 8.500l2 3.500-2 3.500',
  ]);

  /// Moi.
  static const me = WarugalIconData(
    ['M4 21v-3l4-4h8l4 4v3'],
    circles: [(12, 7, 4)],
    diamonds: [(12, 18.5, 2.2)],
  );

  /// Téléphone.
  static const phone = WarugalIconData(
    ['M7 2h10v20H7zM10.500 18.500h3'],
    diamonds: [(12, 9.5, 2.6)],
  );

  /// Homme.
  static const man = WarugalIconData([
    'M8 9V5l4-2 4 2v4l-4 4zM8 7h8M4 21v-4l4-3h8l4 3v4',
  ]);

  /// Femme.
  static const woman = WarugalIconData([
    'M12 3L7 7v6l-4 8h18l-4-8V7zM12 7l-2 2v2l2 2 2-2V9z',
  ]);

  /// Aide.
  static const help = WarugalIconData(
    ['M3 4h18v13h-9l-5 4v-4H3z', 'M9.500 8.500h5v2.500H12v1'],
    diamonds: [(12, 14.2, 1.4)],
  );

  /// Pas de réseau.
  static const offline = WarugalIconData(
    ['M3 9l4-3h10l4 3M7 13.500l2.500-2h5l2.500 2M4 21L20 3'],
    diamonds: [(12, 18, 2.2)],
  );

  /// Moins.
  static const minus = WarugalIconData(['M5 12h14']);

  /// Plus.
  static const plus = WarugalIconData(['M5 12h14M12 5v14']);
}
