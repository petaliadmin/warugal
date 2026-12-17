import 'package:flutter/widgets.dart';

import '../../core/painting/figures.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/router/navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../state/app_scope.dart';
import 'conversation_screen.dart';

/// Les deux photos deviennent nettes ensemble, par accord mutuel.
class UnveilScreen extends StatelessWidget {
  const UnveilScreen({super.key});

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
    final revealed = conversation.photosRevealed;
    final partner = conversation.partner;
    void toggle() =>
        context.app.conversations.setPhotosRevealed(conversation.id, !revealed);
    Widget half(PortraitStyle style, String label, double height) => Expanded(
      child: Portrait(
        style,
        label: label,
        height: height,
        focusY: 0.5,
        blur: revealed ? 0 : 18,
        zoom: 1.12,
        transition: const Duration(milliseconds: 1600),
        curve: Curves.easeOut,
      ),
    );
    return HeroPage(
      image: (height) => Row(
        children: [
          half(context.app.session.portrait.style, s.yourPhoto, height),
          half(partner.portrait.style, s.photoOf(partner.firstName), height),
        ],
      ),
      imageHeight: 470,
      imageGap: 28,
      showBack: true,
      title: revealed ? s.unveiledTitle : s.unveilTitle,
      text: revealed ? s.unveiledBody : s.unveilBody(partner.firstName),
      textSize: 18,
      textGap: 12,
      actions: revealed
          ? [
              PrimaryButton(
                s.keepTalking,
                height: 64,
                background: AppColors.saffron,
                foreground: AppColors.indigo,
                onTap: context.back,
              ),
              TextAction(s.blurAgain, color: AppColors.thread, onTap: toggle),
            ]
          : [
              PrimaryButton(
                s.showFaces,
                height: 64,
                background: AppColors.saffron,
                foreground: AppColors.indigo,
                onTap: toggle,
              ),
              TextAction(
                s.notNow,
                color: AppColors.thread,
                onTap: context.back,
              ),
            ],
    );
  }
}
