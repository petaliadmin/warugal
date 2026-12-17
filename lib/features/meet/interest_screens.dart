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
class InterestSentScreen extends StatefulWidget {
  const InterestSentScreen({super.key});

  @override
  State<InterestSentScreen> createState() => _InterestSentScreenState();
}

class _InterestSentScreenState extends State<InterestSentScreen> {
  bool _busy = false;

  /// L'intérêt ne part qu'ici : annuler avant n'avertit personne.
  Future<void> _send(String id) async {
    final app = context.app;
    setState(() => _busy = true);
    final (:failure, :matched) = await app.proposals.sendInterest(id);
    if (matched) await app.conversations.refresh();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!app.check(failure)) return;
    context.goHome(Routes.meet);
    if (matched) context.push(Routes.bothSaidYes, arguments: id);
  }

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
          busy: _busy,
          onTap: () => _send(profile.id),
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
    if (context.app.connected) return const _News();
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

/// Nouveautés réelles : messages non lus et demandes de photo.
class _News extends StatelessWidget {
  const _News();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final items = app.conversations.items;
    final tiles = [
      for (final c in items) ...[
        if (c.partnerAsksPhoto)
          (c, s.asksPhoto(c.partner.firstName), Routes.unveil),
        if (c.unread) (c, s.newMessage, Routes.conversation),
      ],
    ];
    return DetailPage(
      title: s.newsTitle,
      body: [
        if (tiles.isEmpty) AppLabel.muted(s.noNews),
        for (final (i, (c, detail, route)) in tiles.indexed)
          NewsTile(
            leading: Avatar(
              c.partner.portrait.style,
              blur: c.partnerPhotoHidden ? 4 : 0,
            ),
            title: c.partner.firstName,
            detail: detail,
            time: c.lastActivity.of(app.session.language),
            order: i,
            highlighted: true,
            onTap: () => context.push(route, arguments: c.id),
          ),
      ],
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
