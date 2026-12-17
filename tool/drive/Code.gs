/**
 * Dépôt des APK de Warugal dans Google Drive.
 *
 * GitHub demande une adresse d'envoi à ce script, puis y dépose l'APK.
 * Aucun mot de passe Google ne sort du compte : l'adresse ne sert qu'à un
 * seul fichier. Installation : voir README.md dans ce dossier.
 */
const DOSSIER = 'Warugal APK';
const NOM_VALIDE = /^warugal-[0-9A-Za-z.-]{1,60}\.apk$/;
const TAILLE_MAX = 200 * 1024 * 1024;
const TYPE_APK = 'application/vnd.android.package-archive';

/** À exécuter une fois : demande l'accès et vérifie que tout est prêt. */
function verifier() {
  ouvrirEnvoi('warugal-verification.apk', 1);
  console.log('Tout est prêt. Passez au déploiement.');
}

function doPost(e) {
  try {
    const demande = JSON.parse(e.postData.contents);
    return repondre({ url: ouvrirEnvoi(demande.nom, demande.taille) });
  } catch (erreur) {
    console.error(erreur);
    return repondre({ erreur: String(erreur.message || erreur) });
  }
}

function ouvrirEnvoi(nom, taille) {
  if (!NOM_VALIDE.test(nom)) throw new Error('Nom de fichier refusé');
  if (!Number.isInteger(taille) || taille < 1 || taille > TAILLE_MAX) {
    throw new Error('Taille refusée');
  }
  const reponse = UrlFetchApp.fetch(
    'https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable',
    {
      method: 'post',
      contentType: 'application/json; charset=UTF-8',
      headers: {
        Authorization: 'Bearer ' + ScriptApp.getOAuthToken(),
        'X-Upload-Content-Type': TYPE_APK,
        'X-Upload-Content-Length': String(taille),
      },
      payload: JSON.stringify({
        name: nom,
        mimeType: TYPE_APK,
        parents: [dossier().getId()],
      }),
      muteHttpExceptions: true,
    }
  );
  if (reponse.getResponseCode() !== 200) {
    console.error(reponse.getContentText());
    throw new Error(
      'Drive a répondu ' + reponse.getResponseCode() +
      '. Le service « Drive API » est-il ajouté au script ?'
    );
  }
  const entetes = reponse.getHeaders();
  return entetes.Location || entetes.location;
}

function dossier() {
  const trouves = DriveApp.getFoldersByName(DOSSIER);
  return trouves.hasNext() ? trouves.next() : DriveApp.createFolder(DOSSIER);
}

function repondre(objet) {
  return ContentService.createTextOutput(JSON.stringify(objet))
    .setMimeType(ContentService.MimeType.JSON);
}
