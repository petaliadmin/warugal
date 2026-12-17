import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Titre d'écran en Reem Kufi, aux lignes équilibrées.
class Headline extends StatelessWidget {
  const Headline(
    this.text, {
    super.key,
    this.size = 34,
    this.color = AppColors.indigo,
    this.align = TextAlign.left,
  });

  final String text;
  final double size;
  final Color color;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: text,
    excludeSemantics: true,
    child: BalancedText(
      text,
      style: AppText.title(size: size, color: color),
      align: align,
      textScaler: MediaQuery.textScalerOf(context),
    ),
  );
}

/// Texte dont les lignes ont des longueurs proches : le nombre de lignes reste
/// minimal, puis la largeur est réduite tant qu'il ne change pas.
class BalancedText extends LeafRenderObjectWidget {
  const BalancedText(
    this.text, {
    super.key,
    required this.style,
    this.align = TextAlign.left,
    this.textScaler = TextScaler.noScaling,
  });

  final String text;
  final TextStyle style;
  final TextAlign align;
  final TextScaler textScaler;

  /// L'espacement des mots ignore les espaces insécables : on le leur rend.
  static TextSpan _span(String text, TextStyle style) {
    const nbsp = '\u00a0';
    final parts = text.split(nbsp);
    final space = TextStyle(letterSpacing: style.wordSpacing);
    return TextSpan(
      style: style,
      children: [
        for (final (i, part) in parts.indexed) ...[
          if (i > 0) TextSpan(text: nbsp, style: space),
          TextSpan(text: part),
        ],
      ],
    );
  }

  TextPainter _painter() => TextPainter(
    text: _span(text, style),
    textAlign: align,
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  );

  @override
  RenderBalancedText createRenderObject(BuildContext context) =>
      RenderBalancedText(_painter());

  @override
  void updateRenderObject(
    BuildContext context,
    RenderBalancedText renderObject,
  ) {
    renderObject.update(_span(text, style), align, textScaler);
  }
}

class RenderBalancedText extends RenderBox {
  RenderBalancedText(this._painter) : _scaler = _painter.textScaler;

  final TextPainter _painter;

  /// Échelle demandée, avant une éventuelle réduction.
  TextScaler _scaler;

  void update(TextSpan span, TextAlign align, TextScaler scaler) {
    if (span == _painter.text &&
        align == _painter.textAlign &&
        scaler == _scaler) {
      return;
    }
    _painter
      ..text = span
      ..textAlign = align;
    _scaler = scaler;
    markNeedsLayout();
  }

  /// Met le texte en page dans [maxWidth], réduit si un mot n'y tient pas.
  void _fit(double maxWidth) {
    _painter
      ..textScaler = _scaler
      ..layout(maxWidth: maxWidth);
    final longestWord = _painter.minIntrinsicWidth;
    if (longestWord <= maxWidth) return;
    final scale = _scaler.scale(100) / 100 * maxWidth / (longestWord + 1);
    _painter
      ..textScaler = TextScaler.linear(scale)
      ..layout(maxWidth: maxWidth);
  }

  /// Met le texte en page dans [maxWidth] et renvoie la largeur équilibrée.
  double _balance(double maxWidth) {
    _fit(maxWidth);
    final lines = _painter.computeLineMetrics().length;
    if (lines < 2 || !maxWidth.isFinite) return maxWidth;
    var low = 0.0, high = maxWidth;
    while (high - low > 0.5) {
      final middle = (low + high) / 2;
      _painter.layout(maxWidth: middle);
      final fits =
          _painter.computeLineMetrics().length <= lines &&
          _painter.minIntrinsicWidth <= middle;
      fits ? high = middle : low = middle;
    }
    _painter.layout(maxWidth: high);
    return high;
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) {
    _fit(double.infinity);
    return _painter.maxIntrinsicWidth;
  }

  double _heightFor(double width) {
    _fit(width);
    return _painter.height;
  }

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(width);

  Size _sizeFor(BoxConstraints constraints) {
    _fit(constraints.maxWidth);
    final width = constraints.hasBoundedWidth
        ? (_painter.textAlign == TextAlign.center
              ? constraints.maxWidth
              : math.max(constraints.minWidth, _painter.width))
        : _painter.width;
    return constraints.constrain(Size(width, _painter.height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _sizeFor(constraints);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _painter.computeDistanceToActualBaseline(baseline);

  double _dx = 0;
  double _balancedWidth = double.infinity;
  TextScaler _paintScaler = TextScaler.noScaling;

  @override
  void performLayout() {
    size = _sizeFor(constraints);
    final width = _balancedWidth = _balance(constraints.maxWidth);
    _paintScaler = _painter.textScaler;
    _dx = _painter.textAlign == TextAlign.center && width.isFinite
        ? (size.width - _painter.width) / 2
        : 0;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // Un calcul d'intrinsèques a pu changer la mise en page entre-temps.
    _painter
      ..textScaler = _paintScaler
      ..layout(maxWidth: _balancedWidth)
      ..paint(context.canvas, offset.translate(_dx, 0));
  }

  @override
  void dispose() {
    _painter.dispose();
    super.dispose();
  }
}
