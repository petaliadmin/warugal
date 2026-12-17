import 'package:flutter/widgets.dart';

import '../../core/l10n/strings.dart';
import '../../core/painting/app_icon.dart';
import '../../core/painting/figures.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/news_tile.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../domain/conversation.dart';
import '../../domain/localized.dart';
import '../../state/app_scope.dart';

class MessagesTab extends StatelessWidget {
  const MessagesTab({super.key});

  static String _summary(Strings s, AppLanguage language, Conversation c) {
    if (c.messages.isEmpty) return '';
    final last = c.messages.last;
    final text = last.isVoice
        ? s.voiceSummary(last.voiceSeconds!)
        : last.text?.of(language) ?? '';
    return last.fromMe ? s.youSaid(text) : text;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final language = app.session.language;
    final conversations = app.conversations.items;
    return FillColumn(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      children: spaced(14, [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Headline(s.tabMessages, size: 30),
          ),
        ),
        for (final (i, c) in conversations.indexed)
          NewsTile(
            leading: Avatar(
              c.partner.portrait.style,
              size: 64,
              blur: c.partnerPhotoHidden ? 4 : 0,
            ),
            title: c.partner.firstName,
            detail: _summary(s, language, c),
            time: c.lastActivity.of(language),
            highlighted: c.unread,
            order: i,
            onTap: () => context.push(Routes.conversation, arguments: c.id),
          ),
        if (app.session.hasWali)
          NewsTile(
            leading: const Avatar(Portraits.moussa, size: 64),
            title: s.waliYours,
            detail: conversations.isEmpty
                ? null
                : s.waliOpinion(
                    conversations.first.partner.firstName,
                    conversations.first.partner.gender,
                  ),
            time: s.tuesday,
            order: conversations.length,
            onTap: () => context.push(Routes.myWali),
          ),
        if (conversations.length != 1)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const AppIcon(WarugalIcons.exchange, size: 36),
                const SizedBox(width: 14),
                Expanded(
                  child: AppLabel.muted(
                    conversations.isEmpty ? s.noConversation : s.twoPeople,
                  ),
                ),
              ],
            ),
          ),
      ]),
    );
  }
}
