import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/scenes.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../state/app_scope.dart';

/// Vérification d'identité. Simulée : aucune photo n'est prise ni envoyée.
class IdentityScreen extends StatelessWidget {
  const IdentityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget step(WarugalIconData icon, String title, String detail) => Row(
      children: [
        AppIcon(icon, size: 36),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppLabel(title, size: 19, weight: FontWeight.w700),
              AppLabel.muted(detail),
            ],
          ),
        ),
      ],
    );
    return _ImageTopPage(
      image: Illustration(
        const IdentityScene(),
        label: s.idImage,
        height: 290 * heroScale(context),
      ),
      gap: 28,
      bottom: 28,
      children: [
        Headline(s.idTitle),
        const SizedBox(height: 20),
        step(WarugalIcons.documents, s.idDocument, s.idDocumentNote),
        const SizedBox(height: 16),
        step(WarugalIcons.me, s.idFace, s.idFaceNote),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.thread,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const AppIcon(WarugalIcons.privacy, size: 28),
              const SizedBox(width: 12),
              Expanded(child: AppLabel(s.idErased)),
            ],
          ),
        ),
        const Spacer(),
        const SizedBox(height: 16),
        PrimaryButton(
          s.takePhoto,
          icon: WarugalIcons.verifiedId,
          onTap: () => context.goHome(Routes.meet),
        ),
      ],
    );
  }
}

class _ImageTopPage extends StatelessWidget {
  const _ImageTopPage({
    required this.image,
    required this.gap,
    required this.bottom,
    required this.children,
  });

  final Widget image;
  final double gap;
  final double bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppPage(
    child: Stack(
      children: [
        FillColumn(
          safeTop: false,
          padding: EdgeInsets.only(bottom: bottom),
          children: [
            image,
            SizedBox(height: gap),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
        const FloatingBack(),
      ],
    ),
  );
}
