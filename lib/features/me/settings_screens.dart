import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_tile.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/toggle_tile.dart';
import '../../state/app_scope.dart';
import '../../state/session.dart';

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
        ChoiceTile(
          s.seekingTitle,
          icon: WarugalIcons.interest,
          detail: s.seekingNote(session.seeking.minAge, session.seeking.maxAge),
          onTap: () => context.push(Routes.seeking),
        ),
        if (context.app.connected)
          ChoiceTile(
            s.changePhone,
            icon: WarugalIcons.phone,
            detail: s.changePhoneNote,
            onTap: () => context.push(Routes.changePhone),
          ),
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
