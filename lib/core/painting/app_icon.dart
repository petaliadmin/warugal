import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import 'svg_path.dart';
import 'warugal_icons.dart';

export 'warugal_icons.dart';

/// Icône vectorielle Warugal. Décorative par défaut : le libellé accessible
/// est porté par le bouton ou le texte voisin.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color = AppColors.indigo,
    this.accent = AppColors.kola,
  });

  final WarugalIconData icon;
  final double size;
  final Color color;

  /// Couleur du losange.
  final Color accent;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _AppIconPainter(icon, color, accent),
    ),
  );
}

class _AppIconPainter extends CustomPainter {
  const _AppIconPainter(this.icon, this.color, this.accent);

  final WarugalIconData icon;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = icon.strokeWidth
      ..color = color;
    for (final d in icon.strokes) {
      final path = svgPath(d);
      if (icon.filled) canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, stroke);
    }
    for (final (x, y, r) in icon.circles) {
      canvas.drawCircle(Offset(x, y), r, stroke);
    }
    for (final (x, y, r) in icon.diamonds) {
      canvas.drawPath(diamondPath(x, y, r, r), Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(_AppIconPainter old) =>
      old.icon != icon || old.color != color || old.accent != accent;
}

/// Losange centré en ([x], [y]), de demi-diagonales [rx] et [ry].
Path diamondPath(double x, double y, double rx, double ry) => Path()
  ..moveTo(x, y - ry)
  ..lineTo(x + rx, y)
  ..lineTo(x, y + ry)
  ..lineTo(x - rx, y)
  ..close();
