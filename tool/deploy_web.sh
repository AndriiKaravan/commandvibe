#!/usr/bin/env bash
# Builds the web app against the production API and publishes it; refuses a build that still points at localhost.
set -euo pipefail
api="${API:-https://commandvibe-api-889388170734.europe-central2.run.app}"
root="$(cd "$(dirname "$0")/.." && pwd)"
(cd "$root/app" && flutter build web --release --dart-define=API="$api")
if grep -q "localhost:3000" "$root/app/build/web/main.dart.js"; then
  echo "refusing to deploy: the build still points at localhost" >&2
  exit 1
fi
grep -q "$api" "$root/app/build/web/main.dart.js" || { echo "refusing to deploy: the API address is not in the build" >&2; exit 1; }
(cd "$root" && firebase deploy --only hosting --project commandvibe-ks)
sleep 8
live="$(curl -s https://commandvibe.karavanstudio.dev/main.dart.js | md5 -q 2>/dev/null || curl -s https://commandvibe.karavanstudio.dev/main.dart.js | md5sum | cut -d' ' -f1)"
local_md5="$(md5 -q "$root/app/build/web/main.dart.js" 2>/dev/null || md5sum "$root/app/build/web/main.dart.js" | cut -d' ' -f1)"
echo "live $live local $local_md5"
