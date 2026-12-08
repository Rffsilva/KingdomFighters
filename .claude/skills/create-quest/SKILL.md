---
name: create-quest
description: Add or change a quest of the new client's quest log (the story, or a list such as Kingdom, Friends, Dungeons, Gear and Skills, Survive, Open World, Lessons) - its data, goal kind, counter hook, guide stop, reward, test and Hal check. Use whenever a quest, a quest list, a quest reward or what the quest tracker says is added or changed in next/.
---

# Create a quest (new client)

Design: [docs/design/quests.md](../../../docs/design/quests.md). The Godot game's old chain (`data/quests.json`, `tools/gen_quests.py`, `QuestBook`) is separate and frozen until the cutover: do not edit it for the new client.

## Rules (Ricardo, 2026-12-08)
- **A short story plus lists.** The story (about 20 quests, in order) walks the core loop once; everything after it is an optional list, all open from the start, no taking.
- **Only the Friends list may need another player.** The story and every other list are playable alone.
- **Only what is open.** A quest never sends anyone to a parked system (`next/src/modes/parked.ts`); the test checks each quest's `spot`.
- Rewards: gold and a few jewels; Renown only on the Kingdom and Friends lists and the story's Kingdom steps (Ricardo's pick "Gold plus Renown for the Kingdom"). Amounts are modest and Proposed. Never fighter power.
- Text is one or two plain sentences; the hint is where to go.

## Steps
1. **Data**: add a `q(...)` line in `next/src/modes/quest_data.ts` (story order matters; a list is any order, easiest first). Ids are prefixed by list (`s_`, `k_`, `f_`, `d_`, `g_`, `v_`, `w_`, `l_`) and never reuse an old chain id or a deleted id (saves keep done ids).
2. **Goal kind** (`value` in `quests.ts`): read state when there is state (`level`, `spent`, `floors`, `skill_level`, `gear_level`, `worn_tier`, `worn_level`, `world_bosses`, `world_gods`, `tutorial` through `QuestBook.value`; `deep`, `kingdom_level`, `building`, `tree_spent`, `estate` from the sheet and the Kingdom the castle shows). Add a kind there only for something a quest cannot read otherwise.
3. **Counter** when nothing can be read: goal `flag` with a key the place notes on the sheet, `sheet.note_quest(key, best)` or `sheet.bump_quest(key)`, then save. Existing keys and where they are noted: `visit_<stop>` (`kingdom_mode.useSpot`), `survivors_best_seconds`, `survivors_won` (`survivor_mode.ts`, `online/results.ts`), `world_outings`, `world_chests` (`world_mode.ts`), `work_strokes`, `party_work`, `feasts_eaten` (`kingdom_mode.ts`), `orders_placed` (`ui/views/castle.ts`, `keep.ts`), `friend_link` (`ui/screens/online.ts`), `party_floors` (`online/results.ts`).
4. **Guide stop**: `spot` is a courtyard stop id; give it a name in `NAMES` of `guidance.ts` if it has none.
5. **Test**: `cd next && npx vitest run test/modes/quests.test.ts` (needs `npm run data`); add a case for a new goal kind or counter.
6. **Hal**: extend `courtyard.quests` in `next/tools/hal/features/courtyard.mjs` when the log or tracker changes; run `node tools/hal/hal.mjs --only courtyard.quests,courtyard.pause`.
7. **Docs**: the counts and lists in `docs/design/quests.md`.

## Gotchas
- Quests finish only in the courtyard (`finishQuests`, every two seconds), where owed Renown is also paid to the Kingdom (`payDues`, and `realm_renown` Online).
- A page other than the courtyard (Survivor, Open World, Online) writes its counter into the same save; keep heavy imports out of light screens (use `import()` as `ui/screens/online.ts` does).
- A Kingdom goal reads `kingdomShown()`: the Online Kingdom when signed in, so it finishes for every member.
