#!/usr/bin/env bash
# Builds the website (front page at /, the app at /app/) into build/web.
#   bash tool/build_web.sh
# Reads Firebase settings from .env.json if it is there. Without a web app id
# in that file the site opens with the sample gym only.
set -euo pipefail
cd "$(dirname "$0")/.."
# Git Bash on Windows would otherwise turn /app/ into a folder on disk.
export MSYS_NO_PATHCONV=1
flutter=$(command -v flutter.bat || command -v flutter)
keys=(); [ -f .env.json ] && keys=(--dart-define-from-file=.env.json)
(cd site && { [ -d node_modules ] || npm ci; })
"$flutter" build web --release --base-href /app/ -o build/web/app --no-web-resources-cdn "${keys[@]}"
(cd site && node build.mjs ../build/web)
echo "Done. Serve the build/web folder."
