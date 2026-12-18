import 'package:flutter/widgets.dart';

import '../../core/motion/entrance.dart';
import '../../core/painting/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/tappable.dart';
import '../../core/widgets/waveform.dart';
import '../../domain/conversation.dart';
import '../../state/app_scope.dart';

/// Bulle écrite ou vocale. Un vocal est toujours accompagné de son texte.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.playing = false,
    this.onPlay,
  });

  final Message message;
  final bool playing;
  final VoidCallback? onPlay;

  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  /// Taille d'un vocal compressé, environ 2 Ko par seconde.
  static int _kilobytes(int seconds) => seconds * 2;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final mine = message.fromMe;
    final foreground = mine ? AppColors.white : AppColors.indigo;
    final text = message.text?.of(context.app.session.language);
    const round = Radius.circular(16);
    final bubble = SlideUp(
      seconds: 0.3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 282),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: mine ? AppColors.indigo : AppColors.white,
            borderRadius: BorderRadius.only(
              topLeft: round,
              topRight: round,
              bottomLeft: mine ? round : Radius.zero,
              bottomRight: mine ? Radius.zero : round,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.voiceSeconds case final seconds?)
                Tappable(
                  onTap: onPlay,
                  label: playing ? s.pauseVoice : s.playVoice,
                  child: SizedBox(
                    height: message.pending ? 44 : 48,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.saffron,
                            shape: BoxShape.circle,
                          ),
                          child: AppIcon(
                            playing ? WarugalIcons.pause : WarugalIcons.play,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Waveform(
                          color: switch ((mine, message.pending)) {
                            (true, true) => AppColors.white,
                            (true, false) => AppColors.saffron,
                            (false, _) => AppColors.thioup,
                          },
                          playing: playing,
                          bars: 16,
                        ),
                        const SizedBox(width: 12),
                        AppLabel(
                          _clock(seconds),
                          size: message.pending ? 17 : 15,
                          color: foreground,
                        ),
                      ],
                    ),
                  ),
                ),
              if (text != null)
                AppLabel(text, color: foreground)
              // Les vocaux fictifs ont une transcription ; les vrais, pas encore.
              else if (!message.pending &&
                  message.voiceId == null &&
                  message.voiceBytes == null)
                AppLabel(s.transcribing, color: foreground),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        bubble,
        if (message.pending) ...[
          const SizedBox(height: 12),
          AppLabel.muted(
            message.isVoice
                ? s.voiceKept(_kilobytes(message.voiceSeconds!))
                : s.willLeave,
            size: 15,
          ),
        ],
      ],
    );
  }
}
