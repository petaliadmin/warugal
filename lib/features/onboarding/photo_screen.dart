import 'package:flutter/widgets.dart';

import '../../core/painting/portrait_styles.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/tappable.dart';
import '../../state/app_scope.dart';

/// Montre la différence entre ce que voient les autres et ce que l'on voit.
class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key});

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  bool _asOthers = true;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget side(String text, bool asOthers) {
      final selected = _asOthers == asOthers;
      return Expanded(
        child: Tappable(
          onTap: () => setState(() => _asOthers = asOthers),
          selected: selected,
          focusRadius: 6,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.saffron : null,
              borderRadius: BorderRadius.circular(6),
            ),
            child: AppLabel(
              text,
              size: 16,
              weight: FontWeight.w600,
              align: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return QuestionPage(
      step: 8,
      title: s.photoTitle,
      subtitle: s.photoBody,
      body: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Portrait(
            context.app.session.portrait.style,
            label: s.yourPhoto,
            height: 330 * heroScale(context),
            focusY: 0.35,
            blur: _asOthers ? 15 : 0,
            zoom: 1.12,
            transition: const Duration(milliseconds: 700),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.thread,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [side(s.whatTheySee, true), side(s.whatISee, false)],
          ),
        ),
      ],
      actions: [
        PrimaryButton(s.keepPhoto, onTap: () => context.push(Routes.identity)),
      ],
    );
  }
}
