import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../core/widgets/waveform.dart';
import '../../data/device.dart';
import '../../domain/failure.dart';
import '../../state/app_scope.dart';

/// Message écrit à l'équipe.
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  bool _sent = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final app = context.app;
    final message = _controller.text.trim();
    if (message.isEmpty || _busy) return;
    setState(() => _busy = true);
    final failure = await app.contactTeam(message);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _sent = failure == null;
    });
    if (app.check(failure)) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final style = AppText.body(size: 17, height: 1.4);
    return DetailPage(
      title: s.contactTitle,
      body: [
        AppLabel.muted(s.contactBody),
        Container(
          constraints: const BoxConstraints(minHeight: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.fieldBorder, width: 1.5),
          ),
          // Le champ de saisie demande une surface Material.
          child: Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: _controller,
              minLines: 5,
              maxLines: 10,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _sent = false),
              style: style,
              decoration: InputDecoration.collapsed(
                hintText: s.contactHint,
                hintStyle: style.copyWith(color: AppColors.placeholder),
              ).copyWith(counterText: ''),
            ),
          ),
        ),
        if (_sent)
          PopIn(
            child: AppLabel(
              s.contactSent,
              weight: FontWeight.w600,
              liveRegion: true,
            ),
          ),
      ],
      footer: [
        PrimaryButton(
          s.contactSend,
          busy: _busy,
          onTap: _controller.text.trim().isEmpty || _busy
              ? null
              : () => unawaited(_send()),
        ),
      ],
    );
  }
}

/// Signalement raconté de vive voix, écouté seulement par l'équipe.
class ReportVoiceScreen extends StatefulWidget {
  const ReportVoiceScreen({super.key});

  /// Deux minutes, comme un vocal de conversation.
  static const maxSeconds = 120;

  @override
  State<ReportVoiceScreen> createState() => _ReportVoiceScreenState();
}

class _ReportVoiceScreenState extends State<ReportVoiceScreen> {
  VoiceRecorder? _recorder;
  Timer? _timer;
  int _elapsed = 0;
  bool _running = false;
  bool _busy = false;
  RecordedVoice? _voice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _recorder = context.app.device.recorder;
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_running) unawaited(_recorder?.cancel());
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (_running) return _stop();
    _busy = true;
    final started = await _recorder!.start().whenComplete(() => _busy = false);
    if (!mounted) return;
    if (!started) {
      context.app.check(Failure.microphoneDenied);
      return;
    }
    setState(() {
      _running = true;
      _elapsed = 0;
      _voice = null;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_elapsed + 1 >= ReportVoiceScreen.maxSeconds) {
        unawaited(_stop());
        return;
      }
      setState(() => _elapsed++);
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    setState(() {
      _running = false;
      _busy = true;
    });
    final voice = await _recorder!.stop();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _voice = voice;
    });
    if (voice == null) context.app.check(Failure.invalidMedia);
  }

  Future<void> _send() async {
    final voice = _voice;
    final id = context.routeId;
    if (voice == null || id == null) return;
    final app = context.app;
    setState(() => _busy = true);
    final failure = await app.reportByVoice(app.profile(id).id, voice);
    if (!mounted) return;
    setState(() => _busy = false);
    if (app.check(failure)) context.replace(Routes.reported, arguments: id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final other = context.app.session.gender.other;
    return DetailPage(
      title: s.reportVoiceTitle,
      body: [
        AppLabel.muted(s.reportVoiceBody(other)),
        const SizedBox(height: 12),
        Center(
          child: Waveform(
            color: _running ? AppColors.kola : AppColors.bareThread,
            playing: _running,
            bars: 20,
            barWidth: 6,
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: PulseRing(
            active: _running,
            child: Tappable(
              onTap: () => unawaited(_toggle()),
              label: _running ? s.stopRecording : s.recordIntro,
              focusRadius: 56,
              child: Container(
                width: 112,
                height: 112,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _running ? AppColors.kola : AppColors.indigo,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  WarugalIcons.mic,
                  size: 52,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        AppLabel(
          _running
              ? s.listening(ReportVoiceScreen.maxSeconds - _elapsed)
              : _voice != null
              ? s.recorded
              : s.tapToSpeak,
          size: 19,
          weight: FontWeight.w700,
          align: TextAlign.center,
          liveRegion: !_running,
        ),
      ],
      footer: [
        PrimaryButton(
          s.sendReport,
          background: AppColors.kola,
          busy: _busy && !_running,
          onTap: _voice == null || _busy ? null : () => unawaited(_send()),
        ),
      ],
    );
  }
}
