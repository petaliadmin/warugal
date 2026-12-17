import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/figures.dart';
import '../../core/painting/scenes.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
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
          onTap: () => context.push(Routes.inviteWali),
        ),
      ],
    );
  }
}

/// Inviter un proche à suivre les échanges, si le membre le souhaite.
class InviteWaliScreen extends StatelessWidget {
  const InviteWaliScreen({super.key});

  void _finish(BuildContext context, {required bool withWali}) {
    context.app.session.setHasWali(withWali);
    context.goHome(Routes.meet);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return _ImageTopPage(
      image: Portrait(
        Portraits.moussa,
        label: s.relativeImage,
        height: 300 * heroScale(context),
        focusY: 0.38,
      ),
      gap: 26,
      bottom: 20,
      children: [
        Headline(s.waliTitle),
        const SizedBox(height: 10),
        AppLabel.muted(s.waliBody),
        const Spacer(),
        const SizedBox(height: 16),
        ChoiceTile(
          s.inviteWhatsApp,
          icon: WarugalIcons.exchange,
          onTap: () => _finish(context, withWali: true),
        ),
        const SizedBox(height: 10),
        ChoiceTile(
          s.inviteSms,
          icon: WarugalIcons.phone,
          order: 1,
          onTap: () => _finish(context, withWali: true),
        ),
        const SizedBox(height: 10),
        TextAction(s.later, onTap: () => _finish(context, withWali: false)),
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
