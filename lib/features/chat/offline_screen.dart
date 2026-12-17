import 'package:flutter/widgets.dart';

import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../domain/conversation.dart';
import '../../domain/localized.dart';
import '../../state/app_scope.dart';
import 'conversation_screen.dart';
import 'message_bubble.dart';

/// Échange sans réseau, avec deux messages en attente d'envoi.
///
/// Écran de recette : dans l'app, la même bannière et les mêmes bulles
/// apparaissent dans la conversation quand le réseau manque.
class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});

  static const _messages = [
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
      pending: true,
      text: Localized(
        fr: 'Près de ma mère, les premières années.',
        en: 'Near my mother, for the first few years.',
      ),
    ),
    Message(id: 2, fromMe: true, pending: true, text: null, voiceSeconds: 9),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final conversation = currentConversation(context);
    if (conversation == null) {
      return DetailPage(
        title: s.tabMessages,
        body: [AppLabel.muted(s.noConversation)],
      );
    }
    return AppPage(
      background: AppColors.thread,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConversationHeader(conversation: conversation),
          const OfflineBanner(),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: _messages.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => MessageBubble(message: _messages[i]),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: PrimaryButton(
              s.backToMessages,
              onTap: () => context.goHome(Routes.messages),
            ),
          ),
        ],
      ),
    );
  }
}
