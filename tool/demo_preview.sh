#!/usr/bin/env bash
# Fills the two demo groups for the owner's wave2 preview on the live API, in one command.
# Needs a one-time `gcloud auth application-default login` by the owner; prints the invite links at the end.
# Each run makes two new groups; retention erases them 30 days after their game ends.
set -euo pipefail
cd "$(dirname "$0")/../server"

preview=${PREVIEW_URL:-https://commandvibe-ks--wave2-0bk2xn3k.web.app}

if ! gcloud auth application-default print-access-token >/dev/null 2>&1; then
  echo "Google credentials are missing or expired: run 'gcloud auth application-default login' once, then this again." >&2
  exit 1
fi

# A throwaway signing key: the sessions this script makes are used only inside it.
STORAGE=firestore \
FIRESTORE_DATABASE=commandvibe \
PHOTOS_BUCKET=commandvibe-ks-photos \
GOOGLE_CLOUD_PROJECT=commandvibe-ks \
GCLOUD_PROJECT=commandvibe-ks \
APP_CHECK_MODE=off \
PUBLIC_APP_URL="$preview" \
SESSION_SIGNING_KEY="$(openssl rand -hex 32)" \
  npx ts-node -T scripts/demo-preview.ts

echo
echo "Open a link above to join as a player and see the game as the group does."
