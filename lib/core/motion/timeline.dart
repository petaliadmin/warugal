import 'package:flutter/widgets.dart';

/// Progression 0→1 de [time] dans la fenêtre qui débute à [start] secondes et
/// dure [duration] secondes.
double interval(double time, double start, double duration) =>
    ((time - start) / duration).clamp(0.0, 1.0);

/// Valeur interpolée entre des images-clés (position, valeur) ; [curve]
/// s'applique entre chaque paire, comme en CSS.
double keyframes(double t, List<(double, double)> frames, Curve curve) {
  for (var i = 1; i < frames.length; i++) {
    final (end, to) = frames[i];
    if (t > end) continue;
    final (begin, from) = frames[i - 1];
    final local = curve.transform(((t - begin) / (end - begin)).clamp(0, 1));
    return from + (to - from) * local;
  }
  return frames.last.$2;
}

/// Joue une fois une scène de [seconds] secondes et transmet le temps écoulé.
///
/// Si l'utilisateur a réduit les animations, l'état final s'affiche d'emblée.
class Timeline extends StatefulWidget {
  const Timeline({super.key, required this.seconds, required this.builder});

  final double seconds;
  final Widget Function(BuildContext context, double time) builder;

  @override
  State<Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<Timeline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.seconds * 1000).round()),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(
      context,
      _controller.isCompleted
          ? double.infinity
          : _controller.value * widget.seconds,
    ),
  );
}
