import 'dart:ui';

import '../theme/app_colors.dart';
import '../widgets/photo.dart';
import 'svg_path.dart';

/// Les trois silhouettes : homme, aîné, femme voilée. Sans visage, par pudeur.
enum FigureKind { man, elder, woman }

enum SkinTone {
  light(Color(0xFF8B5439), Color(0xFF73432C)),
  medium(Color(0xFF6A3D2A), Color(0xFF55301F)),
  deep(Color(0xFF4E2C20), Color(0xFF3D2117));

  const SkinTone(this.color, this.shade);

  final Color color;
  final Color shade;
}

/// Tenue et couleurs d'un personnage.
class Figure {
  const Figure({
    required this.kind,
    required this.skin,
    required this.robe,
    required this.embroidery,
    required this.headwear,
    required this.headwearTrim,
  });

  final FigureKind kind;
  final SkinTone skin;
  final Color robe;
  final Color embroidery;
  final Color headwear;
  final Color headwearTrim;
}

/// Dessine [figure] en buste, le menton vers ([x], [y] + 42 × [scale]).
void paintFigure(
  Canvas canvas,
  Figure figure,
  double x,
  double y,
  double scale,
) {
  canvas
    ..save()
    ..translate(x, y)
    ..scale(scale);

  void fill(String d, Color color) =>
      canvas.drawPath(svgPath(d), Paint()..color = color);
  void stroke(String d, Color color, double width) => canvas.drawPath(
    svgPath(d),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color,
  );

  fill(
    'M-134 440L-128 330C-128 120 -84 74 -30 56L30 56C84 74 128 120 128 330L134 440Z',
    figure.robe,
  );

  final skin = figure.skin;
  if (figure.kind == FigureKind.woman) {
    fill(
      'M0 -84C-50 -84 -60 -44 -56 -6C-54 40 -92 74 -78 128C-40 168 40 168 78 128C92 74 54 40 56 -6C60 -44 50 -84 0 -84Z',
      figure.headwear,
    );
    fill(
      'M0 -58C-27 -58 -35 -36 -34 -10C-33 22 -16 38 0 38C16 38 33 22 34 -10C35 -36 27 -58 0 -58Z',
      skin.color,
    );
    stroke(
      'M-47 14C-28 74 30 84 70 74M-60 60C-26 108 34 116 78 104',
      figure.headwearTrim,
      5,
    );
    stroke('M-92 176C-40 212 40 212 92 176', figure.embroidery, 6);
  } else {
    final elder = figure.kind == FigureKind.elder;
    fill('M-19 18H19V58L0 82L-19 58Z', skin.shade);
    for (final side in [-41.0, 41.0]) {
      canvas.drawCircle(Offset(side, -10), 9, Paint()..color = skin.shade);
    }
    fill('M-40 -34C-42 18 -22 42 0 42C22 42 42 18 40 -34Z', skin.color);
    final chin = elder ? 60 : 50;
    fill(
      'M-40 -14C-40 30 -22 $chin 0 ${chin}C22 $chin 40 30 40 -14C36 10 22 12 0 12C-22 12 -36 10 -40 -14Z',
      elder ? const Color(0xFFEDEFF8) : const Color(0xFF1A1414),
    );
    fill(
      'M-43 -28L-39 -68Q0 -84 39 -68L43 -28Q0 -42 -43 -28Z',
      figure.headwear,
    );
    fill(
      'M-43 -28L-41.5 -42Q0 -56 41.5 -42L43 -28Q0 -42 -43 -28Z',
      figure.headwearTrim,
    );
    stroke(
      'M-30 58L0 92L30 58M0 92V190M-26 110H26V190H-26Z',
      figure.embroidery,
      6,
    );
    fill('M0 128L12 146L0 164L-12 146Z', figure.embroidery);
  }
  canvas.restore();
}

/// Fond et tenue d'un portrait de profil, et la vraie photo s'il y en a une.
class PortraitStyle {
  const PortraitStyle(
    this.background,
    this.pattern,
    this.figure, {
    this.picture,
  });

  final Color background;
  final Color pattern;
  final Figure figure;

  /// Montrée à la place de l'illustration, qui reste en attendant le
  /// téléchargement ou si celui-ci échoue.
  final Picture? picture;

  PortraitStyle withPicture(Picture? picture) => picture == null
      ? this
      : PortraitStyle(background, pattern, figure, picture: picture);
}

/// Portraits illustrés : ils remplacent les vraies photos dans cette phase.
abstract final class Portraits {
  static const ibrahima = PortraitStyle(
    AppColors.saffron,
    Color(0xFFF9CB62),
    Figure(
      kind: FigureKind.man,
      skin: SkinTone.medium,
      robe: AppColors.indigo,
      embroidery: AppColors.saffron,
      headwear: AppColors.thread,
      headwearTrim: AppColors.thioup,
    ),
  );
  static const cheikh = PortraitStyle(
    AppColors.thioup,
    Color(0xFF5A6DDB),
    Figure(
      kind: FigureKind.man,
      skin: SkinTone.deep,
      robe: AppColors.thread,
      embroidery: AppColors.thioup,
      headwear: AppColors.kola,
      headwearTrim: AppColors.saffron,
    ),
  );
  static const omar = PortraitStyle(
    AppColors.kola,
    Color(0xFFD24A74),
    Figure(
      kind: FigureKind.man,
      skin: SkinTone.light,
      robe: AppColors.saffron,
      embroidery: AppColors.indigo,
      headwear: AppColors.indigo,
      headwearTrim: AppColors.saffron,
    ),
  );
  static const awa = PortraitStyle(
    Color(0xFFC9D2F3),
    Color(0xFFDCE4FA),
    Figure(
      kind: FigureKind.woman,
      skin: SkinTone.medium,
      robe: AppColors.kola,
      embroidery: AppColors.saffron,
      headwear: AppColors.indigo,
      headwearTrim: AppColors.thioup,
    ),
  );
  static const khady = PortraitStyle(
    AppColors.thioup,
    Color(0xFF5A6DDB),
    Figure(
      kind: FigureKind.woman,
      skin: SkinTone.deep,
      robe: AppColors.thread,
      embroidery: AppColors.kola,
      headwear: AppColors.saffron,
      headwearTrim: Color(0xFFD8930F),
    ),
  );
  static const mariama = PortraitStyle(
    AppColors.saffron,
    Color(0xFFF9CB62),
    Figure(
      kind: FigureKind.woman,
      skin: SkinTone.light,
      robe: AppColors.indigo,
      embroidery: AppColors.saffron,
      headwear: AppColors.thread,
      headwearTrim: Color(0xFFC9D2F3),
    ),
  );
  static const moussa = PortraitStyle(
    AppColors.indigo,
    Color(0xFF2B3382),
    Figure(
      kind: FigureKind.elder,
      skin: SkinTone.deep,
      robe: AppColors.thread,
      embroidery: AppColors.saffron,
      headwear: AppColors.saffron,
      headwearTrim: AppColors.kola,
    ),
  );
}
