import 'package:flutter/widgets.dart';

import '../core/painting/app_icon.dart';
import '../core/router/routes.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_label.dart';
import '../core/widgets/pages.dart';
import '../core/widgets/tappable.dart';
import '../state/app_scope.dart';
import 'chat/messages_tab.dart';
import 'me/me_tab.dart';
import 'meet/meet_tab.dart';

/// Les trois onglets de l'application.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    this.initialTab = Routes.meet,
    this.doneForToday = false,
  });

  final String initialTab;

  /// Montre la fin de journée dans l'onglet « Rencontrer ».
  final bool doneForToday;

  static const tabs = [Routes.meet, Routes.messages, Routes.me];

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index = HomeShell.tabs.indexOf(widget.initialTab);

  static const _backgrounds = [
    AppColors.thread,
    AppColors.white,
    AppColors.thread,
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final items = [
      (WarugalIcons.proposals, s.tabMeet),
      (WarugalIcons.exchange, s.tabMessages),
      (WarugalIcons.me, s.tabMe),
    ];
    return AppPage(
      background: _backgrounds[_index],
      dark: _index == 2,
      child: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _index,
              sizing: StackFit.expand,
              children: [
                MeetTab(forceDone: widget.doneForToday),
                const MessagesTab(),
                const MeTab(),
              ],
            ),
          ),
          _TabBar(
            items: items,
            index: _index,
            onChanged: (index) => setState(() => _index = index),
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.items,
    required this.index,
    required this.onChanged,
  });

  final List<(WarugalIconData, String)> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 80 + MediaQuery.paddingOf(context).bottom,
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (icon, label)) in items.indexed)
          Expanded(
            child: Tappable(
              onTap: () => onChanged(i),
              selected: i == index,
              focusRadius: 0,
              child: ColoredBox(
                color: i == index ? AppColors.saffron : AppColors.white,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(
                        icon,
                        size: 28,
                        color: i == index ? AppColors.indigo : AppColors.muted,
                      ),
                      const SizedBox(height: 4),
                      AppLabel(
                        label,
                        size: 14,
                        weight: i == index ? FontWeight.w700 : FontWeight.w500,
                        color: i == index ? AppColors.indigo : AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
