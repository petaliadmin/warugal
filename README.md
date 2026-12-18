# Warugal

Application mobile de rencontre musulmane sérieuse, avec le mariage pour but.
Flutter, Android et iOS, en français et en anglais.

![Les écrans de l'application](docs/ecrans.png)

> **Phase actuelle.** Sans réglage, l'app tourne avec des données fictives. Avec
> `API_URL`, elle utilise le [backend](backend/README.md) NestJS et Supabase :
> connexion par SMS, profils du jour, intérêts et messages écrits.

## Lancer l'application

Prérequis : Flutter 3.47 ou plus récent (testé avec 3.50.3).

```bash
flutter pub get
flutter run                                              # données fictives
flutter run --dart-define=API_URL=http://10.0.2.2:3000   # API locale, émulateur
```

```bash
flutter analyze
flutter test
flutter build apk --release
```

L'intégration continue fait de même à chaque envoi sur `main` et met l'APK à
disposition dans l'onglet *Actions* (`warugal-apk`). Il utilise l'API ; pour
la démonstration sans serveur, lancer `flutter run` sans `API_URL`.
Elle le dépose aussi dans Google Drive, une fois le
[script de dépôt](tool/drive/README.md) installé.

En développement, un appui long sur le logo de l'écran « Langue » ouvre la
liste de tous les écrans.

## Organisation

| Dossier | Rôle |
| --- | --- |
| `lib/domain` | Modèles et règles, sans dépendance à Flutter (`journey.dart` : étapes du parcours) |
| `lib/data` | Contrats des dépôts, version fictive, et version `api/` |
| `backend` | API NestJS |
| `supabase/migrations` | Schéma de la base |
| `lib/state` | État : membre, profils du jour, échanges |
| `lib/core/theme` | Couleurs et styles de texte |
| `lib/core/painting` | Logo, icônes, pagne, personnages et scènes, dessinés en vectoriel |
| `lib/core/widgets` | Composants partagés |
| `lib/core/l10n` | Textes. Un texte oublié dans une langue empêche la compilation |
| `lib/features` | Écrans, par étape du parcours |

Les illustrations sont dessinées par le code : aucune image à télécharger,
nettes sur tous les écrans, et animables.

## Données fictives ou serveur

Les écrans ne connaissent que les contrats de `lib/data/repositories.dart`.
`AppState()` y met des données fictives, `AppState.connected(url)` l'API. La
variable `API_URL` du dépôt GitHub (Settings, Variables, Actions) remplace
l'adresse de l'API inscrite dans l'APK, `https://warugal-api.vercel.app`.

Avec l'API, ce que le serveur ne gère pas encore est masqué : vocaux, photos
envoyées, contrôle d'identité et wali. Les portraits restent des illustrations.

Les pays et formats de numéros viennent de libphonenumber, comme côté serveur
(`tool/countries/generate.js`).

## Règle de visibilité des photos

La photo d'un membre est visible par tous les membres vérifiés. S'il choisit de
la flouter, lui seul décide à qui la montrer, une personne à la fois. Le serveur
tient cet accord. Quand les vraies photos arriveront, il devra n'envoyer que
l'image floutée : un flou posé seulement par l'app se contourne.

## Ce qui est simulé avec les données fictives

- Code SMS, vérification d'identité, invitation du wali.
- Messages vocaux et lecture à voix haute : le micro et le son ne sont pas
  utilisés, aucune permission n'est demandée.
- Réponses du partenaire, notifications, signalements.
- Rien n'est enregistré : tout repart à zéro à la fermeture.

## Avant toute publication

- Clé de signature Android : la version `release` utilise la clé de débogage.
- Identifiant `com.petaliadmin.warugal` : définitif après la première
  publication.
- Les promesses de l'interface (pièce effacée, équipe de modération) doivent être tenues par le serveur et l'organisation.
- Consentement explicite au traitement des données religieuses, et blocage des
  mineurs exigé par Google Play pour les applications de rencontre.

## Polices

Figtree et Reem Kufi, sous licence SIL Open Font (voir `assets/fonts`).
