import 'package:flutter/widgets.dart';

import 'routes.dart';

extension AppNavigation on BuildContext {
  NavigatorState get _navigator => Navigator.of(this);

  void push(String route, {Object? arguments}) =>
      _navigator.pushNamed(route, arguments: arguments);

  void replace(String route, {Object? arguments}) =>
      _navigator.pushReplacementNamed(route, arguments: arguments);

  /// Revient à l'un des trois onglets, en oubliant les écrans ouverts.
  void goHome(String tab) =>
      _navigator.pushNamedAndRemoveUntil(tab, (_) => false);

  /// Revient à l'écran précédent, ou à [fallback] si l'app a démarré ici.
  void back({String fallback = Routes.meet}) =>
      _navigator.canPop() ? _navigator.pop() : goHome(fallback);

  /// Revient à [route] si elle est ouverte, sinon l'ouvre depuis l'accueil.
  void backTo(String route, {Object? arguments}) {
    var found = false;
    _navigator.popUntil((r) {
      found = found || r.settings.name == route;
      return found || r.isFirst;
    });
    if (!found) push(route, arguments: arguments);
  }

  /// Identifiant transmis à l'écran, ou celui du premier échange.
  String? get routeId => ModalRoute.of(this)?.settings.arguments as String?;
}
