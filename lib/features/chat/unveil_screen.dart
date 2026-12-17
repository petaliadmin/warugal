import 'package:flutter/widgets.dart';

import '../../core/painting/portrait_styles.dart';
import '../../core/router/navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../domain/conversation.dart';
import '../../state/app_scope.dart';
import '../../state/session.dart';
import 'conversation_screen.dart';

/// Photo floutée par choix : demander à voir celle du partenaire, ou lui
/// montrer la mienne. Seule la personne concernée décide.
class UnveilScreen extends StatefulWidget {
  const UnveilScreen({super.key});

  @override
  State<UnveilScreen> createState() => _UnveilScreenState();
}

class _UnveilScreenState extends State<UnveilScreen> {
  /// Parle de ma photo plutôt que de la sienne.
  bool? _mine;

  /// Échange demandé, sinon le premier dont la photo est floue.
  Conversation? _conversation(BuildContext context) {
    if (context.routeId != null) return currentConversation(context);
    final items = context.app.conversations.items;
    return items.where((c) => c.partner.photoBlurred).firstOrNull ??
        items.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final conversation = _conversation(context);
    if (conversation == null) {
      return DetailPage(
        title: s.tabMessages,
        body: [AppLabel.muted(s.noConversation)],
      );
    }
    final id = conversation.id;
    final partner = conversation.partner;
    final name = partner.firstName;
    final iAmBlurred = app.session.isOn(PrivacySetting.blurPhoto);
    final mine =
        _mine ??
        (iAmBlurred &&
            (!partner.photoBlurred || conversation.partnerAsksPhoto));

    final keepTalking = _button(s.keepTalking, context.back);
    final Widget main;
    final List<Widget> others;
    final String title, text;
    if (mine) {
      final shown = conversation.myPhotoShown;
      Future<void> show(bool value) async =>
          app.check(await app.conversations.setMyPhotoShown(id, value));
      title = shown ? s.mineShownTitle(name) : s.showMineTitle(name);
      text = s.showMineBody;
      main = shown ? keepTalking : _button(s.showMine, () => show(true));
      others = [
        shown
            ? _link(s.blurAgain, () => show(false))
            : _link(s.notNow, context.back),
      ];
    } else if (!conversation.partnerPhotoHidden) {
      title = s.photoShownTitle(name);
      text = s.photoShownBody;
      main = keepTalking;
      others = [
        if (iAmBlurred && !conversation.myPhotoShown)
          _link(s.showMine, () => setState(() => _mine = true)),
      ];
    } else if (conversation.photoRequested) {
      title = s.photoAskedTitle;
      text = s.photoAskedBody(name);
      main = keepTalking;
      others = const [];
    } else {
      title = s.askPhotoTitle(name);
      text = s.askPhotoBody;
      main = _button(
        s.askPhoto,
        () async => app.check(await app.conversations.requestPhoto(id)),
      );
      others = [_link(s.notNow, context.back)];
    }

    final hidden = mine
        ? !conversation.myPhotoShown
        : conversation.partnerPhotoHidden;
    return HeroPage(
      image: (height) => Portrait(
        key: ValueKey(mine),
        mine ? app.session.portrait.style : partner.portrait.style,
        label: mine
            ? s.yourPhoto
            : hidden
            ? s.blurredPhotoOf(name)
            : s.photoOf(name),
        height: height,
        blur: hidden ? 18 : 0,
        zoom: 1.12,
        transition: const Duration(milliseconds: 1600),
        curve: Curves.easeOut,
      ),
      imageHeight: 470,
      imageGap: 28,
      showBack: true,
      title: title,
      text: text,
      textSize: 18,
      textGap: 12,
      actions: [main, ...others],
    );
  }

  static Widget _button(String text, VoidCallback onTap) => PrimaryButton(
    text,
    height: 64,
    background: AppColors.saffron,
    foreground: AppColors.indigo,
    onTap: onTap,
  );

  static Widget _link(String text, VoidCallback onTap) =>
      TextAction(text, color: AppColors.thread, onTap: onTap);
}
