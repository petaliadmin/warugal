import 'package:flutter/widgets.dart';

import '../motion/timeline.dart';
import '../theme/app_colors.dart';
import 'app_icon.dart' show diamondPath;
import 'pagne.dart';

/// Révèle [rect] du bas vers le haut selon [progress], puis le dessine.
void _reveal(Canvas canvas, Rect rect, double progress, VoidCallback paint) {
  if (progress <= 0) return;
  canvas
    ..save()
    ..clipRect(
      Rect.fromLTRB(
        rect.left,
        rect.bottom - rect.height * progress,
        rect.right,
        rect.bottom,
      ),
    );
  paint();
  canvas.restore();
}

void _bareThreads(
  Canvas canvas,
  double from,
  double width,
  double height,
  double step,
  Color color,
) {
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = color;
  for (var x = from; x < width; x += step) {
    canvas.drawLine(Offset(x, 0), Offset(x, height), paint);
  }
}

class _WeavePainter extends CustomPainter {
  const _WeavePainter(this.time, this.draw, this.key);

  final double time;
  final void Function(Canvas canvas, Size size, double time) draw;

  /// Change quand le dessin change à temps égal.
  final Object key;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size, time);

  @override
  bool shouldRepaint(_WeavePainter old) => old.time != time || old.key != key;
}

/// Six bandes de pagne qui se tissent côte à côte, de bas en haut.
class WovenCloth extends StatelessWidget {
  const WovenCloth({super.key, required this.height, this.delay = 0});

  final double height;

  /// Attente avant le tissage, en secondes.
  final double delay;

  static const _strips = 6;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: Timeline(
        seconds: delay + 1.5,
        builder: (context, time) => CustomPaint(
          size: Size(double.infinity, height),
          painter: _WeavePainter(time, _draw, height),
        ),
      ),
    ),
  );

  void _draw(Canvas canvas, Size size, double time) {
    final module = size.width / _strips;
    for (var i = 0; i < _strips; i++) {
      final rect = Rect.fromLTWH(i * module, 0, module - 4, size.height);
      final t = interval(time, delay + i * 0.09, 1);
      _reveal(canvas, rect, Curves.easeOut.transform(t), () {
        paintPagne(
          canvas,
          rect,
          pagnePalettes[i % 4],
          firstMotif: i * 3 % 4,
          module: module,
        );
      });
    }
  }
}

/// Pagne à moitié tissé : une bande sur deux, l'autre moitié attend.
class HalfWovenCloth extends StatelessWidget {
  const HalfWovenCloth({super.key, required this.height, required this.label});

  final double height;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: RepaintBoundary(
      child: Timeline(
        seconds: 2,
        builder: (context, time) => CustomPaint(
          size: Size(double.infinity, height),
          painter: _WeavePainter(time, _draw, height),
        ),
      ),
    ),
  );

  void _draw(Canvas canvas, Size size, double time) {
    _bareThreads(
      canvas,
      6,
      size.width,
      size.height,
      11,
      const Color(0xFF7C89CF),
    );
    final module = size.width / 6;
    for (final i in const [0, 2, 4]) {
      final rect = Rect.fromLTWH(i * module, 0, module, size.height);
      final t = interval(time, 0.2 + i * 0.15, 1);
      _reveal(canvas, rect, Curves.easeOut.transform(t), () {
        paintPagne(
          canvas,
          rect,
          pagnePalettes[i % 4],
          firstMotif: i * 3 % 4,
          module: module,
        );
      });
    }
  }
}

/// Le pagne du parcours : une bande tissée par étape franchie, de bas en haut.
class JourneyCloth extends StatelessWidget {
  const JourneyCloth({super.key, required this.woven, required this.label});

  /// Nombre d'étapes tissées, de 0 à 4.
  final int woven;
  final String label;

  static const width = 96.0;
  static const stepHeight = 124.0;
  static const _steps = <(PagneColors, int)>[
    ((AppColors.kola, AppColors.saffron, AppColors.thread), 1),
    ((AppColors.thioup, AppColors.thread, AppColors.saffron), 2),
    ((AppColors.saffron, AppColors.indigo, AppColors.kola), 3),
    ((AppColors.indigo, AppColors.saffron, AppColors.kolaLight), 0),
  ];

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: RepaintBoundary(
      child: Timeline(
        seconds: 0.9 + 0.6 * woven,
        builder: (context, time) => CustomPaint(
          size: Size(width, stepHeight * _steps.length),
          painter: _WeavePainter(time, _draw, woven),
        ),
      ),
    ),
  );

  void _draw(Canvas canvas, Size size, double time) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.thread);
    _bareThreads(canvas, 4, size.width, size.height, 11, AppColors.bareThread);
    for (var i = 0; i < woven.clamp(0, _steps.length); i++) {
      final (colors, motif) = _steps[i];
      final rect = Rect.fromLTWH(
        0,
        size.height - stepHeight * (i + 1),
        size.width,
        stepHeight,
      );
      final t = interval(time, 0.2 + i * 0.6, 0.7);
      _reveal(canvas, rect, Curves.easeOut.transform(t), () {
        paintPagne(
          canvas,
          rect,
          colors,
          firstMotif: motif,
          module: stepHeight / 2,
        );
      });
    }
  }
}

/// Bande horizontale de progression : un motif tissé par étape.
class ProgressBand extends StatelessWidget {
  const ProgressBand({
    super.key,
    required this.done,
    required this.total,
    required this.label,
    this.width = double.infinity,
    this.height = 26,
    this.animated = true,
  });

  final int done;
  final int total;
  final String label;
  final double width;
  final double height;
  final bool animated;

  static const List<PagneColors> _motifs = [
    (AppColors.kola, AppColors.saffron, AppColors.thread),
    (AppColors.thioup, AppColors.thread, AppColors.saffron),
    (AppColors.saffron, AppColors.indigo, AppColors.kola),
    (AppColors.indigo, AppColors.saffron, AppColors.thread),
  ];

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    child: Timeline(
      seconds: 0.8,
      builder: (context, time) => CustomPaint(
        size: Size(width, height),
        painter: _WeavePainter(animated ? time : double.infinity, _draw, (
          done,
          total,
        )),
      ),
    ),
  );

  void _draw(Canvas canvas, Size size, double time) {
    final u = size.width / total, h = size.height;
    final thread = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AppColors.bareThread;
    canvas.clipRect(Offset.zero & size);
    for (var i = 0; i < total; i++) {
      final x = i * u;
      if (i >= done) {
        for (final y in const [4.0, 10.0, 16.0, 22.0]) {
          canvas.drawLine(Offset(x, y), Offset(x + u, y), thread);
        }
        continue;
      }
      final reveal = i == done - 1
          ? Curves.easeOut.transform(interval(time, 0.15, 0.6))
          : 1.0;
      if (reveal == 0) continue;
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(x, 0, u * reveal, h));
      _motif(canvas, i, x, u, h);
      canvas.restore();
    }
  }

  void _motif(Canvas canvas, int i, double x, double u, double h) {
    final (base, main, accent) = _motifs[i % 4];
    canvas.drawRect(Rect.fromLTWH(x, 0, u, h), Paint()..color = base);
    if (i.isEven) {
      final cx = x + u / 2;
      canvas
        ..drawPath(diamondPath(cx, h / 2, 15, h / 2 - 1), Paint()..color = main)
        ..drawPath(
          diamondPath(cx, h / 2, 7, h / 2 - 7),
          Paint()..color = accent,
        );
      return;
    }
    for (final (j, color) in [(0.0, main), (1.2, accent), (2.4, main)]) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x + j * u / 4, h),
          Offset(x + (j + 1) * u / 4, 0),
          Offset(x + (j + 1.5) * u / 4, 0),
          Offset(x + (j + 0.5) * u / 4, h),
        ], true),
        Paint()..color = color,
      );
    }
  }
}
