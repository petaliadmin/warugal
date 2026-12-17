import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Styles de texte. `TextLeadingDistribution.even` reproduit l'interlignage
/// des maquettes (demi-interligne réparti en haut et en bas).
abstract final class AppText {
  static const bodyFamily = 'Figtree';
  static const titleFamily = 'ReemKufi';

  static const bodyHeight = 1.4;

  static TextStyle body({
    double size = 17,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.indigo,
    double height = bodyHeight,
  }) => TextStyle(
    fontFamily: bodyFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
    decoration: TextDecoration.none,
  );

  static TextStyle title({double size = 34, Color color = AppColors.indigo}) =>
      TextStyle(
        fontFamily: titleFamily,
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.15,
        wordSpacing: size * 0.14,
        leadingDistribution: TextLeadingDistribution.even,
        decoration: TextDecoration.none,
      );
}
