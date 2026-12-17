import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Zone tactile de l'app : légère contraction au toucher, anneau au clavier,
/// rôle de bouton pour les lecteurs d'écran.
class Tappable extends StatefulWidget {
  const Tappable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.toggled,
    this.selected,
    this.focusRadius = 8,
  });

  final VoidCallback? onTap;
  final Widget child;

  /// Libellé accessible, requis quand l'enfant n'a pas de texte.
  final String? label;

  /// État d'un interrupteur ; nul pour un bouton simple.
  final bool? toggled;
  final bool? selected;
  final double focusRadius;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _pressed = false;
  bool _focused = false;

  void _press(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MergeSemantics(
      child: Semantics(
        button: widget.toggled == null,
        toggled: widget.toggled,
        selected: widget.selected,
        enabled: enabled,
        label: widget.label,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: SystemMouseCursors.click,
          onShowFocusHighlight: (value) => setState(() => _focused = value),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => widget.onTap?.call(),
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapDown: enabled ? (_) => _press(true) : null,
            onTapUp: enabled ? (_) => _press(false) : null,
            onTapCancel: enabled ? () => _press(false) : null,
            child: AnimatedScale(
              scale: _pressed ? 0.96 : 1,
              duration: const Duration(milliseconds: 120),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.focusRadius),
                  border: _focused
                      ? Border.all(color: AppColors.saffron, width: 3)
                      : null,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
