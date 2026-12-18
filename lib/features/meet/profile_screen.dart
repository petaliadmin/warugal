import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/painting/portrait_styles.dart';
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
import '../../domain/interest.dart';
import '../../domain/profile.dart';
import '../../state/app_scope.dart';
import '../common/voice_playback.dart';
import 'interests_screen.dart';
import 'meet_tab.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final language = context.app.session.language;
    final profile = context.app.profile(context.routeId);
    final status = switch (profile.status) {
      MaritalStatus.never => s.neverMarried(profile.gender),
      MaritalStatus.divorced => s.statusDivorced,
      MaritalStatus.widowed => s.statusWidowed,
      MaritalStatus.married => s.statusMarried,
    };
    final delay = switch (profile.delay) {
      MarriageDelay.asap => s.delayAsap,
      MarriageDelay.withinYear => s.delayYear,
      MarriageDelay.oneOrTwoYears => s.delayTwoYears,
    };
    final answers = <(WarugalIconData, String, String?)>[
      (WarugalIcons.me, s.factStatus, status),
      (
        WarugalIcons.families,
        s.factChildren,
        switch (profile.children) {
          null => null,
          0 => s.none,
          final count => '$count',
        },
      ),
      (WarugalIcons.appointment, s.factMarriage, delay),
      (
        WarugalIcons.engagement,
        s.factPolygamy,
        switch (profile.openToPolygamy) {
          null => null,
          final open => open ? s.yes : s.no,
        },
      ),
      (WarugalIcons.mosque, s.factPractice, profile.practice?.of(language)),
      (
        WarugalIcons.wali,
        s.factFamily(profile.gender),
        switch (profile.familyInformed) {
          null => null,
          final informed => informed ? s.informed : s.notInformed,
        },
      ),
    ];
    // Ce que la personne n'a pas dit n'est pas affiché.
    final facts = [
      for (final (icon, label, value) in answers)
        if (value != null) (icon, label, value),
    ];
    final hidden = context.app.isPhotoHidden(profile);
    final insets = MediaQuery.paddingOf(context);
    return AppPage(
      child: Stack(
        children: [
          FillColumn(
            safeTop: false,
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Stack(
                children: [
                  Portrait(
                    profile.look,
                    label: hidden
                        ? s.blurredPhotoOf(profile.firstName)
                        : s.photoOf(profile.firstName),
                    height: 270 * heroScale(context),
                    blur: hidden ? 16 : 0,
                    zoom: hidden ? 1.15 : 1,
                  ),
                  if (hidden)
                    const Positioned(left: 24, bottom: 16, child: BlurredTag()),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Headline(s.nameAndAge(profile.firstName, profile.age)),
                      if (profile.occupation case final occupation?)
                        AppLabel.muted(occupation.of(language)),
                      if (profile.voiceSeconds > 0) ...[
                        const SizedBox(height: 16),
                        _VoicePlayer(
                          seconds: profile.voiceSeconds,
                          id: profile.voiceId,
                        ),
                      ],
                      if (profile.quote case final quote?) ...[
                        const SizedBox(height: 16),
                        AppLabel(quote.of(language)),
                      ],
                      const SizedBox(height: 16),
                      for (var i = 0; i < facts.length; i += 2) ...[
                        if (i > 0) const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _Fact(facts[i])),
                            const SizedBox(width: 12),
                            Expanded(
                              child: i + 1 < facts.length
                                  ? _Fact(facts[i + 1])
                                  : const SizedBox(),
                            ),
                          ],
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(height: 16),
                      // Inutile une fois l'échange ouvert.
                      if (!context.app.connected ||
                          context.app.conversations.byId(profile.id) == null)
                        _Answer(profile: profile),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 12 + insets.top,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const BackAction(background: AppColors.white),
                IconAction(
                  WarugalIcons.report,
                  label: s.reportProfile,
                  background: AppColors.white,
                  onTap: () =>
                      context.push(Routes.report, arguments: profile.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.fact);

  final (WarugalIconData, String, String) fact;

  @override
  Widget build(BuildContext context) {
    final (icon, label, value) = fact;
    return MergeSemantics(
      child: Row(
        children: [
          AppIcon(icon, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppLabel.muted(label, size: 15, height: 1.4 * 17 / 15),
                AppLabel(value, weight: FontWeight.w700),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VoicePlayer extends StatefulWidget {
  const _VoicePlayer({required this.seconds, this.id});

  final int seconds;

  /// Son à télécharger ; nul : écoute simulée (données fictives).
  final String? id;

  @override
  State<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<_VoicePlayer> {
  bool _playing = false;
  VoicePlayback? _playback;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playback ??= VoicePlayback(context.app.device.player, context.app.media);
  }

  Future<void> _toggle() async {
    final app = context.app;
    if (_playing) {
      setState(() => _playing = false);
      return _playback!.stop();
    }
    setState(() => _playing = true);
    try {
      await _playback!.play(
        id: widget.id,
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
    return Tappable(
      onTap: () => unawaited(_toggle()),
      label: _playing ? s.pauseVoice : s.playVoice,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: AppColors.saffron,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            AppIcon(
              _playing ? WarugalIcons.pause : WarugalIcons.play,
              size: 26,
            ),
            const SizedBox(width: 14),
            Waveform(color: AppColors.indigo, playing: _playing),
            const Spacer(),
            AppLabel(s.seconds(widget.seconds), weight: FontWeight.w700),
          ],
        ),
      ),
    );
  }
}

/// Bouton du bas : répondre à son intérêt, attendre sa réponse, ou dire le
/// sien.
class _Answer extends StatelessWidget {
  const _Answer({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final interests = context.app.interests;
    bool among(List<InterestItem> items) =>
        items.any((item) => item.profile.id == profile.id);
    if (among(interests.received)) {
      return PrimaryButton(
        s.acceptInterest,
        icon: WarugalIcons.interest,
        background: AppColors.kola,
        busy: interests.isBusy(profile.id),
        onTap: () => acceptInterest(context, profile),
      );
    }
    if (among(interests.sent)) {
      return AppLabel.muted(s.waitingAnswer, align: TextAlign.center);
    }
    return InterestButton(profile: profile);
  }
}
