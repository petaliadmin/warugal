import 'package:flutter/widgets.dart';

import '../motion/entrance.dart';
import '../painting/app_icon.dart';
import '../theme/app_colors.dart';
import 'app_label.dart';
import 'tappable.dart';

/// Réponse en un geste : icône, libellé, précision éventuelle.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile(
    this.title, {
    super.key,
    required this.onTap,
    this.icon,
    this.detail,
    this.order = 0,
    this.background = AppColors.thread,
  });

  final String title;
  final String? detail;
  final WarugalIconData? icon;
  final VoidCallback onTap;

  /// Rang dans la liste : décale l'apparition.
  final int order;
  final Color background;

  @override
  Widget build(BuildContext context) => SlideUp(
    delay: order * 0.07 + 0.1,
    child: Tappable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            if (icon case final icon?) ...[
              AppIcon(icon, size: 32),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppLabel(title, size: 19, weight: FontWeight.w700),
                  if (detail case final detail?)
                    AppLabel.muted(detail, size: 15),
                ],
              ),
            ),
            const SizedBox(width: 16),
            const AppIcon(WarugalIcons.next, size: 20, color: AppColors.muted),
          ],
        ),
      ),
    ),
  );
}
