# Warugal

Application mobile de rencontre musulmane sérieuse, avec le mariage pour but.
Flutter, Android et iOS, en français et en anglais.

![Les écrans de l'application](docs/ecrans.png)

> **Phase actuelle : maquette fonctionnelle.** Tous les écrans et parcours
> marchent, avec des données fictives. Il n'y a ni serveur, ni compte réel, ni
> enregistrement audio.

## Lancer l'application

Prérequis : Flutter 3.47 ou plus récent (testé avec 3.50.3).

```bash
flutter pub get
flutter run
```

```bash
flutter analyze
flutter test
flutter build apk --release
```

L'intégration continue fait de même à chaque envoi sur `main` et met l'APK à
disposition dans l'onglet *Actions* (`warugal-apk`).
Elle le dépose aussi dans Google Drive, une fois le
[script de dépôt](tool/drive/README.md) installé.

En développement, un appui long sur le logo de l'écran « Langue » ouvre la
liste de tous les écrans.

## Organisation

| Dossier | Rôle |
| --- | --- |
| `lib/domain` | Modèles et règles, sans dépendance à Flutter (`journey.dart` : étapes du parcours) |
| `lib/data` | Contrats des dépôts et leur version fictive |
| `lib/state` | État : membre, profils du jour, échanges |
| `lib/core/theme` | Couleurs et styles de texte |
| `lib/core/painting` | Logo, icônes, pagne, personnages et scènes, dessinés en vectoriel |
| `lib/core/widgets` | Composants partagés |
| `lib/core/l10n` | Textes. Un texte oublié dans une langue empêche la compilation |
| `lib/features` | Écrans, par étape du parcours |

Les illustrations sont dessinées par le code : aucune image à télécharger,
nettes sur tous les écrans, et animables.

## Brancher un serveur

Écrire deux classes qui respectent `ProfileRepository` et
`ConversationRepository` (`lib/data/repositories.dart`), puis les passer à
`AppState`. Les écrans ne changent pas.

## Règle de visibilité des photos

La photo d'un membre est visible par tous les membres vérifiés. S'il choisit de
la flouter, lui seul décide à qui la montrer, une personne à la fois. Le serveur
devra appliquer cette règle et n'envoyer que l'image floutée : un flou posé
seulement par l'app se contourne.

## Ce qui est simulé

- Code SMS, vérification d'identité, invitation du wali.
- Messages vocaux et lecture à voix haute : le micro et le son ne sont pas
  utilisés, aucune permission n'est demandée.
- Réponses du partenaire, notifications, signalements.
- Blocage des captures d'écran, annoncé quand une photo floutée est montrée.
- Rien n'est enregistré : tout repart à zéro à la fermeture.

## Avant toute publication

- Clé de signature Android : la version `release` utilise la clé de débogage.
- Identifiant `com.petaliadmin.warugal` : définitif après la première
  publication.
- Les promesses de l'interface (pièce effacée, captures bloquées, équipe de
  modération) doivent être tenues par le serveur et l'organisation.
- Consentement explicite au traitement des données religieuses, et blocage des
  mineurs exigé par Google Play pour les applications de rencontre.
- Règles du parcours (`advanceJourney`) à imposer aussi côté serveur.

## Polices

Figtree et Reem Kufi, sous licence SIL Open Font (voir `assets/fonts`).
