#!/usr/bin/env bash
# Dépose un APK dans Google Drive.
# Usage : DRIVE_DEPOT_URL=... deposer.sh fichier.apk warugal-0.1.0-12.apk
# Le journal du dépôt est public : aucune adresse n'y est écrite.
set -euo pipefail

file=$1
name=$2
: "${DRIVE_DEPOT_URL:?Adresse du script Drive manquante}"
size=$(wc -c < "$file" | tr -d ' ')

# Apps Script répond par une redirection, que curl suit en GET.
answer=$(jq -nc --arg nom "$name" --argjson taille "$size" '{$nom, $taille}' |
  curl -sSL --fail --retry 3 --max-time 90 \
    -H 'Content-Type: application/json' --data-binary @- "$DRIVE_DEPOT_URL") || {
  echo "::error::Le script Drive ne répond pas."
  exit 1
}
upload=$(jq -r '.url // empty' <<< "$answer" 2> /dev/null || true)
if [[ -z $upload ]]; then
  reason=$(jq -r '.erreur // empty' <<< "$answer" 2> /dev/null || true)
  [[ -n $reason ]] || reason="réponse illisible. L'accès du déploiement est-il « Tout le monde » ?"
  echo "::error::Dépôt refusé : $reason"
  exit 1
fi
echo "::add-mask::$upload"

received=$(curl -sS --fail --retry 3 --max-time 600 -T "$file" \
  -H 'Content-Type: application/vnd.android.package-archive' "$upload" |
  jq -r '.name // empty')
if [[ $received != "$name" ]]; then
  echo "::error::Drive n'a pas confirmé la réception de $name."
  exit 1
fi
echo "$name déposé dans Drive ($((size / 1024 / 1024)) Mo)."
