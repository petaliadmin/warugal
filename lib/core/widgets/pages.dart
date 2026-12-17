import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../state/app_scope.dart';
import '../painting/app_icon.dart';
import '../painting/weaving.dart';
import '../router/navigation.dart';
import '../theme/app_colors.dart';
import 'app_label.dart';
import 'buttons.dart';
import 'headline.dart';
import 'tappable.dart';

/// Fond d'écran : couleur, style de barre d'état, largeur bornée sur tablette.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.background = AppColors.white,
    this.dark = false,
    required this.child,
  });

  final Color background;

  /// Fond sombre : la barre d'état passe en clair.
  final bool dark;
  final Widget child;

  static const maxWidth = 480.0;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    child: ColoredBox(
      color: background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    ),
  );
}

/// Colonne qui remplit l'écran et défile si le contenu est plus haut.
///
/// Les [Spacer] et [Expanded] fonctionnent à l'intérieur tant que le contenu
/// tient à l'écran.
class FillColumn extends StatelessWidget {
  const FillColumn({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.safeTop = true,
  });

  final List<Widget> children;
  final EdgeInsets padding;

  /// Ajoute l'encoche au retrait du haut. Faux quand une image la recouvre.
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
              minHeight: constraints.maxHeight,
            ),
            child: IntrinsicHeight(
              child: Padding(
                padding:
                    padding +
                    EdgeInsets.only(
                      top: safeTop ? insets.top : 0,
                      bottom: keyboard > 0 ? 0 : insets.bottom,
                    ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Insère [gap] pixels entre les éléments.
List<Widget> spaced(double gap, List<Widget> children) => [
  for (final (i, child) in children.indexed) ...[
    if (i > 0) SizedBox(height: gap),
    child,
  ],
];

class BackAction extends StatelessWidget {
  const BackAction({super.key, this.background, this.onTap});

  final Color? background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconAction(
    WarugalIcons.back,
    label: context.s.back,
    background: background,
    onTap: onTap ?? context.back,
  );
}

/// Une question par écran : bande de progression, titre, réponse, action.
class QuestionPage extends StatelessWidget {
  const QuestionPage({
    super.key,
    required this.step,
    required this.title,
    this.subtitle,
    required this.body,
    this.actions = const [],
    this.fillBody = false,
  });

  static const steps = 8;

  final int step;
  final String title;
  final String? subtitle;
  final List<Widget> body;
  final List<Widget> actions;

  /// [body] contient un [Expanded] et occupe seul la hauteur libre.
  final bool fillBody;

  @override
  Widget build(BuildContext context) => AppPage(
    child: FillColumn(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      children: [
        Transform.translate(
          offset: const Offset(-12, 0),
          child: const Align(
            alignment: Alignment.centerLeft,
            child: BackAction(),
          ),
        ).withTrailing(const ListenButton()),
        const SizedBox(height: 16),
        ProgressBand(
          done: step,
          total: steps,
          label: context.s.stepOf(step, steps),
        ),
        const SizedBox(height: 28),
        Headline(title),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 8),
          AppLabel.muted(subtitle),
        ],
        const SizedBox(height: 24),
        ...body,
        if (actions.isNotEmpty) ...[
          if (!fillBody) ...[const Spacer(), const SizedBox(height: 12)],
          ...spaced(4, actions),
        ],
      ],
    ),
  );
}

extension on Widget {
  Widget withTrailing(Widget trailing) => Row(
    children: [
      Expanded(child: this),
      trailing,
    ],
  );
}

/// Lit la question à voix haute (simulé tant que les voix ne sont pas
/// enregistrées).
class ListenButton extends StatefulWidget {
  const ListenButton({super.key});

  @override
  State<ListenButton> createState() => _ListenButtonState();
}

class _ListenButtonState extends State<ListenButton> {
  bool _playing = false;

  Future<void> _toggle() async {
    setState(() => _playing = !_playing);
    if (!_playing) return;
    await Future<void>.delayed(const Duration(seconds: 4));
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: _toggle,
    selected: _playing,
    child: Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _playing ? AppColors.saffron : AppColors.thread,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(WarugalIcons.listen),
          const SizedBox(width: 8),
          AppLabel(context.s.listen, size: 16, weight: FontWeight.w600),
        ],
      ),
    ),
  );
}

/// Écran secondaire : retour, titre, contenu, actions en bas.
class DetailPage extends StatelessWidget {
  const DetailPage({
    super.key,
    required this.title,
    required this.body,
    this.footer = const [],
    this.background = AppColors.white,
    this.gap = 12,
    this.bleedFooter,
  });

  final String title;
  final List<Widget> body;
  final List<Widget> footer;
  final Color background;
  final double gap;

  /// Décor collé au bord bas de l'écran, à la place des actions.
  final Widget? bleedFooter;

  static const _side = EdgeInsets.symmetric(horizontal: 24);

  @override
  Widget build(BuildContext context) => AppPage(
    background: background,
    child: FillColumn(
      padding: EdgeInsets.only(top: 16, bottom: bleedFooter == null ? 28 : 0),
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 12),
          child: Align(alignment: Alignment.centerLeft, child: BackAction()),
        ),
        const SizedBox(height: 12),
        Padding(padding: _side, child: Headline(title)),
        const SizedBox(height: 16),
        Padding(
          padding: _side,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: spaced(gap, body),
          ),
        ),
        const Spacer(),
        if (footer.isNotEmpty) ...[
          const SizedBox(height: 12),
          Padding(
            padding: _side,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: spaced(4, footer),
            ),
          ),
        ],
        ?bleedFooter,
      ],
    ),
  );
}

/// Écran porté par une image pleine largeur, puis titre, texte et actions.
class HeroPage extends StatelessWidget {
  const HeroPage({
    super.key,
    required this.image,
    required this.imageHeight,
    this.imageGap = 32,
    required this.title,
    this.titleSize = 36,
    required this.text,
    this.textSize = 19,
    this.textGap = 14,
    this.actions = const [],
    this.background = AppColors.indigo,
    this.foreground = AppColors.thread,
    this.showBack = false,
  });

  /// Construit l'image à la hauteur voulue.
  final Widget Function(double height) image;

  /// Hauteur de l'image sur l'écran de référence (844 px).
  final double imageHeight;
  final double imageGap;
  final String title;
  final double titleSize;
  final String text;
  final double textSize;
  final double textGap;
  final List<Widget> actions;
  final Color background;
  final Color foreground;
  final bool showBack;

  @override
  Widget build(BuildContext context) => AppPage(
    background: background,
    dark: true,
    child: Stack(
      children: [
        FillColumn(
          safeTop: false,
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            image(imageHeight * heroScale(context)),
            SizedBox(height: imageGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Headline(title, size: titleSize, color: foreground),
            ),
            SizedBox(height: textGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AppLabel(text, size: textSize, color: foreground),
            ),
            const Spacer(),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: spaced(4, actions),
              ),
            ),
          ],
        ),
        if (showBack) const FloatingBack(),
      ],
    ),
  );
}

/// Réduit les grandes images sur les petits écrans.
double heroScale(BuildContext context) =>
    (MediaQuery.sizeOf(context).height / 844).clamp(0.6, 1.2);

/// Bouton retour posé sur une image.
class FloatingBack extends StatelessWidget {
  const FloatingBack({super.key});

  @override
  Widget build(BuildContext context) => Positioned(
    left: 12,
    top: 12 + MediaQuery.paddingOf(context).top,
    child: const BackAction(background: AppColors.white),
  );
}
