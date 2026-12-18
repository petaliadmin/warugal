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
import '../../data/device.dart';
import '../../domain/failure.dart';
import '../../state/app_scope.dart';
import '../common/voice_playback.dart';

enum _Recording { idle, running, done }

/// Présentation vocale de 30 secondes. Avec l'API, elle est vraiment
/// enregistrée puis envoyée ; avec les données fictives, elle est simulée.
///
/// Ouverte depuis « Moi », elle y ramène une fois enregistrée.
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
  bool _busy = false;
  bool _playing = false;
  VoicePlayback? _playback;
  VoiceRecorder? _recorder;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.app;
    _recorder = app.connected ? app.device.recorder : null;
    _playback ??= VoicePlayback(app.device.player, app.media);
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (_state == _Recording.running) return _stop();
    await _playback?.stop();
    final recorder = _recorder;
    if (recorder != null) {
      _busy = true;
      final started = await recorder.start().whenComplete(() => _busy = false);
      if (!mounted) return;
      if (!started) {
        context.app.check(Failure.microphoneDenied);
        return;
      }
    }
    _timer?.cancel();
    setState(() {
      _state = _Recording.running;
      _elapsed = 0;
      _playing = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_elapsed + 1 >= VoiceIntroScreen.maxSeconds) {
        unawaited(_stop());
        return;
      }
      setState(() => _elapsed++);
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    final app = context.app;
    setState(() => _state = _Recording.done);
    final recorder = _recorder;
    if (recorder == null) {
      app.session.setVoiceSeconds(_elapsed < 1 ? 1 : _elapsed);
      return;
    }
    setState(() => _busy = true);
    final voice = await recorder.stop();
    if (voice == null) {
      if (mounted) setState(() => _state = _Recording.idle);
      app.check(Failure.invalidMedia);
    } else {
      app.check(await app.saveIntro(voice));
    }
    if (mounted) setState(() => _busy = false);
  }

  /// Réécoute ce qui vient d'être enregistré.
  Future<void> _listen() async {
    final app = context.app;
    final playback = _playback!;
    if (_playing) {
      await playback.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    try {
      await playback.play(
        id: app.session.voiceId,
        bytes: app.session.newVoice?.bytes,
        onDone: () {
          if (mounted) setState(() => _playing = false);
        },
      );
    } on FailureException catch (error) {
      app.check(error.failure);
    }
  }

  Future<void> _next() async {
    if (_state == _Recording.running) await _stop();
    if (!mounted) return;
    // Depuis « Moi » : le profil existe déjà, on y revient.
    if (context.app.registered) return Navigator.of(context).pop();
    context.push(Routes.photo);
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_state == _Recording.running) unawaited(_recorder?.cancel());
    unawaited(_playback?.stop());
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
                  onTap: () => unawaited(_toggle()),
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
              if (_state == _Recording.done &&
                  (context.app.session.newVoice != null ||
                      context.app.session.voiceId != null)) ...[
                const SizedBox(height: 8),
                TextAction(
                  _playing ? s.pauseVoice : s.listen,
                  onTap: () => unawaited(_listen()),
                ),
              ],
            ],
          ),
        ),
      ],
      actions: [
        PrimaryButton(
          s.next,
          busy: _busy,
          onTap: _busy ? null : () => unawaited(_next()),
        ),
        if (!context.app.registered)
          TextAction(s.later, onTap: () => context.push(Routes.photo)),
      ],
    );
  }
}
