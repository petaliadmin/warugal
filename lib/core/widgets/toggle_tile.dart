import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import 'app_label.dart';
import 'tappable.dart';

/// Réglage activable, avec son explication.
class ToggleTile extends StatelessWidget {
  const ToggleTile({
    super.key,
    required this.title,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String detail;
  final bool value;
  final VoidCallback onChanged;

  static const _duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onChanged,
    toggled: value,
    child: Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.thread,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppLabel(title, size: 18, weight: FontWeight.w700, height: 1.2),
                AppLabel.muted(detail, size: 15, height: 1.2),
              ],
            ),
          ),
          const SizedBox(width: 14),
          AnimatedContainer(
            duration: _duration,
            width: 64,
            height: 36,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: value ? AppColors.indigo : AppColors.fieldBorder,
              borderRadius: BorderRadius.circular(18),
            ),
            child: AnimatedAlign(
              duration: _duration,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: const SizedBox.square(
                dimension: 28,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
