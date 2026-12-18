import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/router/routes.dart';
import 'domain/localized.dart';
import 'platform/phone.dart';
import 'state/app_scope.dart';
import 'state/session.dart';

/// Adresse de l'API, donnée à la construction :
/// `--dart-define=API_URL=https://api.exemple.com`. Vide : données fictives.
const _apiUrl = String.fromEnvironment('API_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Anglais si le téléphone est en anglais, français sinon.
  final deviceLanguage =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final session = Session(
    language: deviceLanguage == 'en' ? AppLanguage.en : AppLanguage.fr,
  );
  final device = await phoneDevice();
  if (_apiUrl.isEmpty) {
    final state = AppState(session: session, device: device);
    await state.load();
    return runApp(WarugalApp(state: state));
  }
  final state = AppState.connected(
    apiBase(_apiUrl),
    session: session,
    device: device,
  );
  final signedIn = await state.resume();
  runApp(WarugalApp(state: state, initialRoute: signedIn ? Routes.meet : null));
}

/// Ajoute la barre finale, sans laquelle le dernier dossier serait ignoré.
Uri apiBase(String url) => Uri.parse(url.endsWith('/') ? url : '$url/');
