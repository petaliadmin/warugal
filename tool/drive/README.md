# Dépôt automatique des APK dans Google Drive

À chaque version envoyée sur `main`, GitHub construit l'APK puis le dépose dans
le dossier Drive « Warugal APK », sous un nom comme `warugal-0.1.0-12.apk`.
À faire une seule fois, avec le compte Google qui doit recevoir les fichiers.

1. Ouvrir <https://script.google.com>, créer un projet et remplacer son contenu
   par celui de [`Code.gs`](Code.gs).
2. À gauche, à côté de « Services », cliquer sur **+**, choisir **Drive API**,
   puis **Ajouter**.
3. Choisir la fonction `verifier`, cliquer sur **Exécuter** et accepter l'accès.
   Le journal doit dire « Tout est prêt ».
4. **Déployer**, **Nouveau déploiement**, type **Application Web**. Exécuter en
   tant que : **Moi**. Accès : **Tout le monde**. Copier l'URL qui finit par
   `/exec`.
5. Dans GitHub : **Settings**, **Secrets and variables**, **Actions**,
   **New repository secret**. Nom : `DRIVE_DEPOT_URL`. Valeur : l'URL copiée.
6. Onglet **Actions**, **CI**, **Run workflow**, pour déposer la version actuelle.

Cette URL permet d'ajouter des fichiers au dossier, sans pouvoir lire le Drive.
Elle doit rester secrète. Pour la révoquer, archiver le déploiement.
Sans ce secret, la construction fonctionne et l'étape de dépôt est ignorée.
