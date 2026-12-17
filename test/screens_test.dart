import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/app.dart';
import 'package:warugal/core/router/routes.dart';
import 'package:warugal/domain/localized.dart';
import 'package:warugal/domain/profile.dart';
import 'package:warugal/state/app_scope.dart';
import 'package:warugal/state/session.dart';

/// Ouvre [route] et échoue au moindre débordement ou à la moindre exception.
Future<AppState> open(
  WidgetTester tester,
  String route, {
  Size size = const Size(390, 844),
  AppLanguage language = AppLanguage.fr,
  Gender gender = Gender.woman,
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final state = AppState(session: Session(language: language));
  await state.chooseGender(gender);
  await tester.pumpWidget(
    WarugalApp(key: UniqueKey(), state: state, initialRoute: route),
  );
  await tester.pump(const Duration(seconds: 3));
  return state;
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  final variants = [
    ('référence, français', const Size(390, 844), AppLanguage.fr, 1.0),
    ('petit écran, anglais', const Size(320, 568), AppLanguage.en, 1.0),
    ('texte agrandi', const Size(360, 720), AppLanguage.fr, 1.4),
    ('tablette', const Size(800, 1280), AppLanguage.fr, 1.0),
  ];
  for (final (name, size, language, scale) in variants) {
    for (final gender in Gender.values) {
      testWidgets('tous les écrans, $name, ${gender.name}', (tester) async {
        for (final route in Routes.all) {
          await open(
            tester,
            route,
            size: size,
            language: language,
            gender: gender,
            textScale: scale,
          );
          expect(tester.takeException(), isNull, reason: route);
        }
        // Laisse finir les minuteries de l'ouverture.
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  }

  testWidgets('passer trois profils mène à la fin de journée', (tester) async {
    await open(tester, Routes.meet);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Passer'));
      await settle(tester);
    }
    expect(find.text('Passer'), findsNothing);
    expect(find.textContaining('Trois profils par jour'), findsOneWidget);
  });

  testWidgets('écrire un message l’ajoute à la conversation', (tester) async {
    await open(tester, Routes.conversation);
    expect(find.text('Parler'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Barakallah');
    await tester.pump();
    expect(find.text('Parler'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Envoyer'));
    await settle(tester);
    expect(find.text('Barakallah'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('la langue change toute l’interface', (tester) async {
    final state = await open(tester, Routes.messages);
    state.session.setLanguage(AppLanguage.en);
    await settle(tester);
    expect(
      find.textContaining('You are talking to two people'),
      findsOneWidget,
    );
  });
}
