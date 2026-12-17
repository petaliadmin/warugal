import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../domain/failure.dart';
import '../../state/app_scope.dart';
import '../motion/entrance.dart';
import '../painting/app_icon.dart';
import '../theme/app_colors.dart';
import 'app_label.dart';

/// Affiche quelques secondes, au-dessus de tout écran, ce qui a empêché une
/// action d'aboutir.
class NoticeHost extends StatefulWidget {
  const NoticeHost({super.key, required this.state, required this.child});

  final AppState state;
  final Widget child;

  static const duration = Duration(seconds: 5);

  @override
  State<NoticeHost> createState() => _NoticeHostState();
}

class _NoticeHostState extends State<NoticeHost> {
  Timer? _timer;

  ValueNotifier<Failure?> get _notice => widget.state.notice;

  @override
  void initState() {
    super.initState();
    _notice.addListener(_restart);
  }

  void _restart() {
    _timer?.cancel();
    if (_notice.value == null) return;
    _timer = Timer(NoticeHost.duration, () => _notice.value = null);
  }

  @override
  void dispose() {
    _notice.removeListener(_restart);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      ValueListenableBuilder(
        valueListenable: _notice,
        builder: (context, failure, _) => failure == null
            ? const SizedBox()
            : Positioned(
                left: 16,
                right: 16,
                top: 12 + MediaQuery.paddingOf(context).top,
                child: SlideUp(
                  key: ValueKey(failure),
                  seconds: 0.25,
                  child: GestureDetector(
                    onTap: () => _notice.value = null,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.kola,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            failure == Failure.offline
                                ? WarugalIcons.offline
                                : WarugalIcons.report,
                            size: 28,
                            color: AppColors.white,
                            accent: AppColors.white,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppLabel(
                              context.s.failure(failure),
                              weight: FontWeight.w600,
                              color: AppColors.white,
                              liveRegion: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    ],
  );
}
