import 'package:flutter/widgets.dart';

import '../motion/timeline.dart';

/// Onde vocale : des barres qui respirent pendant la lecture ou
/// l'enregistrement, et se figent sinon.
class Waveform extends StatefulWidget {
  const Waveform({
    super.key,
    required this.color,
    required this.playing,
    this.bars = 20,
    this.barWidth = 4,
  });

  final Color color;
  final bool playing;
  final int bars;
  final double barWidth;

  @override
  State<Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<Waveform>
    with SingleTickerProviderStateMixin {
  static const _loopSeconds = 60;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _loopSeconds),
  );

  void _sync() {
    final run = widget.playing && !MediaQuery.disableAnimationsOf(context);
    if (run == _controller.isAnimating) return;
    run ? _controller.repeat() : _controller.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Waveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(widget.bars * (widget.barWidth + 3) - 3, 34),
      painter: _WavePainter(
        _controller,
        widget.color,
        widget.bars,
        widget.barWidth,
      ),
    ),
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.clock, this.color, this.bars, this.barWidth)
    : super(repaint: clock);

  final Animation<double> clock;
  final Color color;
  final int bars;
  final double barWidth;

  static const _heights = [
    10.0, 18.0, 26.0, 14.0, 30.0, 22.0, 12.0, 24.0, 32.0, 18.0, //
    10.0, 26.0, 20.0, 30.0, 14.0, 22.0, 28.0, 12.0, 18.0, 24.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = clock.value * _WaveformState._loopSeconds;
    final paint = Paint()..color = color;
    for (var i = 0; i < bars; i++) {
      final period = 0.7 + (i % 5) * 0.13;
      final phase = ((seconds + (i * 7 % 5) * 0.17) / period) % 1;
      final scale = keyframes(phase, const [
        (0, 0.4),
        (0.5, 1),
        (1, 0.4),
      ], Curves.easeInOut);
      final height = _heights[i % _heights.length] * scale;
      canvas.drawRect(
        Rect.fromLTWH(
          i * (barWidth + 3),
          (size.height - height) / 2,
          barWidth,
          height,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.color != color || old.bars != bars || old.barWidth != barWidth;
}
