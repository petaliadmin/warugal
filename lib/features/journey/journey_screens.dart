import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/weaving.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../domain/journey.dart';
import '../../state/app_scope.dart';
import '../chat/conversation_screen.dart';

/// Le pagne du couple : une bande tissée par étape franchie.
class JourneyScreen extends StatelessWidget {
  const JourneyScreen({super.key});

  /// Avec l'API, les fiançailles attendent l'accord des deux.
  static Future<void> _setDate(BuildContext context, String id) async {
    final app = context.app;
    if (app.connected) {
      final failure = await app.conversations.advance(id, JourneyStage.engaged);
      if (!app.check(failure) || !context.mounted) return;
      if (app.conversations.byId(id)?.stage != JourneyStage.engaged) return;
    }
    context.push(Routes.engaged, arguments: id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final conversation = currentConversation(context);
    if (conversation == null) return const _NoJourney();
    final id = conversation.id;
    final name = conversation.partner.firstName;
    final reached = conversation.stage.index;
    final talking = conversation.stage == JourneyStage.exchange;
    final complete = conversation.stage == JourneyStage.engaged;

    String status(JourneyStage stage) => switch (stage.index - reached) {
      < 0 => s.done,
      0 => complete ? s.done : s.current,
      1 => s.upNext,
      _ => '',
    };
    Widget step(
      JourneyStage stage,
      WarugalIconData icon,
      String title,
      String note,
    ) => _Step(
      icon: icon,
      title: title,
      note: note,
      status: status(stage),
      dimmed: stage.index > reached + 1,
    );

    final steps = [
      step(
        JourneyStage.engaged,
        WarugalIcons.engagement,
        s.stageEngaged,
        s.stageEngagedNote,
      ),
      Tappable(
        onTap: talking
            ? () => context.push(Routes.checkpoint, arguments: id)
            : null,
        child: step(
          JourneyStage.exchange,
          WarugalIcons.exchange,
          s.stageExchange,
          talking
              ? s.stageExchangeNote(conversation.daysLeft)
              : s.stageExchangeDone,
        ),
      ),
      step(
        JourneyStage.interest,
        WarugalIcons.interest,
        s.stageInterest,
        s.stageInterestNote,
      ),
    ];

    return DetailPage(
      title: s.journeyTitle(conversation.partner.firstName),
      body: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JourneyCloth(
              woven: reached + 1,
              label: s.journeyImage(reached + 1),
            ),
            const SizedBox(width: 20),
            Expanded(child: Column(children: steps)),
          ],
        ),
      ],
      footer: [
        if (conversation.iAgreed)
          AppLabel.muted(s.waitingAgreement(name), align: TextAlign.center)
        else ...[
          if (conversation.partnerAgreed)
            AppLabel(
              s.partnerAgreed(name),
              weight: FontWeight.w600,
              align: TextAlign.center,
            ),
          if (conversation.stage == JourneyStage.exchange)
            PrimaryButton(
              s.setDate,
              background: AppColors.kola,
              onTap: () => _setDate(context, id),
            ),
        ],
        if (conversation.stage != JourneyStage.engaged)
          TextAction(
            s.stopKindly,
            color: AppColors.kola,
            onTap: () => context.push(Routes.farewell, arguments: id),
          ),
      ],
    );
  }
}

class _NoJourney extends StatelessWidget {
  const _NoJourney();

  @override
  Widget build(BuildContext context) => DetailPage(
    title: context.s.tabMessages,
    body: [AppLabel.muted(context.s.noConversation)],
  );
}

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.title,
    required this.note,
    required this.status,
    required this.dimmed,
  });

  final WarugalIconData icon;
  final String title;
  final String note;
  final String status;

  /// Étape encore lointaine.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final color = dimmed ? AppColors.muted : AppColors.indigo;
    return Container(
      height: JourneyCloth.stepHeight,
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(icon, size: 28, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppLabel(
                    title,
                    size: 20,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AppLabel(status, size: 15, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Flexible(child: AppLabel(note, color: color)),
        ],
      ),
    );
  }
}

/// Point d'étape à 30 jours : chacun dit où il en est.
class CheckpointScreen extends StatelessWidget {
  const CheckpointScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final conversation = currentConversation(context);
    if (conversation == null) return const _NoJourney();
    final id = conversation.id;
    return DetailPage(
      background: AppColors.saffron,
      title: s.checkpointTitle,
      bleedFooter: const Padding(
        padding: EdgeInsets.only(top: 12),
        child: WovenCloth(height: 195, delay: 0.3),
      ),
      body: [
        AppLabel(s.checkpointBody(conversation.partner.firstName)),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            children: spaced(12, [
              ChoiceTile(
                s.setDate,
                icon: WarugalIcons.engagement,
                background: AppColors.white,
                onTap: () => JourneyScreen._setDate(context, id),
              ),
              if (!conversation.extended)
                ChoiceTile(
                  s.fifteenMore,
                  detail: s.onlyOnce,
                  icon: WarugalIcons.appointment,
                  order: 1,
                  background: AppColors.white,
                  onTap: () async {
                    final app = context.app;
                    final failure = await app.conversations.extend(id);
                    if (app.check(failure) && context.mounted) {
                      context.backTo(Routes.conversation, arguments: id);
                    }
                  },
                ),
              ChoiceTile(
                s.weStop,
                detail: s.weTellThem,
                icon: WarugalIcons.exchange,
                order: 2,
                background: AppColors.white,
                onTap: () => context.push(Routes.farewell, arguments: id),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}
