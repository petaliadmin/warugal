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
import '../../domain/profile.dart';
import '../../state/app_scope.dart';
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
    final facts = [
      (WarugalIcons.me, s.factStatus, status),
      (
        WarugalIcons.families,
        s.factChildren,
        profile.children == 0 ? s.none : '${profile.children}',
      ),
      (WarugalIcons.appointment, s.factMarriage, delay),
      (
        WarugalIcons.engagement,
        s.factPolygamy,
        profile.openToPolygamy ? s.yes : s.no,
      ),
      (WarugalIcons.mosque, s.factPractice, profile.practice.of(language)),
      (
        WarugalIcons.wali,
        s.factFamily(profile.gender),
        profile.familyInformed ? s.informed : s.notInformed,
      ),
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
                    profile.portrait.style,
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
                      AppLabel.muted(profile.occupation.of(language)),
                      const SizedBox(height: 16),
                      _VoicePlayer(seconds: profile.voiceSeconds),
                      const SizedBox(height: 16),
                      AppLabel(profile.quote.of(language)),
                      const SizedBox(height: 16),
                      for (var i = 0; i < facts.length; i += 2) ...[
                        if (i > 0) const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _Fact(facts[i])),
                            const SizedBox(width: 12),
                            Expanded(child: _Fact(facts[i + 1])),
                          ],
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(height: 16),
                      InterestButton(profile: profile),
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
                  onTap: () => context.push(Routes.report),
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
  const _VoicePlayer({required this.seconds});

  final int seconds;

  @override
  State<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<_VoicePlayer> {
  bool _playing = false;
  Timer? _timer;

  void _toggle() {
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
    return Tappable(
      onTap: _toggle,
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
