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

  @override
  void initState() {
    super.initState();
    widget.state.account.addListener(_followAccount);
  }

  @override
  void dispose() {
    widget.state.account.removeListener(_followAccount);
    super.dispose();
  }

  /// Une connexion expirée ramène à l'accueil, quel que soit l'écran.
  void _followAccount() {
    final signedIn = widget.state.account.signedIn;
    final left = _signedIn && !signedIn;
    _signedIn = signedIn;
    if (!left) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
        initialRoute: widget.initialRoute ?? Routes.opening,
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
