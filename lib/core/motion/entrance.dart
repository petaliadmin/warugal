import 'package:flutter/widgets.dart';

import 'timeline.dart';

/// Apparition en glissant de 18 px vers le haut.
class SlideUp extends StatelessWidget {
  const SlideUp({
    super.key,
    this.delay = 0,
    this.seconds = 0.4,
    required this.child,
  });

  final double delay;
  final double seconds;
  final Widget child;

  @override
  Widget build(BuildContext context) => Timeline(
    seconds: delay + seconds,
    builder: (context, time) {
      final t = Curves.easeOut.transform(interval(time, delay, seconds));
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - t)),
          child: child,
        ),
      );
    },
  );
}

/// Apparition avec un léger rebond.
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    this.delay = 0,
    this.seconds = 0.5,
    required this.child,
  });

  final double delay;
  final double seconds;
  final Widget child;

  @override
  Widget build(BuildContext context) => Timeline(
    seconds: delay + seconds,
    builder: (context, time) {
      final t = interval(time, delay, seconds);
      return Opacity(
        opacity: keyframes(t, const [(0, 0), (0.7, 1), (1, 1)], Curves.easeOut),
        child: Transform.scale(
          scale: keyframes(t, const [
            (0, 0.5),
            (0.7, 1.06),
            (1, 1),
          ], Curves.easeOut),
          child: child,
        ),
      );
    },
  );
}

/// Halo safran qui s'élargit autour d'un bouton rond pendant l'enregistrement.
class PulseRing extends StatefulWidget {
  const PulseRing({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  void _sync() {
    final run = widget.active && !MediaQuery.disableAnimationsOf(context);
    if (run == _controller.isAnimating) return;
    run ? _controller.repeat() : _controller.reset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      if (!_controller.isAnimating) return child!;
      final t = Curves.easeOut.transform(_controller.value);
      return DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF4B62E).withValues(alpha: 0.7 * (1 - t)),
              spreadRadius: 26 * t,
            ),
          ],
        ),
        child: child,
      );
    },
  );
}
