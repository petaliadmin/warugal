import 'dart:async';
import 'dart:math' as math;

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
import '../../domain/profile.dart';
import '../../state/app_scope.dart';

/// Onglet « Rencontrer » : un profil à la fois, trois par jour.
class MeetTab extends StatelessWidget {
  const MeetTab({super.key, this.forceDone = false});

  /// Affiche la fin de journée quel que soit l'avancement.
  final bool forceDone;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final proposals = context.app.proposals;
    final profile = forceDone ? null : proposals.current;
    return FillColumn(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      children: [
        Row(
          children: [
            Expanded(
              child: Headline(
                profile == null
                    ? s.seeYouTomorrow(context.app.session.firstName)
                    : s.profileCount(proposals.position, proposals.total),
                size: 30,
              ),
            ),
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

  static const _count = 2;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      IconAction(
        WarugalIcons.notifications,
        label: context.s.notificationsLabel(_count),
        background: AppColors.white,
        onTap: () => context.push(Routes.notifications),
      ),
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
              child: const AppLabel(
                '$_count',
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
  static const _exit = Duration(milliseconds: 320);

  bool _leaving = false;
  bool _playing = false;
  Timer? _timer;

  void _pass() {
    if (_leaving) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      return context.app.proposals.next();
    }
    setState(() => _leaving = true);
  }

  void _toggleVoice() {
    _timer?.cancel();
    setState(() => _playing = !_playing);
    if (!_playing) return;
    _timer = Timer(const Duration(seconds: 4), () {
      setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final profile = widget.profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 340),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _leaving ? 1 : 0),
              duration: _exit,
              curve: Curves.easeIn,
              onEnd: () {
                if (_leaving) context.app.proposals.next();
              },
              builder: (context, t, child) => Transform.translate(
                offset: Offset(-420 * t, 0),
                child: Transform.rotate(
                  angle: -8 * math.pi / 180 * t,
                  child: Opacity(opacity: 1 - t, child: child),
                ),
              ),
              child: PopIn(
                seconds: 0.4,
                child: _ProposalCard(
                  profile: profile,
                  playing: _playing,
                  onPlay: _toggleVoice,
                ),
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
                onTap: _pass,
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
                        profile.portrait.style,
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
                    AppLabel(
                      profile.occupation.of(language),
                      size: 18,
                      color: AppColors.white,
                    ),
                    const SizedBox(height: 4),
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
