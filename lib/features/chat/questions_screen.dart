import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../state/app_scope.dart';
import 'conversation_screen.dart';

/// Questions prêtes à envoyer, par thème.
class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({super.key});

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  int _topic = 0;

  static const _icons = [
    WarugalIcons.place,
    WarugalIcons.families,
    WarugalIcons.mosque,
    WarugalIcons.documents,
  ];

  void _send(String question) {
    final id = currentConversation(context)?.id;
    if (id == null) return;
    unawaited(context.app.conversations.sendText(id, question));
    context.backTo(Routes.conversation, arguments: id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final topics = s.topics;
    Widget topic(int i) {
      final selected = i == _topic;
      return Expanded(
        child: Tappable(
          onTap: () => setState(() => _topic = i),
          selected: selected,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.indigo : AppColors.thread,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                AppIcon(
                  _icons[i],
                  size: 26,
                  color: selected ? AppColors.white : AppColors.indigo,
                  accent: AppColors.kolaLight,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppLabel(
                    topics[i].$1,
                    weight: FontWeight.w700,
                    color: selected ? AppColors.white : AppColors.indigo,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return DetailPage(
      title: s.questionsTitle,
      body: [
        Column(
          children: [
            Row(children: [topic(0), const SizedBox(width: 8), topic(1)]),
            const SizedBox(height: 8),
            Row(children: [topic(2), const SizedBox(width: 8), topic(3)]),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            key: ValueKey(_topic),
            children: spaced(10, [
              for (final (i, question) in topics[_topic].$2.indexed)
                SlideUp(
                  delay: i * 0.06,
                  child: Tappable(
                    onTap: () => _send(question),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 64),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.thread,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: AppLabel(
                              question,
                              size: 18,
                              weight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const AppIcon(
                            WarugalIcons.send,
                            size: 22,
                            color: AppColors.kola,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ],
      footer: [AppLabel.muted(s.tapQuestion)],
    );
  }
}
