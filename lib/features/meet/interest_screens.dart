import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/painting/figures.dart';
import '../../core/painting/logo.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/painting/weaving.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/news_tile.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../state/app_scope.dart';

/// Intérêt envoyé : la moitié du pagne est tissée.
class InterestSentScreen extends StatelessWidget {
  const InterestSentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final profile = context.app.profile(context.routeId);
    return HeroPage(
      image: (height) =>
          HalfWovenCloth(height: height, label: s.halfClothImage),
      imageHeight: 390,
      imageGap: 34,
      title: s.interestTitle,
      text: s.interestBody(profile.firstName, profile.gender),
      actions: [
        PrimaryButton(
          s.next,
          background: AppColors.saffron,
          foreground: AppColors.indigo,
          onTap: () {
            context.app.proposals.next();
            context.goHome(Routes.meet);
          },
        ),
        TextAction(
          s.cancelInterest,
          color: AppColors.thread,
          onTap: context.back,
        ),
      ],
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final partner = context.app.conversations.items.firstOrNull?.partner;
    Widget icon(WarugalIconData data) =>
        SizedBox(width: 56, child: Center(child: AppIcon(data, size: 34)));
    return DetailPage(
      title: s.newsTitle,
      body: [
        if (partner != null)
          NewsTile(
            leading: Avatar(
              partner.portrait.style,
              blur: context.app.isPhotoHidden(partner) ? 4 : 0,
            ),
            title: s.saidYes(partner.firstName),
            detail: s.youCanTalk,
            time: s.hour(14),
            highlighted: true,
            onTap: () =>
                context.push(Routes.bothSaidYes, arguments: partner.id),
          ),
        if (context.app.session.hasWali)
          NewsTile(
            leading: const Avatar(Portraits.moussa),
            title: s.waliAccepted,
            detail: s.waliIsNow,
            time: s.hour(11),
            order: 1,
            onTap: () => context.push(Routes.myWali),
          ),
        NewsTile(
          leading: icon(WarugalIcons.proposals),
          title: s.threeNewProfiles,
          time: s.hour(9),
          order: 2,
          onTap: () => context.goHome(Routes.meet),
        ),
        NewsTile(
          leading: icon(WarugalIcons.verifiedId),
          title: s.verifiedId,
          detail: s.idErasedNews,
          time: s.yesterday,
          order: 3,
          onTap: () => context.goHome(Routes.me),
        ),
      ],
      footer: [AppLabel.muted(s.twoReminders, align: TextAlign.center)],
    );
  }
}

/// Accord mutuel : les deux bandes se croisent et forment le W.
class BothSaidYesScreen extends StatelessWidget {
  const BothSaidYesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final profile = context.app.profile(context.routeId);
    final scale = heroScale(context);
    return AppPage(
      background: AppColors.indigo,
      dark: true,
      child: FillColumn(
        safeTop: false,
        children: [
          SizedBox(height: 76 * scale),
          Center(
            child: WarugalMark(
              width: 236 * scale,
              height: 217 * scale,
              animated: true,
              delay: 0.1,
            ),
          ),
          SizedBox(height: 37 * scale),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SlideUp(
              delay: 1,
              seconds: 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Headline(
                    s.bothYes,
                    size: 40,
                    color: AppColors.thread,
                    align: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  AppLabel(
                    s.awaitsSalam(profile.firstName),
                    size: 19,
                    color: AppColors.thread,
                    align: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: PopIn(
              delay: 1.5,
              child: PrimaryButton(
                s.saySalam,
                icon: WarugalIcons.exchange,
                iconAccent: AppColors.kola,
                height: 68,
                background: AppColors.saffron,
                foreground: AppColors.indigo,
                onTap: () =>
                    context.replace(Routes.conversation, arguments: profile.id),
              ),
            ),
          ),
          const SizedBox(height: 37),
          WovenCloth(height: 195 * scale, delay: 0.9),
        ],
      ),
    );
  }
}
