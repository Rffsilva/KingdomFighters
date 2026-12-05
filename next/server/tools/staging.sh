#!/usr/bin/env bash
# Starts the Node server locally against a COPY of a real save directory (never the original).
# Usage: tools/staging.sh /path/to/godot/data [port]   (a copy of Fly's /data: fly ssh sftp get -R /data)
set -euo pipefail
src="${1:?usage: staging.sh <save-dir> [port]}"
port="${2:-8080}"
here="$(cd "$(dirname "$0")/.." && pwd)"
copy="$(mktemp -d)"
cp -r "$src"/. "$copy"/
echo "staging on a copy in $copy; ws://127.0.0.1:$port (point the game with ?kf_server=ws://127.0.0.1:$port)"
(cd "$here" && npm run build --silent)
exec node "$here/dist/server.cjs" "port=$port" "data=$copy" idle_exit=0
