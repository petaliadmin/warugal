import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/router/routes.dart';
import 'core/theme/app_text.dart';
import 'core/theme/app_theme.dart';
import 'domain/localized.dart';
import 'state/app_scope.dart';

class WarugalApp extends StatelessWidget {
  const WarugalApp({super.key, required this.state, this.initialRoute});

  final AppState state;

  /// Écran de départ ; l'ouverture par défaut.
  final String? initialRoute;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: ListenableBuilder(
      listenable: state.session,
      builder: (context, _) => MaterialApp(
        title: 'Warugal',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: Locale(state.session.language.name),
        supportedLocales: [
          for (final language in AppLanguage.values) Locale(language.name),
        ],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: initialRoute ?? Routes.opening,
        onGenerateRoute: onGenerateRoute,
        onGenerateInitialRoutes: (name) => [
          onGenerateRoute(RouteSettings(name: name)),
        ],
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          // Au-delà, les boutons débordent des petits écrans.
          maxScaleFactor: 1.4,
          child: DefaultTextStyle(style: AppText.body(), child: child!),
        ),
      ),
    ),
  );
}
