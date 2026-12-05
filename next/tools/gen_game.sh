#!/bin/sh
# Regenerates next/src/game/*.ts (the plain-data game logic) from scripts/game/*.gd. Run from the repo root.
LIST="character_sheet account_store appearance deep_rules family_color skill_swaps skill_upgrades weapon_choice vault_merge save_paths skill_purposes archetype_data training_catalog account_vault server_rules"
EXTRA=$(cd "$(dirname "$0")/../.." && for c in $LIST; do f=scripts/game/$c.gd; [ -f $f ] || f=scripts/server/$c.gd; printf "%s," $f; done)
cd "$(dirname "$0")/../.." && python3 next/tools/gd2ts/gd2ts.py --extra "${EXTRA%,}"
