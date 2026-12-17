import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/figures.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/toggle_tile.dart';
import '../../domain/conversation.dart';
import '../../domain/localized.dart';
import '../../state/app_scope.dart';
import '../../state/session.dart';
import '../chat/conversation_screen.dart';
import '../chat/message_bubble.dart';

class SafetyScreen extends StatefulWidget {
  const SafetyScreen({super.key});

  @override
  State<SafetyScreen> createState() => _SafetyScreenState();
}

class _SafetyScreenState extends State<SafetyScreen> {
  /// Effacer un compte est définitif : il faut toucher deux fois.
  bool _confirming = false;

  Future<void> _delete() async {
    if (!_confirming) return setState(() => _confirming = true);
    final app = context.app;
    if (!app.check(await app.deleteAccount())) return;
    if (mounted) context.goHome(Routes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final session = context.app.session;
    final texts = {
      PrivacySetting.blurPhoto: (s.blurPhoto, s.blurPhotoNote),
      PrivacySetting.discreetAlerts: (s.discreet, s.discreetNote),
      PrivacySetting.hidePresence: (s.hidePresence, s.hidePresenceNote),
      PrivacySetting.pause: (s.pause, s.pauseNote),
    };
    return DetailPage(
      title: s.mySafety,
      body: [
        for (final MapEntry(key: setting, value: (title, detail))
            in texts.entries)
          ToggleTile(
            title: title,
            detail: detail,
            value: session.isOn(setting),
            onChanged: () => context.app.togglePrivacy(setting),
          ),
      ],
      footer: [
        TextAction(
          _confirming ? s.confirmDelete : s.deleteAccount,
          color: AppColors.kola,
          onTap: _delete,
        ),
      ],
    );
  }
}

/// Ce que le wali peut et ne peut pas faire.
class MyWaliScreen extends StatelessWidget {
  const MyWaliScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final session = context.app.session;
    Widget rule(String text, {required bool allowed}) => Row(
      children: [
        AppIcon(
          allowed ? WarugalIcons.check : WarugalIcons.close,
          size: 28,
          color: allowed ? AppColors.thioup : AppColors.kola,
        ),
        const SizedBox(width: 14),
        Expanded(child: AppLabel(text)),
      ],
    );
    return DetailPage(
      title: s.waliWithYou,
      body: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Portrait(
            Portraits.moussa,
            label: s.waliName,
            height: 210,
            focusY: 0.4,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: spaced(14, [
              rule(s.waliReadsRule, allowed: true),
              rule(s.waliAdviceRule, allowed: true),
              rule(s.waliReportsRule, allowed: false),
              rule(s.waliWriteRule, allowed: false),
            ]),
          ),
        ),
        ToggleTile(
          title: s.waliCanRead,
          detail: s.waliCanReadNote,
          value: session.waliCanRead,
          onChanged: session.toggleWaliReading,
        ),
      ],
      footer: [
        TextAction(
          s.seeWaliScreen,
          color: AppColors.thioup,
          onTap: () => context.push(Routes.waliSpace),
        ),
        TextAction(
          s.removeWali,
          color: AppColors.kola,
          onTap: () {
            session.setHasWali(false);
            context.goHome(Routes.me);
          },
        ),
      ],
    );
  }
}

/// Ce que voit le wali sur son propre téléphone.
class WaliSpaceScreen extends StatelessWidget {
  const WaliSpaceScreen({super.key});

  static const _excerpt = [
    Message(
      id: 0,
      fromMe: false,
      text: Localized(
        fr: 'Où aimeriez-vous vivre après le mariage\u00a0?',
        en: 'Where would you like to live after the wedding?',
      ),
    ),
    Message(
      id: 1,
      fromMe: true,
      text: Localized(
        fr: 'Près de ma mère, les premières années.',
        en: 'Near my mother, for the first few years.',
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final me = app.session;
    final partner = app.profile(currentConversation(context)?.id);
    return AppPage(
      background: AppColors.thread,
      dark: true,
      child: FillColumn(
        safeTop: false,
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Container(
            color: AppColors.indigo,
            padding: EdgeInsets.fromLTRB(
              24,
              28 + MediaQuery.paddingOf(context).top,
              24,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Headline(
                  s.trustsYou(me.firstName),
                  size: 32,
                  color: AppColors.white,
                ),
                const SizedBox(height: 8),
                AppLabel(
                  s.talkingSince(partner.firstName, me.gender),
                  color: AppColors.white,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final message in _excerpt) ...[
                    MessageBubble(message: message),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  AppLabel(
                    s.yourOpinion(me.firstName),
                    size: 19,
                    weight: FontWeight.w700,
                  ),
                  const SizedBox(height: 12),
                  ...spaced(12, [
                    for (final (i, (icon, text)) in [
                      (WarugalIcons.check, s.inspiresTrust(partner.gender)),
                      (WarugalIcons.help, s.askMore(partner.gender)),
                      (WarugalIcons.exchange, s.letsTalk),
                    ].indexed)
                      ChoiceTile(
                        text,
                        icon: icon,
                        order: i,
                        background: AppColors.white,
                        onTap: context.back,
                      ),
                  ]),
                  const Spacer(),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    s.leaveVoice(me.firstName),
                    icon: WarugalIcons.mic,
                    background: AppColors.kola,
                    onTap: context.back,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
