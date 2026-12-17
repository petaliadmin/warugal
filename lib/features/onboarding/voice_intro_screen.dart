import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../core/widgets/waveform.dart';
import '../../state/app_scope.dart';

enum _Recording { idle, running, done }

/// Présentation vocale de 30 secondes. L'enregistrement est simulé : le micro
/// n'est pas sollicité dans cette phase.
class VoiceIntroScreen extends StatefulWidget {
  const VoiceIntroScreen({super.key});

  static const maxSeconds = 30;

  @override
  State<VoiceIntroScreen> createState() => _VoiceIntroScreenState();
}

class _VoiceIntroScreenState extends State<VoiceIntroScreen> {
  _Recording _state = _Recording.idle;
  int _elapsed = 0;
  Timer? _timer;

  void _toggle() {
    if (_state == _Recording.running) return _stop();
    _timer?.cancel();
    setState(() {
      _state = _Recording.running;
      _elapsed = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_elapsed + 1 >= VoiceIntroScreen.maxSeconds) return _stop();
      setState(() => _elapsed++);
    });
  }

  void _stop() {
    _timer?.cancel();
    setState(() => _state = _Recording.done);
    context.app.session.setVoiceSeconds(_elapsed < 1 ? 1 : _elapsed);
  }

  void _next() {
    if (_state == _Recording.running) _stop();
    context.push(Routes.photo);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final running = _state == _Recording.running;
    return QuestionPage(
      step: 7,
      title: s.voiceTitle,
      subtitle: s.voiceBody,
      fillBody: true,
      body: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Waveform(
                color: running ? AppColors.kola : AppColors.bareThread,
                playing: running,
                bars: 24,
                barWidth: 6,
              ),
              const SizedBox(height: 22),
              PulseRing(
                active: running,
                child: Tappable(
                  onTap: _toggle,
                  label: running ? s.stopRecording : s.recordIntro,
                  focusRadius: 66,
                  child: Container(
                    width: 132,
                    height: 132,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: running ? AppColors.kola : AppColors.indigo,
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(
                      WarugalIcons.mic,
                      size: 60,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              AppLabel(
                switch (_state) {
                  _Recording.idle => s.tapToSpeak,
                  _Recording.running => s.listening(
                    VoiceIntroScreen.maxSeconds - _elapsed,
                  ),
                  _Recording.done => s.recorded,
                },
                size: 20,
                weight: FontWeight.w700,
                align: TextAlign.center,
                liveRegion: _state != _Recording.running,
              ),
            ],
          ),
        ),
      ],
      actions: [
        PrimaryButton(s.next, onTap: _next),
        TextAction(s.later, onTap: () => context.push(Routes.photo)),
      ],
    );
  }
}
