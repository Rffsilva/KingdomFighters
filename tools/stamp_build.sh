#!/usr/bin/env bash
# Stamps the release into data/build_info.tres before an export: the commit's
# short hash and the time of the build (Unix seconds, UTC). Run by the deploy
# workflows; the committed file is the "dev build" default.
set -euo pipefail
cd "$(dirname "$0")/.."
commit=$(git rev-parse --short=7 HEAD)
built=$(date -u +%s)
cat > data/build_info.tres <<TRES
[gd_resource type="Resource" script_class="BuildInfo" format=3]

[ext_resource type="Script" path="res://scripts/game/build_info.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
commit = "$commit"
built_unix = $built
TRES
echo "Stamped release $commit at $built"
