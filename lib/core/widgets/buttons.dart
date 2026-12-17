import 'package:flutter/widgets.dart';

import '../painting/app_icon.dart';
import '../theme/app_colors.dart';
import 'app_label.dart';
import 'tappable.dart';
import 'waveform.dart';

/// Bouton principal, pleine largeur.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
    this.text, {
    super.key,
    required this.onTap,
    this.background = AppColors.indigo,
    this.foreground = AppColors.white,
    this.icon,
    this.iconAccent = AppColors.saffron,
    this.height = 60,
    this.busy = false,
  });

  final String text;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;
  final WarugalIconData? icon;
  final Color iconAccent;
  final double height;

  /// Une réponse du serveur est attendue.
  final bool busy;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: busy ? null : onTap,
    child: Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy) ...[
            Waveform(color: foreground, playing: true, bars: 5),
            const SizedBox(width: 12),
          ] else if (icon case final icon?) ...[
            AppIcon(icon, color: foreground, accent: iconAccent),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: AppLabel(
              text,
              size: 18,
              weight: FontWeight.w700,
              color: foreground,
              align: TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Action secondaire, en texte seul.
class TextAction extends StatelessWidget {
  const TextAction(
    this.text, {
    super.key,
    required this.onTap,
    this.color = AppColors.indigo,
  });

  final String text;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      child: AppLabel(
        text,
        weight: FontWeight.w600,
        color: color,
        align: TextAlign.center,
      ),
    ),
  );
}

/// Bouton carré ou rond réduit à une icône.
class IconAction extends StatelessWidget {
  const IconAction(
    this.icon, {
    super.key,
    required this.label,
    required this.onTap,
    this.background,
    this.color = AppColors.indigo,
    this.size = 48,
    this.iconSize = 24,
    this.circle = false,
  });

  final WarugalIconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? background;
  final Color color;
  final double size;
  final double iconSize;
  final bool circle;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    label: label,
    focusRadius: circle ? size / 2 : 8,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(circle ? size / 2 : 8),
      ),
      child: AppIcon(icon, size: iconSize, color: color),
    ),
  );
}
