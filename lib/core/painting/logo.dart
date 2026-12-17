import 'package:flutter/widgets.dart';

import '../motion/timeline.dart';
import '../theme/app_colors.dart';
import 'svg_path.dart';

/// Couleurs du symbole : bande de gauche, bande de droite, losange.
typedef LogoColors = (Color left, Color right, Color witness);

const LogoColors logoOnLight = (
  AppColors.indigo,
  AppColors.thioup,
  AppColors.kola,
);
const LogoColors logoOnDark = (
  AppColors.thread,
  AppColors.saffron,
  AppColors.kolaLight,
);

/// Symbole Warugal : deux bandes tissées qui se croisent, un témoin au sommet.
///
/// Avec [animated], les bandes arrivent de chaque côté puis le losange tombe.
class WarugalMark extends StatelessWidget {
  const WarugalMark({
    super.key,
    required this.width,
    this.height,
    this.colors = logoOnDark,
    this.animated = false,
    this.delay = 0.2,
  });

  final double width;
  final double? height;
  final LogoColors colors;
  final bool animated;

  /// Attente avant l'entrée, en secondes.
  final double delay;

  @override
  Widget build(BuildContext context) {
    final size = Size(width, height ?? width * 0.92);
    Widget paint(double t) =>
        CustomPaint(size: size, painter: _MarkPainter(colors, t - delay));
    return Semantics(
      label: 'Warugal',
      image: true,
      child: animated
          ? Timeline(seconds: delay + 1.4, builder: (context, t) => paint(t))
          : paint(double.infinity),
    );
  }
}

const _entrance = Cubic(0.2, 0.8, 0.3, 1);

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.colors, this.time);

  final LogoColors colors;
  final double time;

  static const _left = 'M4 20L20 20L36 60L52 20L68 20L44 80L28 80Z';
  static const _rightTop = 'M32 20L48 20L48.5 21.25L40.5 41.25Z';
  static const _rightBottom =
      'M59.5 48.75L64 60L80 20L96 20L72 80L56 80L51.5 68.75Z';
  static const _witness = 'M50 -3L59 7L50 17L41 7Z';

  @override
  void paint(Canvas canvas, Size size) {
    // Repère de 100 × 92, comme le fichier source du logo.
    final scale = size.width / 100 < size.height / 92
        ? size.width / 100
        : size.height / 92;
    canvas
      ..translate(
        (size.width - 100 * scale) / 2,
        (size.height - 92 * scale) / 2,
      )
      ..scale(scale)
      ..translate(0, 8);

    final (left, right, witness) = colors;
    final slide = _entrance.transform(interval(time, 0, 0.8));
    void band(List<String> shapes, Color color, double fromX) {
      canvas
        ..save()
        ..translate(fromX * (1 - slide), -110 * (1 - slide));
      for (final d in shapes) {
        canvas.drawPath(
          svgPath(d),
          Paint()..color = color.withValues(alpha: color.a * slide),
        );
      }
      canvas.restore();
    }

    band(const [_left], left, -70);
    band(const [_rightTop, _rightBottom], right, 70);

    final drop = keyframes(interval(time, 0.75, 0.6), const [
      (0, -60),
      (0.6, 3),
      (0.8, -3),
      (1, 0),
    ], Curves.easeOut);
    final opacity = keyframes(interval(time, 0.75, 0.6), const [
      (0, 0),
      (0.6, 1),
      (1, 1),
    ], Curves.easeOut);
    canvas
      ..save()
      ..translate(0, drop)
      ..drawPath(
        svgPath(_witness),
        Paint()..color = witness.withValues(alpha: witness.a * opacity),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.time != time || old.colors != colors;
}
