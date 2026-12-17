import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/scenes.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../state/app_scope.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return HeroPage(
      image: (height) => SlideUp(
        seconds: 0.6,
        child: Illustration(
          const FamiliesScene(),
          label: s.familiesImage,
          height: height,
          alignment: Alignment.bottomCenter,
        ),
      ),
      imageHeight: 420,
      title: s.welcomeTitle,
      titleSize: 38,
      text: s.welcomeBody,
      textGap: 12,
      actions: [
        PrimaryButton(
          s.start,
          background: AppColors.saffron,
          foreground: AppColors.indigo,
          onTap: () => context.push(Routes.phone),
        ),
        TextAction(
          s.haveAccount,
          color: AppColors.thread,
          onTap: () => context.push(Routes.phone),
        ),
      ],
    );
  }
}
