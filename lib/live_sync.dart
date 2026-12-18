import 'dart:async';

import 'package:flutter/widgets.dart';

import 'state/app_scope.dart';

/// Tient l'app à jour tant qu'elle est à l'écran, sans user la batterie ni le
/// forfait en arrière-plan.
///
/// Une interrogation régulière suffit pour deux échanges au plus ; une
/// notification reçue déclenche aussitôt une mise à jour.
class LiveSync extends StatefulWidget {
  const LiveSync({super.key, required this.state, required this.child});

  final AppState state;
  final Widget child;

  static const period = Duration(seconds: 10);

  @override
  State<LiveSync> createState() => _LiveSyncState();
}

class _LiveSyncState extends State<LiveSync> with WidgetsBindingObserver {
  Timer? _timer;
  StreamSubscription<Object?>? _pushes;
  bool _running = false;
  int _ticks = 0;
  int _day = DateTime.now().toUtc().day;

  @override
  void initState() {
    super.initState();
    if (!widget.state.connected) return;
    WidgetsBinding.instance.addObserver(this);
    _pushes = widget.state.pushes.listen((_) {
      _ticks = 0;
      unawaited(_sync());
    });
    _start();
  }

  void _start() => _timer ??= Timer.periodic(LiveSync.period, (_) => _sync());

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) {
      _start();
      unawaited(_sync());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _sync() async {
    final state = widget.state;
    // Un réseau lent ne doit pas empiler les demandes.
    if (_running || !state.account.signedIn) return;
    _running = true;
    try {
      if (!state.proposals.loaded) {
        await state.reloadProposals();
        return;
      }
      await state.conversations.refresh();
      // Les intérêts changent moins vite : une fois sur trois suffit.
      if (_ticks++ % 3 == 0) await state.reloadInterests();
      final day = DateTime.now().toUtc().day;
      if (day != _day && await state.reloadProposals() == null) _day = day;
    } finally {
      _running = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_pushes?.cancel());
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
