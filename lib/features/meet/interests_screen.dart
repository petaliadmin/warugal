import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/tappable.dart';
import '../../domain/interest.dart';
import '../../domain/profile.dart';
import '../../state/app_scope.dart';

/// Répond oui à un intérêt reçu. S'il ouvre l'échange, on le fête.
///
/// Le navigateur est pris avant l'attente : la carte qui a lancé la réponse
/// quitte la liste dès qu'elle est acceptée.
Future<void> acceptInterest(BuildContext context, Profile profile) async {
  final app = context.app;
  final navigator = Navigator.of(context);
  final (:failure, :matched) = await app.interests.accept(profile.id);
  if (matched) await app.conversations.refresh();
  if (!app.check(failure) || !navigator.mounted) return;
  if (matched) navigator.pushNamed(Routes.bothSaidYes, arguments: profile.id);
}

/// Intérêts reçus et envoyés.
class InterestsScreen extends StatefulWidget {
  const InterestsScreen({super.key});

  @override
  State<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends State<InterestsScreen> {
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    // Les listes ont pu changer depuis le dernier passage.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.app.reloadInterests());
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final interests = context.app.interests;
    final items = _sent ? interests.sent : interests.received;
    return DetailPage(
      title: s.interestsTitle,
      body: [
        _Tabs(
          sent: _sent,
          received: interests.received.length,
          onChanged: (sent) => setState(() => _sent = sent),
        ),
        if (items.isEmpty)
          AppLabel.muted(_sent ? s.noSent : s.noReceived)
        else
          for (final (i, item) in items.indexed)
            _InterestCard(
              key: ValueKey('${_sent ? 'envoye' : 'recu'}-${item.profile.id}'),
              item: item,
              sent: _sent,
              order: i,
            ),
      ],
    );
  }
}

/// Deux onglets : reçus (avec leur nombre) et envoyés.
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.sent,
    required this.received,
    required this.onChanged,
  });

  final bool sent;
  final int received;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget tab(String text, {required bool forSent}) {
      final selected = sent == forSent;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: Tappable(
            onTap: () => onChanged(forSent),
            focusRadius: 8,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.indigo : AppColors.thread,
                borderRadius: BorderRadius.circular(8),
              ),
              child: AppLabel(
                text,
                size: 16,
                weight: FontWeight.w700,
                align: TextAlign.center,
                color: selected ? AppColors.white : AppColors.indigo,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(
          received == 0
              ? s.interestsReceived
              : '${s.interestsReceived} · $received',
          forSent: false,
        ),
        const SizedBox(width: 8),
        tab(s.interestsSent, forSent: true),
      ],
    );
  }
}

class _InterestCard extends StatelessWidget {
  const _InterestCard({
    super.key,
    required this.item,
    required this.sent,
    required this.order,
  });

  final InterestItem item;
  final bool sent;
  final int order;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final language = app.session.language;
    final profile = item.profile;
    final busy = app.interests.isBusy(profile.id);
    final closed = item.status == InterestStatus.closed;
    final when = s.ago(DateTime.now().difference(item.sentAt));
    final status = !sent
        ? when
        : closed
        ? s.noFollowUp
        : '${s.waitingAnswer} · $when';

    Widget action(
      String text,
      Future<void> Function() onTap, {
      required bool main,
    }) => Expanded(
      child: PrimaryButton(
        text,
        height: 48,
        busy: busy && main,
        background: main ? AppColors.kola : AppColors.white,
        foreground: main ? AppColors.white : AppColors.indigo,
        onTap: busy ? null : () => unawaited(onTap()),
      ),
    );

    return SlideUp(
      delay: order * 0.06,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.thread,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Tappable(
              onTap: () => context.push(Routes.profile, arguments: profile.id),
              focusRadius: 8,
              child: Row(
                children: [
                  Avatar(
                    profile.look,
                    size: 64,
                    blur: app.isPhotoHidden(profile) ? 4 : 0,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppLabel(
                          s.nameAndAge(profile.firstName, profile.age),
                          size: 18,
                          weight: FontWeight.w700,
                        ),
                        if (profile.occupation case final occupation?)
                          AppLabel.muted(occupation.of(language), size: 15),
                        AppLabel(
                          status,
                          size: 14,
                          color: closed ? AppColors.muted : AppColors.kola,
                          weight: FontWeight.w600,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!sent) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  action(
                    s.declineInterest,
                    () async =>
                        app.check(await app.interests.decline(profile.id)),
                    main: false,
                  ),
                  const SizedBox(width: 10),
                  action(
                    s.acceptInterest,
                    () => acceptInterest(context, profile),
                    main: true,
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextAction(
                  s.withdrawInterest,
                  onTap: busy
                      ? null
                      : () async =>
                            app.check(await app.interests.withdraw(profile.id)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
