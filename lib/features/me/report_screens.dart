import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../data/repositories.dart';
import '../../state/app_scope.dart';

/// Signalement discret : la personne signalée n'est pas avertie.
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final other = context.app.session.gender.other;
    final id = context.routeId;
    final app = context.app;
    Future<void> send(ReportReason reason) async {
      if (app.connected) {
        final person = app.profile(id);
        final failure = await app.conversations.report(person.id, reason);
        if (!app.check(failure)) return;
        unawaited(app.conversations.refresh());
        unawaited(app.reloadProposals());
      }
      if (context.mounted) context.replace(Routes.reported, arguments: id);
    }

    return DetailPage(
      title: s.reportTitle,
      body: [
        Row(
          children: [
            const AppIcon(WarugalIcons.privacy, size: 28),
            const SizedBox(width: 12),
            Expanded(child: AppLabel(s.reportPrivate(other))),
          ],
        ),
        ChoiceTile(
          s.reportMoney(other),
          icon: WarugalIcons.documents,
          onTap: () => send(ReportReason.money),
        ),
        ChoiceTile(
          s.reportWords(other),
          icon: WarugalIcons.exchange,
          order: 1,
          onTap: () => send(ReportReason.words),
        ),
        ChoiceTile(
          s.reportFake,
          icon: WarugalIcons.verifiedId,
          order: 2,
          onTap: () => send(ReportReason.fake),
        ),
        ChoiceTile(
          s.reportPressure,
          detail: s.reportPressureNote(other),
          icon: WarugalIcons.families,
          order: 3,
          onTap: () => send(ReportReason.pressure),
        ),
      ],
      footer: [
        PrimaryButton(
          s.explainByVoice,
          icon: WarugalIcons.mic,
          onTap: app.connected
              ? () => context.push(Routes.reportVoice, arguments: id)
              : () => send(ReportReason.words),
        ),
        if (app.conversations.byId(id ?? '') != null || !app.connected)
          TextAction(
            s.stopWithoutReport,
            onTap: () => context.push(Routes.farewell, arguments: id),
          ),
      ],
    );
  }
}

class ReportedScreen extends StatelessWidget {
  const ReportedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final scale = heroScale(context);
    return AppPage(
      background: AppColors.indigo,
      dark: true,
      child: FillColumn(
        padding: EdgeInsets.fromLTRB(24, 120 * scale, 24, 28),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: PopIn(
              child: AppIcon(
                WarugalIcons.privacy,
                size: 96,
                color: AppColors.saffron,
                accent: AppColors.kolaLight,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Headline(s.reportedTitle, size: 42, color: AppColors.thread),
          const SizedBox(height: 18),
          AppLabel(s.reportedBody, size: 19, color: AppColors.thread),
          const SizedBox(height: 18),
          AppLabel(s.reportedDanger, size: 19, color: AppColors.thread),
          const Spacer(),
          const SizedBox(height: 18),
          PrimaryButton(
            s.backToMessages,
            background: AppColors.saffron,
            foreground: AppColors.indigo,
            onTap: () => context.goHome(Routes.messages),
          ),
          // Avec l'API, signaler a déjà fermé l'échange.
          if (!context.app.connected) ...[
            const SizedBox(height: 4),
            TextAction(
              s.stopTalking,
              color: AppColors.thread,
              onTap: () =>
                  context.push(Routes.farewell, arguments: context.routeId),
            ),
          ],
        ],
      ),
    );
  }
}
