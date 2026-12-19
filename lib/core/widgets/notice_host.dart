import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../domain/failure.dart';
import '../../state/app_scope.dart';
import '../motion/entrance.dart';
import '../painting/app_icon.dart';
import '../theme/app_colors.dart';
import 'app_label.dart';

/// Affiche quelques secondes, au-dessus de tout écran, ce qui a empêché une
/// action d'aboutir, ou une confirmation.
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

  Timer? _infoTimer;

  ValueNotifier<Failure?> get _notice => widget.state.notice;
  ValueNotifier<String?> get _info => widget.state.info;

  @override
  void initState() {
    super.initState();
    _notice.addListener(_restart);
    _info.addListener(_restartInfo);
  }

  void _restart() {
    _timer?.cancel();
    if (_notice.value == null) return;
    _timer = Timer(NoticeHost.duration, () => _notice.value = null);
  }

  void _restartInfo() {
    _infoTimer?.cancel();
    if (_info.value == null) return;
    _infoTimer = Timer(NoticeHost.duration, () => _info.value = null);
  }

  @override
  void dispose() {
    _notice.removeListener(_restart);
    _info.removeListener(_restartInfo);
    _timer?.cancel();
    _infoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      ValueListenableBuilder(
        valueListenable: _info,
        builder: (context, message, _) => message == null
            ? const SizedBox()
            : Positioned(
                left: 16,
                right: 16,
                bottom: 24 + MediaQuery.paddingOf(context).bottom,
                child: SlideUp(
                  key: ValueKey(message),
                  seconds: 0.25,
                  child: GestureDetector(
                    onTap: () => _info.value = null,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.indigo,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: AppLabel(
                        message,
                        weight: FontWeight.w600,
                        color: AppColors.white,
                        liveRegion: true,
                      ),
                    ),
                  ),
                ),
              ),
      ),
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
