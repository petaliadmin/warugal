import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/painting/figures.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/big_field.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/tappable.dart';
import '../../domain/profile.dart';
import '../../state/app_scope.dart';

class GenderScreen extends StatelessWidget {
  const GenderScreen({super.key});

  Future<void> _choose(BuildContext context, Gender gender) async {
    await context.app.chooseGender(gender);
    if (context.mounted) context.push(Routes.name);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget card(
      Gender gender,
      PortraitStyle style,
      String text,
      double delay,
    ) => Expanded(
      child: SlideUp(
        delay: delay,
        seconds: 0.45,
        child: Tappable(
          onTap: () => _choose(context, gender),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ColoredBox(
              color: AppColors.thread,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Portrait(style, height: 230, focusY: 0.4),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: AppLabel(text, size: 20, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return QuestionPage(
      step: 3,
      title: s.youAre,
      body: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            card(Gender.woman, Portraits.awa, s.aWoman, 0.1),
            const SizedBox(width: 12),
            card(Gender.man, Portraits.ibrahima, s.aMan, 0.18),
          ],
        ),
        const SizedBox(height: 12),
        AppLabel.muted(s.adultsOnly),
      ],
    );
  }
}

class NameScreen extends StatefulWidget {
  const NameScreen({super.key});

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  String? _error;

  void _next() {
    final app = context.app;
    if (app.connected && !app.session.hasFirstName) {
      return setState(() => _error = context.s.firstNameNeeded);
    }
    context.push(Routes.status);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final session = context.app.session;
    Widget stepButton(
      WarugalIconData icon,
      String label,
      int by,
      Color color,
    ) => IconAction(
      icon,
      label: label,
      size: 64,
      iconSize: 28,
      background: color,
      onTap: () => session.changeAge(by),
    );
    return QuestionPage(
      step: 4,
      title: s.nameTitle,
      body: [
        BigField(
          label: s.firstName,
          hint: session.gender == Gender.woman ? 'Awa' : 'Ibrahima',
          autofillHints: const [AutofillHints.givenName],
          capitalization: TextCapitalization.words,
          formatters: [LengthLimitingTextInputFormatter(24)],
          error: _error,
          onChanged: (text) {
            _error = null;
            session.setFirstName(text);
          },
        ),
        const SizedBox(height: 24),
        AppLabel(s.age, weight: FontWeight.w600),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.thread,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              stepButton(
                WarugalIcons.minus,
                s.oneYearLess,
                -1,
                AppColors.white,
              ),
              AppLabel(
                '${session.age}',
                size: 48,
                weight: FontWeight.w700,
                height: 1,
                liveRegion: true,
              ),
              stepButton(
                WarugalIcons.plus,
                s.oneYearMore,
                1,
                AppColors.saffron,
              ),
            ],
          ),
        ),
      ],
      actions: [PrimaryButton(s.next, onTap: _next)],
    );
  }
}

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget choice(MaritalStatus status, WarugalIconData icon, String text) =>
        ChoiceTile(
          text,
          icon: icon,
          order: status.index,
          detail: status == MaritalStatus.married ? s.statusMarriedNote : null,
          onTap: () {
            context.app.session.setStatus(status);
            context.push(Routes.delay);
          },
        );
    return QuestionPage(
      step: 5,
      title: s.statusTitle,
      subtitle: s.statusBody,
      body: spaced(12, [
        choice(MaritalStatus.never, WarugalIcons.me, s.statusNever),
        choice(
          MaritalStatus.divorced,
          WarugalIcons.documents,
          s.statusDivorced,
        ),
        choice(MaritalStatus.widowed, WarugalIcons.families, s.statusWidowed),
        choice(MaritalStatus.married, WarugalIcons.engagement, s.statusMarried),
      ]),
    );
  }
}

class DelayScreen extends StatelessWidget {
  const DelayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget choice(MarriageDelay delay, WarugalIconData icon, String text) =>
        ChoiceTile(
          text,
          icon: icon,
          order: delay.index,
          onTap: () {
            context.app.session.setDelay(delay);
            // La voix n'est pas encore envoyée au serveur.
            context.push(
              context.app.connected ? Routes.photo : Routes.voiceIntro,
            );
          },
        );
    return QuestionPage(
      step: 6,
      title: s.delayTitle,
      body: spaced(12, [
        choice(MarriageDelay.asap, WarugalIcons.engagement, s.delayAsap),
        choice(MarriageDelay.withinYear, WarugalIcons.appointment, s.delayYear),
        choice(
          MarriageDelay.oneOrTwoYears,
          WarugalIcons.journey,
          s.delayTwoYears,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            children: [
              const AppIcon(WarugalIcons.compatibility, size: 28),
              const SizedBox(width: 12),
              Expanded(child: AppLabel.muted(s.delayNote)),
            ],
          ),
        ),
      ]),
    );
  }
}
