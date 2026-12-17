import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Réponse donnée en glissant la carte.
enum Swipe {
  pass(-1),
  interest(1);

  const Swipe(this.side);

  /// Côté de l'écran : -1 à gauche, 1 à droite.
  final int side;
}

/// Part de la largeur à parcourir pour répondre.
const swipeThreshold = 0.34;

/// Décide de ce que vaut un geste au moment où le doigt se lève.
///
/// On prolonge la carte sur sa lancée : un petit geste vif compte autant qu'un
/// long geste lent, et revenir en arrière avant de lâcher annule tout.
Swipe? resolveSwipe({
  required double offset,
  required double velocity,
  required double width,
}) {
  // En dessous, c'est un toucher un peu tremblant.
  if (offset.abs() < width * 0.06) return null;
  final landing = offset + velocity * 0.2;
  if (landing.sign != offset.sign || landing.abs() < width * swipeThreshold) {
    return null;
  }
  return landing > 0 ? Swipe.interest : Swipe.pass;
}

/// Vitesse du doigt, mesurée avec l'heure à laquelle l'écran a été touché.
///
/// Celle de Flutter tombe à zéro quand un téléphone lent traite les contacts en
/// retard : un geste vif serait alors ignoré.
class SwipeSpeed {
  static const _window = Duration(milliseconds: 100);

  /// Au-delà de cet arrêt, le doigt ne lance plus rien.
  static const _pause = Duration(milliseconds: 60);

  final List<(Duration, double)> _samples = [];

  void start() => _samples.clear();

  void add(Duration at, double x) {
    _samples
      ..add((at, x))
      ..removeWhere((s) => at - s.$1 > _window);
  }

  /// Pixels par seconde au moment où le doigt se lève.
  double at(Duration lifted) {
    if (_samples.length < 2) return 0;
    final (from, x0) = _samples.first;
    final (to, x1) = _samples.last;
    if (to == from || lifted - to > _pause) return 0;
    return (x1 - x0) / (to - from).inMicroseconds * 1e6;
  }
}

/// Carte que l'on fait glisser du doigt, posée sur la suivante.
class SwipeCard extends StatefulWidget {
  const SwipeCard({
    super.key,
    required this.child,
    required this.behind,
    required this.passStamp,
    required this.interestStamp,
    required this.onSwiped,
    this.showHint = false,
  });

  final Widget child;

  /// Ce qui apparaît dessous ; construit seulement pendant le glissement.
  final WidgetBuilder behind;

  /// Étiquettes qui annoncent la réponse avant de lâcher.
  final Widget passStamp;
  final Widget interestStamp;

  /// Appelé quand la carte est sortie. Si elle est toujours là ensuite,
  /// elle revient à sa place.
  final Future<void> Function(Swipe swipe) onSwiped;

  /// Fait bouger la carte une fois, pour montrer qu'elle glisse.
  final bool showHint;

  @override
  State<SwipeCard> createState() => SwipeCardState();
}

class SwipeCardState extends State<SwipeCard>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 32,
  );
  static const _tilt = 9 * math.pi / 180;

  /// Décalage horizontal de la carte, en pixels.
  late final AnimationController _x = AnimationController.unbounded(
    vsync: this,
  );

  /// Saisie par le bas, la carte penche dans l'autre sens, comme une vraie.
  double _lean = 1;
  bool _armed = false;
  bool _leaving = false;

  /// Largeur de la carte, relevée au début de chaque mouvement.
  double _width = 342;

  void _measure() => _width = context.size?.width ?? _width;

  @override
  void initState() {
    super.initState();
    if (widget.showHint) _nudge();
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  Future<void> _nudge() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _measure();
    const steps = [(46.0, 260), (-34.0, 320), (0.0, 260)];
    for (final (x, ms) in steps) {
      if (!mounted || _leaving || _dragging) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      await _x
          .animateTo(
            x,
            duration: Duration(milliseconds: ms),
            curve: Curves.easeInOut,
          )
          .orCancel
          .catchError((_) {});
    }
  }

  bool _dragging = false;
  final _speed = SwipeSpeed();
  Duration _lifted = Duration.zero;

  void _start(DragStartDetails details) {
    if (_leaving) return;
    _measure();
    _dragging = true;
    _x.stop();
    _lean = details.localPosition.dy > (context.size?.height ?? 0) * 0.6
        ? -1
        : 1;
  }

  void _drag(DragUpdateDetails details) {
    if (_leaving) return;
    _x.value += details.delta.dx;
    final armed = _x.value.abs() >= _width * swipeThreshold;
    // Une vibration brève au moment où lâcher donnerait une réponse.
    if (armed && !_armed) HapticFeedback.selectionClick();
    _armed = armed;
  }

  void _end(DragEndDetails _) {
    if (_leaving) return;
    _dragging = false;
    final velocity = _speed.at(_lifted);
    final swipe = resolveSwipe(
      offset: _x.value,
      velocity: velocity,
      width: _width,
    );
    swipe == null ? _settle(velocity) : leave(swipe, velocity: velocity);
  }

  void _settle([double velocity = 0]) {
    _armed = false;
    _dragging = false;
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.value = 0;
      return;
    }
    _x.animateWith(SpringSimulation(_spring, _x.value, 0, velocity));
  }

  /// Fait sortir la carte, du doigt ou par un bouton.
  Future<void> leave(Swipe swipe, {double velocity = 0}) async {
    if (_leaving) return;
    _measure();
    _leaving = true;
    final target = swipe.side * _width * 1.35;
    if (!MediaQuery.disableAnimationsOf(context)) {
      // Garde l'élan du doigt, sans jamais traîner ni disparaître d'un coup.
      final speed = velocity.abs().clamp(1500.0, 4000.0);
      final ms = ((target - _x.value).abs() / speed * 1000).clamp(120, 320);
      await _x
          .animateTo(
            target,
            duration: Duration(milliseconds: ms.round()),
            curve: Curves.easeOutCubic,
          )
          .orCancel
          .catchError((_) {});
    }
    if (!mounted) return;
    await widget.onSwiped(swipe);
    if (!mounted) return;
    _leaving = false;
    _settle();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      _speed
        ..start()
        ..add(event.timeStamp, event.position.dx);
    },
    onPointerMove: (event) => _speed.add(event.timeStamp, event.position.dx),
    onPointerUp: (event) => _lifted = event.timeStamp,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _start,
      onHorizontalDragUpdate: _drag,
      onHorizontalDragEnd: _end,
      onHorizontalDragCancel: () {
        if (_dragging && !_leaving) _settle();
      },
      child: AnimatedBuilder(
        animation: _x,
        child: RepaintBoundary(child: widget.child),
        builder: (context, child) {
          final x = _x.value;
          final progress = (x.abs() / (_width * swipeThreshold)).clamp(
            0.0,
            1.0,
          );
          final swipe = x > 0 ? Swipe.interest : Swipe.pass;
          // La structure reste la même au repos et en mouvement : sinon la carte
          // serait reconstruite au premier contact.
          return Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              if (x != 0)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: Transform.scale(
                        scale: 0.93 + 0.07 * progress,
                        child: widget.behind(context),
                      ),
                    ),
                  ),
                ),
              Transform.translate(
                key: const ValueKey('card'),
                offset: Offset(x, x.abs() * 0.06),
                child: Transform.rotate(
                  angle: _lean * _tilt * (x / _width).clamp(-1.4, 1.4),
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      child!,
                      if (x != 0)
                        Positioned(
                          top: 76,
                          left: swipe == Swipe.interest ? 20 : null,
                          right: swipe == Swipe.pass ? 20 : null,
                          child: ExcludeSemantics(
                            child: Opacity(
                              opacity: Curves.easeIn.transform(progress),
                              child: Transform.scale(
                                scale: 0.8 + 0.2 * progress,
                                child: swipe == Swipe.interest
                                    ? widget.interestStamp
                                    : widget.passStamp,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
