import 'package:flutter/widgets.dart';

import 'app.dart';
import 'domain/localized.dart';
import 'state/app_scope.dart';
import 'state/session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Anglais si le téléphone est en anglais, français sinon.
  final deviceLanguage =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final state = AppState(
    session: Session(
      language: deviceLanguage == 'en' ? AppLanguage.en : AppLanguage.fr,
    ),
  );
  await state.load();
  runApp(WarugalApp(state: state));
}
