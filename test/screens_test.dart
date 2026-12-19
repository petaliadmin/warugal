import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/app.dart';
import 'package:warugal/core/router/routes.dart';
import 'package:warugal/data/device.dart';
import 'package:warugal/domain/failure.dart';
import 'package:warugal/domain/localized.dart';
import 'package:warugal/domain/profile.dart';
import 'package:warugal/features/me/profile_edit_screens.dart';
import 'package:warugal/features/meet/interest_screens.dart';
import 'package:warugal/features/meet/swipe_card.dart';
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
  Device device = const Device(),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final state = AppState(
    session: Session(language: language),
    device: device,
  );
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

  testWidgets('une photo choisie remplace aussitôt l’illustration', (
    tester,
  ) async {
    final state = await open(
      tester,
      Routes.myPhoto,
      device: const Device(photos: _Gallery()),
    );
    expect(find.byType(Image), findsNothing);
    await tester.tap(find.text('Choisir dans la galerie'));
    await settle(tester);
    expect(state.session.newPhoto, isNotNull);
    expect(find.byType(Image), findsWidgets);
    expect(find.text('Retirer ma photo'), findsOneWidget);
    await tester.tap(find.text('Retirer ma photo'));
    await settle(tester);
    expect(state.session.newPhoto, isNull);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('accepter un intérêt reçu ouvre l’accord', (tester) async {
    final state = await open(tester, Routes.interests);
    expect(find.text('Reçus · 1'), findsOneWidget);
    await tester.tap(find.text('Accepter'));
    await settle(tester);
    expect(state.interests.waiting, 0);
    expect(find.byType(BothSaidYesScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('les intérêts envoyés montrent leur état', (tester) async {
    await open(tester, Routes.interests);
    await tester.tap(find.text('Envoyés'));
    await settle(tester);
    expect(find.textContaining('En attente de réponse'), findsOneWidget);
    expect(find.text('Sans suite'), findsOneWidget);
    await tester.tap(find.text('Retirer').first);
    await settle(tester);
    expect(find.textContaining('En attente de réponse'), findsNothing);
  });

  testWidgets('se déconnecter ramène à l’accueil', (tester) async {
    final state = await open(tester, Routes.me);
    await state.account.verify('123456');
    await tester.ensureVisible(find.text('Se déconnecter'));
    await tester.tap(find.text('Se déconnecter'));
    await settle(tester);
    expect(state.account.signedIn, isFalse);
  });

  testWidgets('un message à l’équipe part et le confirme', (tester) async {
    await open(tester, Routes.contact);
    await tester.enterText(find.byType(EditableText), 'Le code SMS tarde.');
    await tester.pump();
    await tester.tap(find.text('Envoyer'));
    await settle(tester);
    expect(find.text('Merci, votre message est bien arrivé.'), findsOneWidget);
  });

  testWidgets('le profil se modifie après l’inscription', (tester) async {
    final state = await open(tester, Routes.editProfile);
    await tester.enterText(
      find.byType(EditableText).at(1),
      'Infirmière à Thiès',
    );
    await tester.ensureVisible(find.text('Oui, divorcé(e)'));
    await tester.tap(find.text('Oui, divorcé(e)'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await settle(tester);
    expect(state.session.occupation, 'Infirmière à Thiès');
    expect(state.session.status, MaritalStatus.divorced);
  });

  testWidgets('un compte suspendu ne voit que l’écran qui l’explique', (
    tester,
  ) async {
    final state = await open(tester, Routes.meet);
    state.check(Failure.suspended);
    expect(state.session.suspended, isTrue);
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    final texts = tester
        .widgetList<RichText>(find.byType(RichText, skipOffstage: false))
        .map((t) => t.text.toPlainText())
        .take(12)
        .join(' | ');
    expect(
      find.byType(SuspendedScreen, skipOffstage: false),
      findsOneWidget,
      reason: texts,
    );
    expect(
      find.text('Votre compte est suspendu'),
      findsOneWidget,
      reason: texts,
    );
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

  testWidgets('glisser répond, hésiter ramène la carte', (tester) async {
    final state = await open(tester, Routes.meet);
    final card = find.byType(SwipeCard);
    await tester.timedDrag(
      card,
      const Offset(-60, 0),
      const Duration(milliseconds: 600),
    );
    await settle(tester);
    expect(state.proposals.position, 1);
    await tester.timedDrag(
      card,
      const Offset(-220, 0),
      const Duration(milliseconds: 300),
    );
    await settle(tester);
    expect(state.proposals.position, 2);

    await tester.tap(find.bySemanticsLabel('Revoir le profil passé'));
    await settle(tester);
    expect(state.proposals.position, 1);

    await tester.timedDrag(
      card,
      const Offset(220, 0),
      const Duration(milliseconds: 300),
    );
    // La carte sort, puis l'écran suivant s'ouvre.
    await settle(tester);
    await settle(tester);
    await tester.tap(find.text('Annuler mon intérêt'));
    await settle(tester);
    await settle(tester);
    expect(state.proposals.position, 1);
    expect(find.text('Passer'), findsOneWidget);
  });

  testWidgets('le numéro est vérifié, au Sénégal par défaut', (tester) async {
    final state = await open(tester, Routes.phone);
    expect(find.text('+221'), findsOneWidget);
    await tester.tap(find.text('Recevoir le code'));
    await settle(tester);
    expect(find.text('Écrivez votre numéro de téléphone.'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), '77abc123');
    await tester.tap(find.text('Recevoir le code'));
    await settle(tester);
    expect(find.text('Il manque des chiffres.'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), '771234567');
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, '77 123 45 67');
    await tester.tap(find.text('Recevoir le code'));
    await settle(tester);
    expect(state.account.phone.e164, '+221771234567');
    expect(find.text('Code à 6 chiffres'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, '123456');
    await settle(tester);
    await settle(tester);
    expect(find.text('Une femme'), findsOneWidget);
  });

  testWidgets('choisir un autre pays', (tester) async {
    final state = await open(tester, Routes.phone);
    await tester.tap(find.text('+221'));
    await settle(tester);
    await tester.enterText(find.byType(EditableText), 'ital');
    await tester.pump();
    await tester.tap(find.text('Italie'));
    await settle(tester);
    expect(state.account.country.iso, 'IT');
    expect(find.text('+39'), findsOneWidget);
  });
}

/// Galerie qui renvoie toujours la même image : un pixel PNG.
class _Gallery implements PhotoSource {
  const _Gallery();

  @override
  Future<Uint8List?> pick({required bool camera, bool front = true}) async =>
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      );
}
