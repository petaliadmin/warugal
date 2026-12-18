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
import '../me/my_photo_screen.dart';

/// Choix de la visibilité de sa photo : visible, sauf si l'on préfère le flou.
class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key});

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  bool _busy = false;

  /// Avec l'API, l'inscription se termine ici : le contrôle d'identité et le
  /// wali n'existent pas encore côté serveur.
  Future<void> _next() async {
    final app = context.app;
    if (!app.connected) return context.push(Routes.identity);
    setState(() => _busy = true);
    final failure = await app.completeSignUp();
    if (!mounted) return;
    setState(() => _busy = false);
    if (app.check(failure)) context.goHome(Routes.meet);
  }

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
            session.look,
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
        const SizedBox(height: 12),
        const PhotoActions(),
      ],
      actions: [PrimaryButton(s.keepPhoto, busy: _busy, onTap: _next)],
    );
  }
}
