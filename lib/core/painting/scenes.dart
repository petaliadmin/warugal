import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart' show diamondPath;
import 'figures.dart';
import 'pagne.dart';
import 'svg_path.dart';

/// Scène vectorielle, dessinée dans un repère de taille [viewBox].
abstract class Scene {
  const Scene(this.viewBox);

  final Size viewBox;

  void paint(Canvas canvas);
}

/// Affiche une [Scene] à la manière de `object-fit: cover`.
class Illustration extends StatelessWidget {
  const Illustration(
    this.scene, {
    super.key,
    this.label,
    this.width = double.infinity,
    required this.height,
    this.alignment = Alignment.center,
  });

  final Scene scene;

  /// Description lue par les lecteurs d'écran ; nulle si décorative.
  final String? label;
  final double width;
  final double height;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final picture = RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _ScenePainter(scene, alignment)),
      ),
    );
    return label == null
        ? ExcludeSemantics(child: picture)
        : Semantics(image: true, label: label, child: picture);
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.scene, this.alignment);

  final Scene scene;
  final Alignment alignment;

  @override
  void paint(Canvas canvas, Size size) {
    final box = scene.viewBox;
    final scale = math.max(size.width / box.width, size.height / box.height);
    final offset = alignment.alongOffset(
      Offset(size.width - box.width * scale, size.height - box.height * scale),
    );
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(offset.dx, offset.dy)
      ..scale(scale)
      ..clipRect(Offset.zero & box);
    scene.paint(canvas);
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.scene != scene || old.alignment != alignment;
}

Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..color = color;

/// Portrait en buste devant un pagne ton sur ton.
class PortraitScene extends Scene {
  const PortraitScene(this.style) : super(const Size(600, 720));

  final PortraitStyle style;

  @override
  void paint(Canvas canvas) {
    final PortraitStyle(:background, :pattern, :figure) = style;
    canvas.drawRect(Offset.zero & viewBox, _fill(background));
    for (var i = 0; i < 6; i++) {
      paintPagne(canvas, Rect.fromLTWH(i * 100 + 4, 0, 92, 720), (
        background,
        pattern,
        pattern,
      ), firstMotif: i);
    }
    paintFigure(canvas, figure, 300, 330, 1.95);
  }

  @override
  bool operator ==(Object other) =>
      other is PortraitScene && identical(other.style, style);

  @override
  int get hashCode => identityHashCode(style);
}

const _calabash = Color(0xFFA5572A);

void _paintKola(Canvas canvas, double x, double y, double scale, Color color) {
  final seam = switch (color) {
    AppColors.kola => const Color(0xFF8E1C40),
    AppColors.thread => const Color(0xFFC9D2F3),
    _ => AppColors.kola,
  };
  canvas
    ..save()
    ..translate(x, y)
    ..scale(scale)
    ..drawPath(
      svgPath(
        'M-40 4C-40 -26 -18 -36 4 -34C30 -32 42 -14 40 6C38 28 18 36 -4 34C-28 32 -40 22 -40 4Z',
      ),
      _fill(color),
    )
    ..drawPath(svgPath('M-30 -14C-10 2 8 -4 34 14'), _stroke(seam, 5))
    ..restore();
}

/// Deux familles réunies autour d'une calebasse de kola.
class FamiliesScene extends Scene {
  const FamiliesScene() : super(const Size(800, 640));

  static const _rose = Color(0xFFE4557F);

  @override
  void paint(Canvas canvas) {
    canvas.drawRect(Offset.zero & viewBox, _fill(AppColors.saffron));
    for (var i = 0; i < 10; i++) {
      paintPagne(canvas, Rect.fromLTWH(i * 80 + 4, 0, 72, 300), const (
        Color(0xFFF0A91C),
        Color(0xFFF9CB62),
        AppColors.saffron,
      ), firstMotif: i);
    }
    canvas.drawPath(
      svgPath('M60 640V330A340 300 0 0 1 740 330V640Z'),
      _fill(AppColors.kola),
    );
    const people = [
      (
        170.0,
        262.0,
        1.02,
        FigureKind.elder,
        SkinTone.deep,
        AppColors.thread,
        AppColors.saffron,
        AppColors.indigo,
        AppColors.saffron,
      ),
      (
        630.0,
        262.0,
        1.02,
        FigureKind.woman,
        SkinTone.medium,
        AppColors.thioup,
        AppColors.saffron,
        AppColors.thread,
        Color(0xFFC9D2F3),
      ),
      (
        312.0,
        318.0,
        1.16,
        FigureKind.man,
        SkinTone.medium,
        AppColors.indigo,
        AppColors.saffron,
        AppColors.thread,
        AppColors.thioup,
      ),
      (
        496.0,
        318.0,
        1.16,
        FigureKind.woman,
        SkinTone.light,
        AppColors.thread,
        AppColors.kola,
        AppColors.saffron,
        Color(0xFFD8930F),
      ),
    ];
    for (final (x, y, scale, kind, skin, robe, trim, head, headTrim)
        in people) {
      paintFigure(
        canvas,
        Figure(
          kind: kind,
          skin: skin,
          robe: robe,
          embroidery: trim,
          headwear: head,
          headwearTrim: headTrim,
        ),
        x,
        y,
        scale,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(404, 578), width: 224, height: 44),
      _fill(const Color(0xFF5A2A16)),
    );
    const nuts = [
      (340.0, 562.0, AppColors.kola),
      (372.0, 548.0, AppColors.thread),
      (408.0, 542.0, _rose),
      (444.0, 550.0, AppColors.kola),
      (472.0, 564.0, AppColors.thread),
      (390.0, 566.0, _rose),
      (426.0, 568.0, AppColors.kola),
    ];
    for (final (x, y, color) in nuts) {
      _paintKola(canvas, x, y, 0.62, color);
    }
    canvas
      ..drawPath(
        svgPath(
          'M292 578C292 650 340 690 404 690C468 690 516 650 516 578C480 606 328 606 292 578Z',
        ),
        _fill(_calabash),
      )
      ..drawPath(
        svgPath('M300 604C350 630 458 630 508 604'),
        _stroke(AppColors.saffron, 5),
      );
  }
}

/// Théière et trois verres d'ataya.
class TeaScene extends Scene {
  const TeaScene() : super(const Size(800, 640));

  @override
  void paint(Canvas canvas) {
    canvas
      ..drawRect(Offset.zero & viewBox, _fill(AppColors.thioup))
      ..drawCircle(const Offset(560, 250), 190, _fill(const Color(0xFF5A6DDB)));
    for (var i = 0; i < 10; i++) {
      paintPagne(
        canvas,
        Rect.fromLTWH(i * 80 + 3, 480, 74, 160),
        (
          i.isOdd ? AppColors.indigo : AppColors.kola,
          AppColors.saffron,
          AppColors.thread,
        ),
        firstMotif: i % 4,
        module: 80,
      );
    }
    void oval(double y, double rx, double ry, Color color) => canvas.drawOval(
      Rect.fromCenter(center: Offset(400, y), width: rx * 2, height: ry * 2),
      _fill(color),
    );
    oval(478, 350, 46, AppColors.saffron);
    oval(468, 322, 34, const Color(0xFFD8930F));

    canvas.drawPath(
      svgPath('M140 300C70 290 70 400 150 400'),
      _stroke(AppColors.indigo, 20),
    );
    for (final (d, color) in const [
      ('M312 318L392 232L408 246L330 392Z', AppColors.indigo),
      (
        'M150 270C120 330 112 400 140 462H320C348 400 338 330 308 270Z',
        AppColors.indigo,
      ),
      ('M160 262L190 214H268L298 262Z', AppColors.indigo),
      ('M229 164L251 188L229 212L207 188Z', AppColors.kola),
    ]) {
      canvas.drawPath(svgPath(d), _fill(color));
    }
    canvas
      ..drawPath(
        svgPath('M144 290H314M128 420H330'),
        _stroke(AppColors.saffron, 7),
      )
      ..drawPath(diamondPath(229, 354, 29, 38), _fill(AppColors.saffron))
      ..drawPath(diamondPath(229, 354, 15, 20), _fill(AppColors.indigo));

    for (final (x, y) in const [
      (430.0, 470.0),
      (540.0, 478.0),
      (650.0, 470.0),
    ]) {
      canvas
        ..save()
        ..translate(x, y)
        ..drawPath(
          svgPath('M-38 -110H38L30 0H-30Z'),
          _fill(const Color(0xFFDCE4FA)),
        )
        ..drawPath(svgPath('M-36 -80H36L27 -6H-27Z'), _fill(_calabash))
        ..drawPath(svgPath('M-37 -92h74l-2 16h-70z'), _fill(AppColors.thread))
        ..drawPath(
          svgPath('M-35 -62L-23 -48L-12 -62L0 -48L12 -62L23 -48L35 -62'),
          _stroke(AppColors.saffron, 5),
        )
        ..restore();
    }
    canvas.drawPath(
      svgPath(
        'M430 326c-16 -22 16 -34 0 -58M540 334c-16 -22 16 -34 0 -58M650 326c-16 -22 16 -34 0 -58',
      ),
      _stroke(AppColors.thread, 6),
    );
  }
}

/// Carte d'identité vérifiée.
class IdentityScene extends Scene {
  const IdentityScene() : super(const Size(800, 640));

  static const _holder = Figure(
    kind: FigureKind.woman,
    skin: SkinTone.light,
    robe: AppColors.kola,
    embroidery: AppColors.thread,
    headwear: AppColors.thread,
    headwearTrim: Color(0xFFC9D2F3),
  );

  @override
  void paint(Canvas canvas) {
    canvas.drawRect(Offset.zero & viewBox, _fill(AppColors.thread));
    const strips = [
      (AppColors.indigo, AppColors.saffron, AppColors.kola),
      (AppColors.saffron, AppColors.indigo, AppColors.kola),
      (AppColors.kola, AppColors.thread, AppColors.saffron),
    ];
    for (final (i, colors) in strips.indexed) {
      paintPagne(
        canvas,
        Rect.fromLTWH(i * 70, 0, 64, 640),
        colors,
        firstMotif: i,
      );
    }
    const photo = Rect.fromLTWH(298, 198, 164, 234);
    canvas
      ..save()
      ..translate(500, 320)
      ..rotate(-6 * math.pi / 180)
      ..translate(-500, -320)
      ..drawRect(
        const Rect.fromLTWH(270, 170, 440, 290),
        _fill(AppColors.indigo),
      )
      ..drawRect(photo, _fill(AppColors.saffron))
      ..save()
      ..clipRect(photo);
    paintFigure(canvas, _holder, 380, 308, 0.72);
    canvas
      ..restore()
      ..drawPath(
        svgPath('M492 226H660M492 266H610'),
        _stroke(AppColors.thread, 14),
      )
      ..drawPath(
        svgPath('M492 306H676M492 340H640'),
        _stroke(AppColors.thioup, 14),
      )
      ..restore()
      ..drawPath(diamondPath(636, 452, 100, 100), _fill(AppColors.kola))
      ..drawPath(
        svgPath('M592 452L626 486L684 420'),
        _stroke(AppColors.thread, 20),
      );
  }
}
