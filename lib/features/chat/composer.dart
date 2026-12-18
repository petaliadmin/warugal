import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/tappable.dart';
import '../../core/widgets/waveform.dart';
import '../../data/device.dart';
import '../../domain/failure.dart';
import '../../state/app_scope.dart';

/// Barre de saisie : réponses rapides, texte, et surtout la voix.
///
/// Sans [recorder] (données fictives), le vocal est simulé : seule la durée
/// est transmise.
class Composer extends StatefulWidget {
  const Composer({
    super.key,
    required this.onText,
    required this.onVoice,
    required this.onIdeas,
    this.voice = true,
    this.recorder,
  });

  final ValueChanged<String> onText;

  /// Durée en secondes, et le son s'il a vraiment été enregistré.
  final void Function(int seconds, Uint8List? bytes) onVoice;
  final VoidCallback onIdeas;

  /// Les messages vocaux sont disponibles.
  final bool voice;
  final VoiceRecorder? recorder;

  static const maxVoiceSeconds = 120;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _controller = TextEditingController();
  Timer? _timer;
  int _seconds = 0;

  /// Le micro démarre : un second appui ne doit rien relancer.
  bool _starting = false;

  bool get _recording => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    // Quitter l'écran pendant l'enregistrement l'abandonne.
    if (_recording) unawaited(widget.recorder?.cancel());
    _controller.dispose();
    super.dispose();
  }

  void _sendText([String? text]) {
    widget.onText(text ?? _controller.text);
    if (text == null) _controller.clear();
  }

  Future<void> _startVoice() async {
    if (_starting || _recording) return;
    final recorder = widget.recorder;
    if (recorder != null) {
      _starting = true;
      final bool started;
      try {
        started = await recorder.start();
      } finally {
        _starting = false;
      }
      if (!mounted) return;
      if (!started) {
        context.app.check(Failure.microphoneDenied);
        return;
      }
    }
    setState(() {
      _seconds = 0;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_seconds >= Composer.maxVoiceSeconds) {
          unawaited(_endVoice(send: true));
          return;
        }
        setState(() => _seconds++);
      });
    });
  }

  Future<void> _endVoice({required bool send}) async {
    if (!_recording) return;
    _timer?.cancel();
    setState(() => _timer = null);
    final recorder = widget.recorder;
    if (recorder == null) {
      if (send) widget.onVoice(_seconds, null);
      return;
    }
    if (!send) return recorder.cancel();
    final voice = await recorder.stop();
    if (voice == null) {
      if (mounted) context.app.check(Failure.invalidMedia);
      return;
    }
    widget.onVoice(voice.seconds, voice.bytes);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Container(
      color: AppColors.white,
      padding: EdgeInsets.only(
        top: 14,
        bottom: 24 + (media.viewInsets.bottom > 0 ? 0 : media.padding.bottom),
      ),
      margin: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: _recording ? _recorder(context) : _input(context),
    );
  }

  Widget _input(BuildContext context) {
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, (label, message)) in s.quickReplies.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Tappable(
                    onTap: () => _sendText(message),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        maxWidth: 220,
                      ),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.thioup, width: 2),
                      ),
                      child: AppLabel(
                        label,
                        size: 16,
                        weight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              IconAction(
                WarugalIcons.help,
                label: s.questionIdeas,
                size: 56,
                iconSize: 30,
                background: AppColors.thread,
                onTap: widget.onIdeas,
              ),
              const SizedBox(width: 10),
              Expanded(child: _field(context)),
              const SizedBox(width: 10),
              ValueListenableBuilder(
                valueListenable: _controller,
                builder: (context, value, _) =>
                    widget.voice && value.text.trim().isEmpty
                    ? _speakButton(context)
                    : _sendButton(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(BuildContext context) {
    final s = context.s;
    final style = AppText.body(size: 18, height: 1.2);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: Semantics(
        label: s.yourMessage,
        child: Material(
          type: MaterialType.transparency,
          child: TextField(
            controller: _controller,
            minLines: 1,
            maxLines: 4,
            maxLength: 1000,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _sendText(),
            textCapitalization: TextCapitalization.sentences,
            style: style,
            decoration: InputDecoration.collapsed(
              hintText: s.write,
              hintStyle: style.copyWith(color: AppColors.placeholder),
            ).copyWith(counterText: ''),
          ),
        ),
      ),
    );
  }

  Widget _speakButton(BuildContext context) => Tappable(
    onTap: () => unawaited(_startVoice()),
    focusRadius: 32,
    child: Container(
      height: 64,
      padding: const EdgeInsets.only(left: 18, right: 22),
      decoration: BoxDecoration(
        color: AppColors.kola,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(WarugalIcons.mic, size: 28, color: AppColors.white),
          const SizedBox(width: 8),
          AppLabel(
            context.s.speak,
            size: 18,
            weight: FontWeight.w700,
            color: AppColors.white,
          ),
        ],
      ),
    ),
  );

  Widget _sendButton(BuildContext context) => IconAction(
    WarugalIcons.send,
    label: context.s.send,
    size: 64,
    iconSize: 28,
    circle: true,
    background: AppColors.kola,
    color: AppColors.white,
    onTap: _sendText,
  );

  Widget _recorder(BuildContext context) {
    final s = context.s;
    final clock =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    return Container(
      height: 126,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          IconAction(
            WarugalIcons.close,
            label: s.cancelVoice,
            size: 56,
            background: AppColors.thread,
            onTap: () => unawaited(_endVoice(send: false)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Waveform(
                  color: AppColors.kola,
                  playing: true,
                  barWidth: 5,
                ),
                const SizedBox(height: 6),
                AppLabel(clock, weight: FontWeight.w700),
              ],
            ),
          ),
          const SizedBox(width: 14),
          PulseRing(
            active: true,
            child: IconAction(
              WarugalIcons.send,
              label: s.sendVoice,
              size: 84,
              iconSize: 34,
              circle: true,
              background: AppColors.kola,
              color: AppColors.white,
              onTap: () => unawaited(_endVoice(send: true)),
            ),
          ),
        ],
      ),
    );
  }
}
