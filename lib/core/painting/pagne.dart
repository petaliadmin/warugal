import 'dart:ui';

import '../theme/app_colors.dart';
import 'app_icon.dart' show diamondPath;

/// Couleurs d'une bande de pagne tissé : fond, motif principal, rehaut.
typedef PagneColors = (Color base, Color main, Color accent);

const List<PagneColors> pagnePalettes = [
  (AppColors.thioup, AppColors.thread, AppColors.saffron),
  (AppColors.thread, AppColors.indigo, AppColors.kola),
  (AppColors.kola, AppColors.saffron, AppColors.thread),
  (AppColors.saffron, AppColors.indigo, AppColors.kola),
];

/// Dessine une bande de pagne « sër u rabal ».
///
/// Les motifs (losange, chevrons, damier, sablier) s'enchaînent tous les
/// [module] pixels à partir de [firstMotif].
void paintPagne(
  Canvas canvas,
  Rect rect,
  PagneColors colors, {
  int firstMotif = 0,
  double? module,
}) {
  final (base, main, accent) = colors;
  final u = module ?? rect.width;
  final x = rect.left, w = rect.width, right = rect.right, cx = x + w / 2;
  canvas.drawRect(rect, Paint()..color = base);

  void fill(Path path, Color color) =>
      canvas.drawPath(path, Paint()..color = color);

  for (var i = 0; i <= rect.height ~/ u; i++) {
    final y = rect.top + i * u;
    if (y + u > rect.bottom + 0.1) break;
    switch ((firstMotif + i) % 4) {
      case 0:
        for (final (s, color) in [(0.46, main), (0.30, base), (0.16, accent)]) {
          fill(diamondPath(cx, y + u / 2, w * s, u * s), color);
        }
      case 1:
        for (var j = 0; j < 4; j++) {
          final a = y + u * (0.06 + j * 0.23);
          fill(
            Path()..addPolygon([
              Offset(x, a + u * 0.1),
              Offset(cx, a),
              Offset(right, a + u * 0.1),
              Offset(right, a + u * 0.2),
              Offset(cx, a + u * 0.1),
              Offset(x, a + u * 0.2),
            ], true),
            j.isEven ? main : accent,
          );
        }
      case 2:
        for (var j = 0; j < 4; j++) {
          for (var m = 0; m < 4; m++) {
            if ((j + m).isOdd) continue;
            canvas.drawRect(
              Rect.fromLTWH(
                x + w * (0.08 + m * 0.21),
                y + u * (0.08 + j * 0.21),
                w * 0.21,
                u * 0.21,
              ),
              Paint()..color = j < 2 ? main : accent,
            );
          }
        }
      case 3:
        for (final (edge, color) in [(x, accent), (right, main)]) {
          fill(
            Path()..addPolygon([
              Offset(edge, y + u * 0.1),
              Offset(cx, y + u * 0.5),
              Offset(edge, y + u * 0.9),
            ], true),
            color,
          );
        }
    }
  }
}
