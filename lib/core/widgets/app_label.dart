import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Texte courant (Figtree).
class AppLabel extends StatelessWidget {
  const AppLabel(
    this.text, {
    super.key,
    this.size = 17,
    this.weight = FontWeight.w400,
    this.color = AppColors.indigo,
    this.height = AppText.bodyHeight,
    this.align,
    this.liveRegion = false,
  });

  const AppLabel.muted(
    this.text, {
    super.key,
    this.size = 17,
    this.weight = FontWeight.w400,
    this.height = AppText.bodyHeight,
    this.align,
    this.liveRegion = false,
  }) : color = AppColors.muted;

  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final double height;
  final TextAlign? align;

  /// Annonce les changements aux lecteurs d'écran.
  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      textAlign: align,
      style: AppText.body(
        size: size,
        weight: weight,
        color: color,
        height: height,
      ),
    );
    return liveRegion ? Semantics(liveRegion: true, child: label) : label;
  }
}
