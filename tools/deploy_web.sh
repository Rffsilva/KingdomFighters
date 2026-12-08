#!/usr/bin/env bash
# Builds the Godot web export and publishes it to play.kingdomfighters.dev
# without GitHub Actions: files go to the R2 bucket `kf-web` under <build id>/,
# then the `active` object is switched to that id (the Worker in deploy/web
# serves whatever `active` names). Needs `wrangler login` once on this machine.
#   tools/deploy_web.sh            build + upload + switch
#   tools/deploy_web.sh --rollback <build id>   switch back to an uploaded build
#   tools/deploy_web.sh --next-only   rebuild /next/ only, over the active build
#   tools/deploy_web.sh --worker   only (re)deploy the Worker
# Run the tests first (pre-merge-check); this script does not.
set -euo pipefail
cd "$(dirname "$0")/.."
BUCKET=kf-web
R2="wrangler r2 object put"

if [ "${1:-}" = "--rollback" ]; then
  echo -n "$2" > /tmp/kf-active; $R2 "$BUCKET/active" --remote --file /tmp/kf-active --content-type text/plain
  echo "Active build is now $2"; exit 0
fi
if [ "${1:-}" = "--next-only" ]; then
  # Rebuild only the PixiJS client and put it over the active build's /next/: the Godot game at / stays as it is.
  active=$(wrangler r2 object get "$BUCKET/active" --remote --pipe 2>/dev/null)
  test -n "$active"
  godot --headless --path . --import >/dev/null 2>&1 || true
  (cd next && npm ci --silent && GODOT_BIN=$(command -v godot) npm run site)
  test -f next/site/index.html
  python3 tools/r2_upload.py next/site "$active/next"
  echo "Deployed /next at $(git rev-parse --short=7 HEAD) onto build $active"; exit 0
fi
if [ "${1:-}" = "--worker" ]; then (cd deploy/web && wrangler deploy); exit 0; fi

id=$(git rev-parse --short=7 HEAD)
trap 'git checkout -- data/build_info.tres' EXIT
tools/stamp_build.sh
rm -rf build/web && mkdir -p build/web
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Web" build/web/index.html
test -f build/web/index.wasm
echo "$id" > build/web/version.txt
sed -i.bak "s|<head>|<head><meta name=\"kf-build\" content=\"$id\">|" build/web/index.html && rm build/web/index.html.bak
grep -q kf-build build/web/index.html
# Content packs and the offline shell, as the old workflow did (docs/tech.md, web-build skill).
python3 tools/split_web_packs.py --web build/web --max-pack-mb 15 --max-core-mb 60 --table build/pack-sizes.md
test -d build/web/packs
godot --headless --path . --script res://tools/check_web_export.gd
python3 tools/web/make_pwa.py --dir build/web --build-id "$id"
test -f build/web/sw.js

# The new PixiJS client at /next/ (skip with NO_NEXT=1).
if [ -z "${NO_NEXT:-}" ]; then
  (cd next && npm ci --silent && GODOT_BIN=$(command -v godot) npm run site)
  test -f next/site/index.html
  mkdir -p build/web/next && cp -R next/site/. build/web/next/
fi

python3 tools/r2_upload.py build/web "$id"
echo -n "$id" > /tmp/kf-active
$R2 "$BUCKET/active" --remote --file /tmp/kf-active --content-type text/plain
(cd deploy/web && wrangler deploy)
echo "Deployed $id to https://play.kingdomfighters.dev"
