# Quests (redone 2026-12-08 for the new client; rewards Proposed)

Ricardo (2026-12-08, playing the new client): "the 62 quests no longer make any sense, can we redo the entire thing please?" The old chain started at the Helper, was one long gear grind to +12, and had nothing about the castle, the work yards or friends. He picked, one card at a time: **a short story plus Kingdom lists**; **an optional Friends list** (the story and every other list stay playable alone); pay **gold and a few jewels, and Renown for the Kingdom on the Kingdom and Friends lists** (his pick "Gold plus Renown for the Kingdom"; the amounts are Proposed).

## The set in the new client (`next/`)
- **The story** (21 quests, in order, each taken by itself): it walks the core loop once and ends at level 10. The first fight (the Crypt's first floor, where a new family starts, the Armory, level 2, the Trainer, the goblin boss), your fighter (the Skill book, a Skill at level 3, a first +1, two minutes behind the Survive door), your Kingdom (ten swings at a work yard, an order at the builders' table, the throne, the Herald's tower), further out (an Open World outing, a camp chest, level 6, the Graveyard's three floors, tier 2 worn, a field boss, level 10).
- **Seven lists** (39 quests), optional, **all open from the start, no taking, any order**: Kingdom (9: Kingdom levels 2 and 5, the Great Tree, work, a feast, orders, the Keep, the estate), Friends (4: hand out the link, a floor together, work with a friend in the courtyard, ten floors together), Dungeons (9: the four later dungeons, levels 20 and 30, the Deep's Depths 1, 5, 10), Gear and Skills (8), Survive (3: five minutes, ten, a won run), Open World (4), Lessons (3: the Helper's fight lessons).
- **Only what is open**: no quest sends anyone to a parked system ([core-loop.md](core-loop.md)); a test checks every quest's stop against `PARKED`.
- **Progress is read**, as before: level, floors, gear, Skills, the Deep, and now the **Kingdom the castle shows** (its level, the tree, a building, the estate), so those finish for every member. Counters on the sheet where there is nothing to read: `visit_<stop>`, `survivors_best_seconds`, `survivors_won`, `world_outings`, `world_chests`, `work_strokes`, `orders_placed`, `feasts_eaten`, `friend_link`, `party_floors`, `party_work`.
- **Saved per character** in `quests_done` and `quest_flags` as before. The ids are all new (`s_`, `k_`, `f_`, `d_`, `g_`, `v_`, `w_`, `l_`), so an old save starts the set from what the character already is and is paid for what it has already met; the old chain's ids stay in the save and mean nothing here.
- **Rewards** (Proposed): the story pays about 3,450 gold and a few jewels, the lists about 23,000 gold in all; the Kingdom and Friends lists (and the story's two Kingdom steps) also pay **Renown**, 18,600 in all (a Kingdom's second level asks 27,000). Renown goes onto what the character owes its Kingdom.
- **Dues**: the new client now pays what a character owes its Kingdom (the Renown share of fight XP, and quest Renown) on arrival in the courtyard: into the device's Kingdom always, and to the Online one with `realm_renown`. Before this the new client never paid it, so a Kingdom only grew from yard work.
- **Tracker**: "Story 3 / 21: Level 2" or "Kingdom (2 / 9): The Great Tree", then the progress and where to go. The story's quest is tracked unless the player tracks a list quest or stops tracking. The guide arrow points at the tracked quest's stop.
- **Quest log** (pause menu, and the Helper): a tab for the story and one per list with its count, the quest's text, where, progress, reward, Track.
- Code: `next/src/modes/quest_data.ts` (the set, data only), `quests.ts` (rules, pay, tracker, dues), `quest_log.ts` (the screen), hooks in `kingdom_mode.ts`, `survivor_mode.ts`, `world_mode.ts`, `online/results.ts`, `ui/views/castle.ts` and `keep.ts`, `ui/screens/online.ts`. Tests: `next/test/modes/quests.test.ts`; Hal: `courtyard.quests`.
- **The Godot game keeps the old chain** below (`data/quests.json`, `QuestBook`) until the cutover retires it; nothing there changed.

## Not built
- Pictures on the rows (the Godot log's emblems, pips and reward chips): the new log is text.
- Kingdom quests shared as one tally for all members (each member's log finishes on its own, though the Kingdom goals read the shared Kingdom).
- The Godot game's chain is not redone.

---

# The old chain (Godot game; built 2026-10-28)

Ricardo (2026-10-28): "create a quest system that will walk you through every element of the Kingdom, from visiting the tutorial, to doing your first dungeon, to upgrading gear and putting gems on it. The quests should guide you through everything you need to do to reach level 30 and max out your gear."

## What it is
An **ordered chain of 60 main quests** in 11 chapters, plus **16 side quests**: the 3 fight tutorials and two gear questlines. The chain follows the order a new character meets the Kingdom:

| Chapter | Teaches |
|---|---|
| Welcome | Meeting the Helper, the Kingdom tour, the Armory, the training pen |
| The first descent | Crypt floors 1 to 3 (the boss), the first loot in the Armory, level 2 and spending it at the Trainer |
| Gems and the forge | Gemsmith (set a gem, combine, gem three pieces), Celestial Blacksmith (+1, +5, Merge) |
| Skills and the Bank | Level 3, Skill upgrade and a full tree, the Kingdom Bank |
| Survive | Survivor mode runs of 2, 5 and 7 minutes, level 5 |
| The Graveyard, Warcamp, Troll Caverns, Ember Forge, Dragon's Roost | each dungeon's three floors, the level milestones (6, 10, 15, 20, 25, 30), gear tiers 2, 3 and 4 worn on every slot, +9 and +12 pieces, gems worn |
| Maxed out | every worn piece at +9, every socket full, every worn piece at +12 |
| Gem crafting (side questline) | set 3 gems, combine 3 times, prime a piece, salvage a piece, 12 worn gems, set 20 gems |
| Evolve your gear (side questline) | 3 upgrades, a piece at +3, everything at +3, a failed jewel, merge twice, everything at +7, a piece at +10 |

The main chain is **playable offline and alone**. **Every quest is playable alone** (2026-10-30: no quest asks for other players, the Online mode or a second gamepad). Side quests finish on their own whenever their goal happens, and never block the chain.

## Rules
- **Strictly ordered**: quest N+1 finishes only after quest N. Progress already made counts the moment a quest comes up (a character at level 20 that opens the log for the first time walks through every quest it has already met, collecting their rewards).
- **Progress is read, not only counted**: level, spent levels, dungeon floors cleared, Skill upgrades, the Armory and the Bank, the gear worn (tier, +level, gems, sockets) and the tutorial and Kingdom tour progress are read from the character, the account chest and the device. A few things have no state to read and are **event counters** the places note on the sheet (`CharacterSheet.note_quest`, the best value kept): visits (`visit_<spot id>`, noted by `Courtyard.use_spot`), the pen, `gem_combine`, `merge_done`, `arena_round` (best round cleared), and the counters of the gear questlines (`gems_set`, `gems_combined`, `gem_prime`, `gem_salvage`, `upgrades_done`, `upgrade_failed`, `merges_done`, `CharacterSheet.bump_quest`).
- **Saved per character**: `CharacterSheet.quests_done` and `quest_flags` are part of `to_dict` (so the roster file and the server vault carry them, online and offline). `to_code` (a character sent to another player) leaves them out. An older save starts with none done.
- **Rewards** (Proposed): gold and a few jewels into the account chest, paid once when a quest finishes. The whole chain and the side quests pay about 29,200 gold, 36 Jewels of Power, 23 of Chance and 8 of Chaos, which is roughly what a few dungeon chests give. Gold is `QuestData.gold` in `data/quests.json`, so it is one number to change. No XP, so levels are only earned by fighting. Not a balance pass; flagged for Ricardo.
- Quests are **data**: `data/quests.json`, written by `python3 tools/gen_quests.py`. A quest is a goal kind (`QuestBook.GOALS`), a key and a target.

## Review (2026-11-01, Ricardo: "review quests to see if they are still applicable")
Checked against the stat rework, the Arena's removal, Survivor mode, the exit gate and the rest: the Survive quests, tiers, gems and forge quests still hold. Changed: **Your first loot** says exit gate, not chest (and the hints on gear and the Survivor run no longer say chests); **A full tree** moved after Level 6, because Skill picks come at levels 3, 5, 6, 9, 10 (a tree is three picks, so it could not be done at level 3 to 5 where it sat).
- **No tracked quest** (2026-11-01): pressing the tracked quest, in the log or on the Helper's tab, stops tracking it (`QuestBook.untrack`, `quest_active = "none"`); the top bar says "No quest tracked". Quests taken stay taken. Taking a quest tracks it again.

## Main quests take themselves, and the Open World joins the chain (built 2026-11-11, Ricardo's pick from the gameplay review)
- **No taking for the main chain.** The chain's next quest is in hand the moment the one before it finishes (`QuestBook.is_accepted`: a main quest is taken when it is `current`), so a character goes from level 1 to 30 without visiting the Helper between quests, and work done before a quest came up counts the moment it does. This replaces the 2026-10-30 rule that every quest is taken on the Helper's tab. **Side quests are still taken at the Helper** (opt-in), and tracking works as before. `QuestBook.accept` refuses a main quest; old saves need nothing (`quests_accepted` now only matters for side quests).
- **The Open World is in the main chain** (62 main quests, 14 side quests; ids and rewards unchanged, so finished ones stay finished): a new chapter **The road out** after the first descent (`world_1` first outing, `world_2` three camp chests, `world_5` a first brazier), and **Boss hunter** (`world_6`, four field bosses) and **Break a god** (`world_7`) close the Graveyard chapter. Camp breaker, the bounty and every land's god stay side quests. The guide arrow now walks a new character to the south gate.
- Where a line below says a quest has to be taken at the Helper, it holds for side quests only.

## Where it shows
- **Fight tutorials are optional** (2026-10-30, Ricardo): Beginner, Intermediate and Advanced are three side quests (chapter "Fight tutorials (optional)"), one per difficulty, taken and finished on their own; the main chain no longer waits on them.
- **Quest log** (redone 2026-10-30, "a bit more user friendly"): tabs Active, Available (what the Helper offers and the next 3 of the chain), Done and All on the left; on the right the focused quest with its text, where, a progress bar, the reward and a Track button.
- **Taking and tracking quests** (built 2026-10-30, Ricardo: "we should be able to select the active quest ... the first quest should be meeting the helper ... the helper should have a tab for accepting quests"): the chain starts with **Meet the Helper** (done by talking to him, needs no taking). Every other quest has to be **taken** on the Helper's **Quests tab** (his menu has Lessons and Quests): he offers the next main quest and the side quests; a quest not taken does not finish, and one whose goal was already met finishes the moment it is taken. Several quests can be taken at once; the one **tracked** in the top bar is the last taken or the one picked, on the Helper's tab or by pressing it in the quest log (`CharacterSheet.quests_accepted`, `quest_active`, `QuestBook.offered`, `accept`, `track`, `active`). Saves from before count as having met him. The Helper also works in the Online courtyard (2026-10-30): quests are taken there too, and a lesson leaves the room and comes back into it (a Kingdom's room only).
- **Tracker**: the top bar of the courtyard (Kingdom and Online), and since 2026-10-31 the dungeon's top bar and the top left of the Arena (solo and party) show the same two lines (`QuestBook.tracker_lines`, `QuestTracker`; they only read, quests finish in the courtyard). The courtyard's top bar names the tracked quest ("Quest 12 / 62: Your first +1"), its progress and where to go. It looks again every 10 seconds, when a shop closes, when the character steps into the pen and when the courtyard opens.
- **Quest log**: the Quests button in the Esc menu (`quest_log.gd`): quests by chapter, ticked when done, the current one marked, with what to do, where, progress and the reward for the focused one. Pad, keyboard and touch.
- **Pictures over text** (polish round 7, 2026-11-12, view only): in the Helper's Quests tab and the quest log every quest is a row of pictures (`QuestRow`): the emblem of the stop it sends you to (`QuestIcons`, read from `QuestGuide.spot_of` so it always agrees with the guide arrow; a dungeon's floors show that dungeon's emblem; new `stop_*` glyphs in `tools/lowpoly/menu_glyphs.py` for the Armory, Bank, Blacksmith, Trainer, Gatekeeper, Survive door and Open World gate, the rest reuse main menu emblems), its name, its progress as pips (a small count) or a bar with the count second, its reward as chips (gold coin and amount, Jewels of Power, Chance, Chaos), and a mark for its state (green "+" to take, padlock for later, gold flag and edge for the tracked one, gold tick when done), under chapter headers; the focused quest's description shows under the Helper's list and large on the log's side. `tests/test_quest_pictures.gd`, shots `tools/quest_shots.gd`.
- **Finished quest**: a message ("Quest complete: ... (150 gold, 2 Jewels of Power)") and the level-up jingle.
- The Kingdom tour's closing card and the Glossary's "Your Kingdom" section mention the quests.

## Code
`scripts/game/quest_book.gd` (the chain, the goals, refresh and rewards), `quest_log.gd` (the screen), `quest_row.gd` and `quest_icons.gd` (the rows' pictures), `quest_tracker.gd` (the dungeon's and Arena's note), `courtyard.gd` (`check_quests`, the tracker; the Online courtyard inherits it), hooks in `dungeon.gd`, `arena.gd`, `arena_party.gd`, `duel_pit.gd`, `gear_menu.gd`, `celestial_blacksmith.gd` and `online_courtyard.gd`. Test: `tests/test_quests.gd`.

## Review (2026-11-11, gameplay review)
The chain is 57 main quests and 19 side quests (`python3 tools/gen_quests.py` prints the counts); the gem quests above became attribute quests when gems were retired (2026-11-05) and the Open World's eight are side quests. The Advanced tutorial quest is "Supers, poise and statuses" (it named the Ultimate). Two changes wait for Ricardo on [todo.md](../todo.md): taking main quests automatically, and putting the Open World into the main chain.

## Not built
- A "claim reward" button or a reward pick: rewards are paid at once.
- Per-archetype quests or a different chain per archetype.
