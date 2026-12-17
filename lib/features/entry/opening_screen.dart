import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/logo.dart';
import '../../core/painting/weaving.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../state/app_scope.dart';

/// Ouverture : les deux bandes se croisent, le témoin tombe, le pagne se tisse.
class OpeningScreen extends StatefulWidget {
  const OpeningScreen({super.key, this.autoAdvance = true});

  /// Passe seul à la suite une fois l'animation finie.
  final bool autoAdvance;

  @override
  State<OpeningScreen> createState() => _OpeningScreenState();
}

class _OpeningScreenState extends State<OpeningScreen> {
  bool _left = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoAdvance) {
      Future<void>.delayed(const Duration(milliseconds: 3200), _enter);
    }
  }

  void _enter() {
    if (!mounted || _left) return;
    _left = true;
    context.replace(Routes.language);
  }

  @override
  Widget build(BuildContext context) {
    final scale = heroScale(context);
    return AppPage(
      background: AppColors.indigo,
      dark: true,
      child: Tappable(
        onTap: _enter,
        label: context.s.enterApp,
        child: Column(
          children: [
            SizedBox(height: 210 * scale),
            WarugalMark(
              width: 190 * scale,
              height: 175 * scale,
              animated: true,
            ),
            SizedBox(height: 34 * scale),
            const SlideUp(
              delay: 1.2,
              seconds: 0.6,
              child: Headline(
                'Warugal',
                size: 52,
                color: AppColors.thread,
                align: TextAlign.center,
              ),
            ),
            const Spacer(),
            WovenCloth(height: 195 * scale, delay: 0.9),
          ],
        ),
      ),
    );
  }
}
