import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/painting/portrait_styles.dart';
import '../../core/painting/scenes.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/portrait.dart';
import '../../core/widgets/tappable.dart';
import '../../core/widgets/waveform.dart';
import '../../domain/failure.dart';
import '../../domain/profile.dart';
import '../../state/app_scope.dart';
import '../common/voice_playback.dart';
import 'swipe_card.dart';

/// Onglet « Rencontrer » : un profil à la fois, trois par jour.
class MeetTab extends StatelessWidget {
  const MeetTab({super.key, this.forceDone = false});

  /// Affiche la fin de journée quel que soit l'avancement.
  final bool forceDone;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final proposals = app.proposals;
    final profile = forceDone ? null : proposals.current;
    return FillColumn(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      children: [
        Row(
          children: [
            Expanded(
              child: Headline(
                profile == null
                    ? s.seeYouTomorrow(app.session.firstName)
                    : s.profileCount(proposals.position, proposals.total),
                size: 30,
              ),
            ),
            if (proposals.canUndo) ...[
              IconAction(
                WarugalIcons.undo,
                label: s.seeAgain,
                background: AppColors.white,
                onTap: () async => app.check(await app.proposals.undo()),
              ),
              const SizedBox(width: 8),
            ],
            const _NotificationsButton(),
          ],
        ),
        const SizedBox(height: 14),
        if (profile == null)
          const _DoneForToday()
        else
          Expanded(
            child: _ProposalView(key: ValueKey(profile.id), profile: profile),
          ),
      ],
    );
  }
}

class _NotificationsButton extends StatelessWidget {
  const _NotificationsButton();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    // Avec l'API, la cloche mène aux intérêts reçus et envoyés.
    final count = app.connected ? app.interests.waiting : 2;
    return Stack(
      children: [
        IconAction(
          WarugalIcons.notifications,
          label: app.connected
              ? context.s.interestsLabel(count)
              : context.s.notificationsLabel(count),
          background: AppColors.white,
          onTap: () => context.push(
            app.connected ? Routes.interests : Routes.notifications,
          ),
        ),
        if (count > 0)
          Positioned(
            right: 5,
            top: 3,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.kola,
                    shape: BoxShape.circle,
                  ),
                  child: AppLabel(
                    '$count',
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DoneForToday extends StatelessWidget {
  const _DoneForToday();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Illustration(
            const TeaScene(),
            label: s.teaImage,
            height: 290 * heroScale(context),
          ),
        ),
        const SizedBox(height: 18),
        Headline(s.doneTitle, align: TextAlign.center),
        const SizedBox(height: 18),
        AppLabel.muted(s.doneBody, align: TextAlign.center),
      ],
    );
  }
}

/// Le profil proposé et les deux réponses possibles.
class _ProposalView extends StatefulWidget {
  const _ProposalView({super.key, required this.profile});

  final Profile profile;

  @override
  State<_ProposalView> createState() => _ProposalViewState();
}

class _ProposalViewState extends State<_ProposalView> {
  /// La carte ne montre qu'une fois, par ouverture de l'app, qu'elle glisse.
  static bool _hinted = false;

  final _card = GlobalKey<SwipeCardState>();
  bool _showHint = false;
  bool _playing = false;
  VoicePlayback? _playback;

  /// La carte était déjà visible sous la précédente : elle n'apparaît pas une
  /// seconde fois.
  bool _wasBehind = false;

  @override
  void initState() {
    super.initState();
    _showHint = !_hinted;
    _hinted = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wasBehind = context.app.proposals.canUndo;
    _playback ??= VoicePlayback(context.app.device.player, context.app.media);
  }

  Future<void> _answer(Swipe swipe) async {
    final app = context.app;
    switch (swipe) {
      case Swipe.pass:
        app.check(await app.proposals.pass());
      case Swipe.interest:
        // Au retour, si l'intérêt est annulé, la carte reprend sa place.
        await Navigator.of(context)
            .pushNamed(Routes.interestSent, arguments: widget.profile.id);
    }
  }

  /// Écoute ou arrête la présentation vocale de la personne.
  Future<void> _toggleVoice() async {
    final app = context.app;
    final playback = _playback!;
    if (_playing) {
      setState(() => _playing = false);
      return playback.stop();
    }
    setState(() => _playing = true);
    try {
      await playback.play(
        id: widget.profile.voiceId,
        onDone: () {
          if (mounted) setState(() => _playing = false);
        },
      );
    } on FailureException catch (error) {
      app.check(error.failure);
    }
  }

  @override
  void dispose() {
    unawaited(_playback?.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final profile = widget.profile;
    final card = _ProposalCard(
      profile: profile,
      playing: _playing,
      onPlay: () => unawaited(_toggleVoice()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 340),
            child: Semantics(
              hint: s.swipeHint,
              child: SwipeCard(
                key: _card,
                showHint: _showHint,
                onSwiped: _answer,
                behind: (context) {
                  final next = context.app.proposals.upcoming;
                  return next == null
                      ? const _LastCard()
                      : _ProposalCard(
                          profile: next,
                          playing: false,
                          onPlay: () {},
                        );
                },
                passStamp: _Stamp(
                  s.pass,
                  icon: WarugalIcons.close,
                  background: AppColors.white,
                  foreground: AppColors.indigo,
                ),
                interestStamp: _Stamp(
                  s.interested,
                  icon: WarugalIcons.interest,
                  background: AppColors.kola,
                  foreground: AppColors.white,
                ),
                child: _wasBehind ? card : PopIn(seconds: 0.4, child: card),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 137,
              child: Tappable(
                onTap: () => _card.currentState?.leave(Swipe.pass),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 68),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.indigo, width: 2),
                  ),
                  child: AppLabel(s.pass, size: 18, weight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 193,
              child: InterestButton(
                height: 68,
                gap: 10,
                iconSize: 30,
                profile: profile,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Étiquette posée sur la carte pendant qu'elle glisse.
class _Stamp extends StatelessWidget {
  const _Stamp(
    this.text, {
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String text;
  final WarugalIconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 28, color: foreground, accent: AppColors.saffron),
        const SizedBox(width: 10),
        AppLabel(text, size: 20, weight: FontWeight.w700, color: foreground),
      ],
    ),
  );
}

/// Sous le dernier profil du jour : le pagne, il n'y a plus personne.
class _LastCard extends StatelessWidget {
  const _LastCard();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: const ColoredBox(
      color: AppColors.saffron,
      child: Center(child: AppIcon(WarugalIcons.compatibility, size: 96)),
    ),
  );
}

/// « Ça m'intéresse ».
class InterestButton extends StatelessWidget {
  const InterestButton({
    super.key,
    required this.profile,
    this.height = 60,
    this.gap = 12,
    this.iconSize = 24,
  });

  final Profile profile;
  final double height;
  final double gap;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: () => context.push(Routes.interestSent, arguments: profile.id),
    child: Container(
      constraints: BoxConstraints(minHeight: height),
      decoration: BoxDecoration(
        color: AppColors.kola,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(
            WarugalIcons.interest,
            size: iconSize,
            color: AppColors.white,
            accent: AppColors.saffron,
          ),
          SizedBox(width: gap),
          Flexible(
            child: AppLabel(
              context.s.interested,
              size: 18,
              weight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({
    required this.profile,
    required this.playing,
    required this.onPlay,
  });

  final Profile profile;
  final bool playing;
  final VoidCallback onPlay;

  /// Hauteur du bandeau de texte sous la photo.
  static const _infoHeight = 148.0;

  /// Écran trop bas pour un bouton avec texte, qui couvrirait le visage.
  static const _compactBelow = 720.0;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final language = context.app.session.language;
    final hidden = context.app.isPhotoHidden(profile);
    void open() => context.push(Routes.profile, arguments: profile.id);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: AppColors.indigo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    button: true,
                    label: s.seeProfile,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: open,
                      child: Portrait(
                        profile.look,
                        label: hidden
                            ? s.blurredPhotoOf(profile.firstName)
                            : s.photoOf(profile.firstName),
                        height: double.infinity,
                        blur: hidden ? 16 : 0,
                        zoom: hidden ? 1.15 : 1,
                      ),
                    ),
                  ),
                  if (hidden)
                    const Positioned(left: 16, top: 16, child: BlurredTag()),
                  if (profile.voiceSeconds > 0)
                    Positioned(
                      left: 16,
                      bottom: 16,
                      child: _VoiceButton(
                        playing: playing,
                        onTap: onPlay,
                        gender: profile.gender,
                        compact:
                            MediaQuery.sizeOf(context).height < _compactBelow,
                      ),
                    ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _infoHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Headline(
                            s.nameAndAge(profile.firstName, profile.age),
                            size: 32,
                            color: AppColors.white,
                          ),
                        ),
                        if (profile.identityVerified)
                          Semantics(
                            label: s.verifiedId,
                            child: const AppIcon(
                              WarugalIcons.verifiedId,
                              size: 30,
                              color: AppColors.white,
                              accent: AppColors.kolaLight,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (profile.occupation case final occupation?) ...[
                      AppLabel(
                        occupation.of(language),
                        size: 18,
                        color: AppColors.white,
                      ),
                      const SizedBox(height: 4),
                    ],
                    AppLabel(
                      profile.highlight.of(language),
                      size: 18,
                      color: AppColors.saffron,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceButton extends StatelessWidget {
  const _VoiceButton({
    required this.playing,
    required this.onTap,
    required this.gender,
    required this.compact,
  });

  final bool playing;
  final VoidCallback onTap;
  final Gender gender;

  /// Icône seule, le texte restant lu par les lecteurs d'écran.
  final bool compact;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    selected: playing,
    label: compact ? context.s.hearVoice(gender) : null,
    child: Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        // Le safran se perdrait sur un fond de photo safran.
        color: compact ? AppColors.white : AppColors.saffron,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (playing)
            const Waveform(color: AppColors.indigo, playing: true, bars: 8)
          else
            const AppIcon(WarugalIcons.play),
          if (!compact) ...[
            const SizedBox(width: 12),
            AppLabel(context.s.hearVoice(gender), weight: FontWeight.w700),
          ],
        ],
      ),
    ),
  );
}
