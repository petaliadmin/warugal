import 'package:flutter/widgets.dart';

import '../motion/entrance.dart';
import '../theme/app_colors.dart';
import 'app_label.dart';
import 'tappable.dart';

/// Ligne de nouveauté ou de conversation.
class NewsTile extends StatelessWidget {
  const NewsTile({
    super.key,
    required this.leading,
    required this.title,
    required this.time,
    required this.onTap,
    this.detail,
    this.order = 0,
    this.highlighted = false,
  });

  final Widget leading;
  final String title;
  final String? detail;
  final String time;
  final VoidCallback onTap;
  final int order;

  /// Nouveauté non lue.
  final bool highlighted;

  @override
  Widget build(BuildContext context) => SlideUp(
    delay: order * 0.08,
    child: Tappable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.saffron : AppColors.thread,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppLabel(
                    title,
                    size: 18,
                    weight: FontWeight.w700,
                    height: 1.25,
                  ),
                  if (detail case final detail?) AppLabel(detail),
                ],
              ),
            ),
            const SizedBox(width: 14),
            AppLabel(time, size: 14),
          ],
        ),
      ),
    ),
  );
}
