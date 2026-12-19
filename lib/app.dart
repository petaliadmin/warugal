import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/router/routes.dart';
import 'core/theme/app_text.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/notice_host.dart';
import 'domain/localized.dart';
import 'live_sync.dart';
import 'state/app_scope.dart';

class WarugalApp extends StatefulWidget {
  const WarugalApp({super.key, required this.state, this.initialRoute});

  final AppState state;

  /// Écran de départ ; l'ouverture par défaut.
  final String? initialRoute;

  @override
  State<WarugalApp> createState() => _WarugalAppState();
}

class _WarugalAppState extends State<WarugalApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late bool _signedIn = widget.state.account.signedIn;
  bool _suspended = false;
  StreamSubscription<String?>? _opened;

  @override
  void initState() {
    super.initState();
    widget.state.account.addListener(_followAccount);
    _suspended = widget.state.session.suspended;
    widget.state.session.addListener(_followSuspension);
    _opened = widget.state.openedFromPush.listen(_openFromPush);
  }

  @override
  void dispose() {
    widget.state.account.removeListener(_followAccount);
    widget.state.session.removeListener(_followSuspension);
    unawaited(_opened?.cancel());
    super.dispose();
  }

  /// Après le prochain rendu, qu'on force : un écran immobile n'en
  /// demanderait aucun, et la navigation attendrait indéfiniment.
  void _afterFrame(VoidCallback action) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => action())
      ..ensureVisualUpdate();
  }

  /// Une notification touchée ouvre l'échange concerné, ou les messages.
  void _openFromPush(String? exchangeId) {
    _afterFrame(() {
      final navigator = _navigator.currentState;
      if (navigator == null || !widget.state.account.signedIn) return;
      final known =
          exchangeId != null &&
          widget.state.conversations.byId(exchangeId) != null;
      navigator.pushNamedAndRemoveUntil(Routes.messages, (_) => false);
      if (known) {
        navigator.pushNamed(Routes.conversation, arguments: exchangeId);
      }
    });
  }

  /// Un compte suspendu n'a plus accès qu'à l'écran qui l'explique.
  void _followSuspension() {
    final suspended = widget.state.session.suspended;
    final now = !_suspended && suspended;
    _suspended = suspended;
    if (!now) return;
    _afterFrame(() {
      _navigator.currentState?.pushNamedAndRemoveUntil(
        Routes.suspended,
        (_) => false,
      );
    });
  }

  /// Une connexion expirée ramène à l'accueil, quel que soit l'écran.
  void _followAccount() {
    final signedIn = widget.state.account.signedIn;
    final left = _signedIn && !signedIn;
    _signedIn = signedIn;
    if (!left) return;
    _afterFrame(() {
      _navigator.currentState?.pushNamedAndRemoveUntil(
        Routes.welcome,
        (_) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: widget.state,
    child: ListenableBuilder(
      listenable: widget.state.session,
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigator,
        title: 'Warugal',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: Locale(widget.state.session.language.name),
        supportedLocales: [
          for (final language in AppLanguage.values) Locale(language.name),
        ],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: widget.state.session.suspended
            ? Routes.suspended
            : widget.initialRoute ?? Routes.opening,
        onGenerateRoute: onGenerateRoute,
        onGenerateInitialRoutes: (name) => [
          onGenerateRoute(RouteSettings(name: name)),
        ],
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          // Au-delà, les boutons débordent des petits écrans.
          maxScaleFactor: 1.4,
          child: DefaultTextStyle(
            style: AppText.body(),
            child: NoticeHost(
              state: widget.state,
              child: LiveSync(state: widget.state, child: child!),
            ),
          ),
        ),
      ),
    ),
  );
}
