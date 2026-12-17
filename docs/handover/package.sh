#!/usr/bin/env bash
# Builds the reuse package described in HANDOVER.md as a folder and a zip.
# Usage: docs/handover/package.sh <output folder>   (run from a checkout of this repo)
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
out="${1:?output folder}/kingdom-fighters-handover"
[ -e "$out" ] && { echo "$out already exists" >&2; exit 1; }
mkdir -p "$out"
cp "$repo/docs/handover/HANDOVER.md" "$out/"

copy() { # copy <topic> <repo paths...>
  local topic="$1"; shift
  for p in "$@"; do
    (cd "$repo" && git ls-files "$p") | while IFS= read -r f; do
      case "$f" in *.uid|*.import) continue;; esac
      mkdir -p "$out/$topic/$(dirname "$f")"; cp "$repo/$f" "$out/$topic/$f"
    done
  done
}
d=docs/design
copy 1-idea-and-modes $d/overview.md $d/core-loop.md $d/castle.md $d/shared-castle.md $d/castle-management.md \
  $d/dungeons.md $d/the-deep.md $d/open-world.md $d/survivors.md $d/battles.md $d/realm.md $d/trades.md \
  $d/arena.md $d/first-hour.md $d/guidance.md $d/kingdom.md
copy 2-music-and-sound audio tools/audio tools/gen_audio.py tools/sound_audit.py tools/export_ost.py \
  $d/audio.md .claude/skills/sound-bible .claude/skills/create-sound
copy 3-online scripts/net scripts/server next/server next/src/online $d/online.md $d/online-combat.md \
  $d/server.md $d/server-node-cutover.md tests/test_rollback.gd tests/test_owner_session.gd
copy 4-art-style art/style art/fonts tools/lowpoly tools/gen_lowpoly_art.py tools/gen_terrain_art.py \
  tools/gen_item_icons.py $d/art-style.md $d/art.md docs/screenshots .claude/skills/art-bible
copy 5-progression $d/progression.md $d/experience.md $d/equipment-and-loot.md $d/loot-drops.md \
  $d/skills.md $d/skill-upgrades.md $d/skill-quests.md $d/quests.md $d/soft-classes
copy 6-lessons docs/decisions docs/decisions.md $d/menu-ui.md $d/combat.md

(cd "$out/.." && zip -qr kingdom-fighters-handover.zip kingdom-fighters-handover)
du -sh "$out" "$out.zip"
