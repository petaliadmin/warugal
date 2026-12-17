# API Warugal

NestJS au-dessus de Supabase. Un monolithe modulaire : un dossier par domaine
(`auth`, `members`, `proposals`, `exchanges`, `reports`).

| Rôle | Choix |
| --- | --- |
| Connexion | Supabase Auth : code à 6 chiffres par SMS, jetons vérifiés avec les clés publiques du projet |
| Données | PostgreSQL de Supabase, schéma privé `app`, RLS activé sans politique : seule l'API y accède |
| Règles | Trois profils par jour, deux échanges à la fois, double accord, photo floue : imposées ici, en transaction |

## Essayer en local, sans compte Supabase

Il faut Node 22 et PostgreSQL 15 ou plus.

```sh
cp .env.example .env          # ajuster DATABASE_URL
npm ci
npm run db:local              # tables et six membres fictifs
npm run dev                   # http://localhost:3000/docs
```

Le code de connexion est toujours `123456`. Avec `DEMO_PARTNERS=true`, les
membres fictifs répondent oui aussitôt. Ces deux facilités empêchent l'API de
démarrer si `NODE_ENV=production`.

## Brancher Supabase

1. Créer un projet, puis `npx supabase link` et `npx supabase db push` depuis
   la racine du dépôt.
2. Authentication, Providers, Phone : choisir un fournisseur de SMS. Pour
   essayer sans SMS, y déclarer des numéros de test avec un code fixe.
3. Renseigner les variables de `.env.example`, partie Supabase.

## Déployer sur Vercel

Le projet Vercel `warugal-api` pointe sur le dossier `backend` et construit le
`Dockerfile` ; chaque envoi sur `main` qui touche ce dossier déploie.
`vercel.json` place l'API à Paris, près de la base. Le mode NestJS de Vercel ne
convient pas : il ne charge pas NestJS 12 depuis `@nestjs/throttler`. Variables à définir : celles de `.env.example`, partie Supabase,
avec `TRUST_PROXY=1`.

La limite de débit est tenue par instance. Contre un envoi massif de SMS, garder
aussi celles de Supabase Auth et `SMS_COUNTRIES`.

## Tests

```sh
TEST_DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/postgres npm test
```

Chaque exécution crée sa propre base et la supprime.

## Erreurs

Toujours `{ "code": "..." }`, liste dans `src/common/errors.ts`. L'application
traduit ces codes en français et en anglais.
