import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/motion/timeline.dart';
import '../../core/painting/app_icon.dart' show diamondPath;
import '../../core/painting/logo.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../domain/journey.dart';
import '../../state/app_scope.dart';
import '../chat/conversation_screen.dart';

/// Fiançailles : le pagne est entier, les losanges tombent.
class EngagedScreen extends StatelessWidget {
  const EngagedScreen({super.key});

  void _engage(BuildContext context, String? id) {
    final conversations = context.app.conversations;
    final conversation = conversations.byId(id ?? '');
    if (conversation?.stage == JourneyStage.families) {
      conversations.advance(conversation!.id, JourneyStage.engaged);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final id = currentConversation(context)?.id;
    final partner = app.profile(id);
    final scale = heroScale(context);
    return AppPage(
      background: AppColors.kola,
      dark: true,
      child: FillColumn(
        safeTop: false,
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          SizedBox(
            height: 376 * scale,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 400,
                  child: FallingDiamonds(),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 130 * scale,
                  child: Center(
                    child: WarugalMark(
                      width: 210 * scale,
                      height: 193 * scale,
                      animated: true,
                      colors: const (
                        AppColors.thread,
                        AppColors.saffron,
                        AppColors.indigo,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Headline(
                    s.congratulations(app.session.firstName, partner.firstName),
                    size: 42,
                    color: AppColors.white,
                    align: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  AppLabel(
                    s.engagedBody,
                    size: 19,
                    color: AppColors.white,
                    align: TextAlign.center,
                  ),
                  const Spacer(),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    s.keepCloth,
                    background: AppColors.saffron,
                    foreground: AppColors.indigo,
                    onTap: () {
                      _engage(context, id);
                      context.backTo(Routes.journey, arguments: id);
                    },
                  ),
                  const SizedBox(height: 4),
                  TextAction(
                    s.closeBoth,
                    color: AppColors.white,
                    onTap: () => context.goHome(
                      app.connected ? Routes.me : Routes.welcome,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pluie de losanges, jouée une seule fois.
class FallingDiamonds extends StatelessWidget {
  const FallingDiamonds({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Timeline(
      seconds: 2.6,
      builder: (context, time) => CustomPaint(painter: _DiamondRain(time)),
    ),
  );
}

class _DiamondRain extends CustomPainter {
  const _DiamondRain(this.time);

  final double time;

  static const _diamonds = [
    (30.0, 60.0, 12.0), (88.0, 150.0, 9.0), (60.0, 250.0, 14.0), //
    (140.0, 70.0, 10.0), (205.0, 40.0, 13.0), (262.0, 110.0, 9.0),
    (330.0, 56.0, 14.0), (362.0, 160.0, 10.0), (336.0, 262.0, 12.0),
    (24.0, 350.0, 9.0), (368.0, 350.0, 9.0), (118.0, 300.0, 8.0),
    (282.0, 300.0, 8.0),
  ];
  static const _colors = [
    AppColors.saffron,
    AppColors.kolaLight,
    AppColors.thread,
    Color(0xFF8C9BEF),
  ];
  static const _fall = Cubic(0.3, 0.7, 0.4, 1);

  @override
  void paint(Canvas canvas, Size size) {
    final stretch = size.width / 390;
    for (final (i, (x, y, r)) in _diamonds.indexed) {
      final t = _fall.transform(
        interval(time, (i % 7) * 0.09, 1.1 + (i % 5) * 0.22),
      );
      final color = _colors[i % _colors.length];
      canvas
        ..save()
        ..translate(x * stretch, y - 420 * (1 - t))
        ..rotate(-math.pi / 2 * (1 - t))
        ..drawPath(
          diamondPath(0, 0, (r * 0.8).roundToDouble(), r),
          Paint()..color = color.withValues(alpha: t),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_DiamondRain old) => old.time != time;
}

/// Clore un échange avec un message, pour que personne ne reste sans réponse.
class FarewellScreen extends StatefulWidget {
  const FarewellScreen({super.key});

  @override
  State<FarewellScreen> createState() => _FarewellScreenState();
}

class _FarewellScreenState extends State<FarewellScreen> {
  int _choice = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final id = currentConversation(context)?.id;
    return DetailPage(
      title: s.farewellTitle,
      body: [
        AppLabel.muted(s.farewellBody),
        for (final (i, text) in s.farewells(app.session.gender).indexed)
          Tappable(
            onTap: () => setState(() => _choice = i),
            selected: i == _choice,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: i == _choice ? AppColors.thread : AppColors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: i == _choice ? AppColors.indigo : AppColors.line,
                  width: 2,
                ),
              ),
              child: AppLabel(text),
            ),
          ),
      ],
      footer: [
        PrimaryButton(
          s.sendAndStop,
          background: AppColors.kola,
          onTap: () async {
            final farewell = s.farewells(app.session.gender)[_choice];
            final failure = id == null
                ? null
                : await app.conversations.close(id, farewell: farewell);
            if (app.check(failure) && context.mounted) {
              context.goHome(Routes.messages);
            }
          },
        ),
        TextAction(s.keepGoing, onTap: context.back),
      ],
    );
  }
}
