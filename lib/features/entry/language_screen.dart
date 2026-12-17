import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/logo.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../domain/localized.dart';
import '../../state/app_scope.dart';
import '../catalogue_screen.dart';

/// Choix de la langue, au premier lancement ou depuis l'onglet « Moi ».
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  void _choose(BuildContext context, AppLanguage language) {
    context.app.session.setLanguage(language);
    Navigator.of(context).canPop()
        ? Navigator.of(context).pop()
        : context.push(Routes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPage(
      child: FillColumn(
        padding: const EdgeInsets.fromLTRB(24, 72, 24, 28),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            // En développement, un appui long ouvre la liste des écrans.
            child: GestureDetector(
              onLongPress: kDebugMode ? () => openCatalogue(context) : null,
              child: const WarugalMark(
                width: 70,
                height: 64,
                colors: logoOnLight,
              ),
            ),
          ),
          const SizedBox(height: 28),
          Headline(s.chooseLanguage),
          const SizedBox(height: 6),
          AppLabel.muted(s.chooseLanguageOther, size: 19),
          const SizedBox(height: 28),
          ...spaced(12, [
            for (final language in AppLanguage.values)
              ChoiceTile(
                language.label,
                order: language.index,
                onTap: () => _choose(context, language),
              ),
          ]),
          const Spacer(),
          const SizedBox(height: 16),
          Row(
            children: [
              const AppIcon(WarugalIcons.listen, size: 28),
              const SizedBox(width: 12),
              Expanded(child: AppLabel.muted(s.readAloud)),
            ],
          ),
        ],
      ),
    );
  }
}
