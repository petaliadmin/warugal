import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../state/app_scope.dart';
import '../painting/app_icon.dart';
import '../painting/figures.dart';
import '../painting/scenes.dart';
import '../theme/app_colors.dart';
import 'app_label.dart';

/// Photo de profil, floutée de [blur] pixels (0 = nette).
///
/// Le flou est agrandi légèrement pour masquer ses bords transparents.
class Portrait extends StatelessWidget {
  const Portrait(
    this.style, {
    super.key,
    this.label,
    this.width = double.infinity,
    required this.height,
    this.focusY = 0.3,
    this.blur = 0,
    this.zoom = 1,
    this.transition = Duration.zero,
    this.curve = Curves.ease,
  });

  final PortraitStyle style;
  final String? label;
  final double width;
  final double height;

  /// Position verticale du cadrage : 0 en haut, 1 en bas.
  final double focusY;
  final double blur;
  final double zoom;

  /// Durée du passage entre flou et net.
  final Duration transition;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final alignment = Alignment(0, focusY * 2 - 1);
    final illustration = Illustration(
      PortraitScene(style),
      label: label,
      width: width,
      height: height,
      alignment: alignment,
    );
    final photo = style.picture;
    final picture = photo == null
        ? illustration
        : _Photo(
            photo.provider(blurred: blur > 0),
            label: label,
            width: width,
            height: height,
            alignment: alignment,
            fallback: illustration,
          );
    if (blur == 0 && transition == Duration.zero && zoom == 1) return picture;
    return ClipRect(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: blur),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : transition,
        curve: curve,
        child: picture,
        builder: (context, sigma, child) => Transform.scale(
          scale: zoom,
          child: ImageFiltered(
            enabled: sigma > 0.05,
            imageFilter: ui.ImageFilter.blur(
              sigmaX: sigma,
              sigmaY: sigma,
              tileMode: TileMode.decal,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Vraie photo, en fondu sur l'illustration ; l'illustration reste si le
/// téléchargement échoue (réseau coupé, photo retirée).
class _Photo extends StatelessWidget {
  const _Photo(
    this.image, {
    required this.label,
    required this.width,
    required this.height,
    required this.alignment,
    required this.fallback,
  });

  final ImageProvider image;
  final String? label;
  final double width;
  final double height;
  final Alignment alignment;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => Semantics(
    image: label != null,
    label: label,
    child: SizedBox(
      width: width,
      height: height,
      child: Image(
        image: image,
        fit: BoxFit.cover,
        alignment: alignment,
        width: width,
        height: height,
        // La version floue est minuscule : le filtrage lisse ses pixels.
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
        frameBuilder: (context, child, frame, synchronous) {
          if (synchronous) return child;
          return Stack(
            fit: StackFit.passthrough,
            children: [
              ExcludeSemantics(child: fallback),
              AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                child: child,
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Portrait rond.
class Avatar extends StatelessWidget {
  const Avatar(
    this.style, {
    super.key,
    this.label,
    this.size = 56,
    this.blur = 0,
  });

  final PortraitStyle style;
  final String? label;
  final double size;
  final double blur;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Portrait(
      style,
      label: label,
      width: size,
      height: size,
      focusY: 0.45,
      blur: blur,
      zoom: blur > 0 ? 1.2 : 1,
    ),
  );
}

/// Rappelle que le flou est le choix de la personne.
class BlurredTag extends StatelessWidget {
  const BlurredTag({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(WarugalIcons.blurredPhoto, size: 22),
          const SizedBox(width: 8),
          AppLabel(
            context.s.blurredByChoice,
            size: 15,
            weight: FontWeight.w600,
          ),
        ],
      ),
    ),
  );
}
