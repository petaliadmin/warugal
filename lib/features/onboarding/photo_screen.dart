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
import '../../state/session.dart';

/// Choix de la visibilité de sa photo : visible, sauf si l'on préfère le flou.
class PhotoScreen extends StatelessWidget {
  const PhotoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final session = context.app.session;
    final blurred = session.isOn(PrivacySetting.blurPhoto);
    Widget side(String text, {required bool blur}) {
      final selected = blurred == blur;
      return Expanded(
        child: Tappable(
          onTap: () => session.setPhotoBlurred(blur),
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
      title: s.photoTitle(blurred: blurred),
      subtitle: s.photoBody(blurred: blurred),
      body: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Portrait(
            session.portrait.style,
            label: s.yourPhoto,
            height: 330 * heroScale(context),
            focusY: 0.35,
            blur: blurred ? 15 : 0,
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
            children: [
              side(s.photoVisible, blur: false),
              side(s.photoBlurred, blur: true),
            ],
          ),
        ),
      ],
      actions: [
        PrimaryButton(s.keepPhoto, onTap: () => context.push(Routes.identity)),
      ],
    );
  }
}
