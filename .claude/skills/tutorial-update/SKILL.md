---
name: tutorial-update
description: Review and update the in-game tutorial and guide (combat lessons, Helper, Kingdom tour, Glossary, one line tips, Info text) against everything that changed since the last release. Use before moving `live`, as step 1b of deploy-new-development, or when Ricardo asks to check the tutorial.
---

# Tutorial update

The player learns the game from five places, and each drifts when a system changes: the **combat lessons** (`data/tutorial/lessons/`, `course.tres`, `docs/design/tutorial.md`), the **Kingdom tour** (`data/tutorial/kingdom_tour.tres` and the welcome, closing and blurb text in `scripts/game/kingdom_tour.gd`), the **Glossary** (`scripts/game/glossary.gd`, which also feeds the "?" popups), the **one line tips** (`scripts/game/tips.gd`, fired by `TipTracker` and the scenes) and the **Info and menu text** (`main_menu.gd`, the Info pitch, `QuestGuide` lines). Run this once per release, before `live` moves. Ricardo's rule: **visual language over text**, so prefer a chip, icon or marker to a new sentence, and keep every card short. The first-hour rule holds: nothing the tutorial adds may be required.

## 1. Find what changed
- `git fetch origin main live`, then `git log --oneline origin/live..origin/main` and the merged PR titles. If `live` does not exist yet, use the last release in `docs/decisions.md`.
- For each PR, mark it **player-facing** if it added, removed or renamed: a button or key default, a stop or NPC in the courtyard, a mode, a gear rule (rarity, attributes, carry weight, uniques, jewels), a Skill rule, a stat, a currency or reward, a boss rule, a setting. Pure fixes, art and balance numbers need nothing (numbers in the Glossary are read from data).
- Read `docs/status.md` (grep the system, never read it whole) lines dated since the last release: they list what was built and which older lines they override.

## 2. Check each place against the list
1. **Combat lessons**: do the cards name only real buttons (`{action}` placeholders, never a typed key)? Any retired thing (Ultimate, weapon swap, Soulslike preset, light/medium/heavy, gems, parry, riposte, deflect, streak, the parry counter; combo routes, wall and reversal lessons were removed 2026-12-03) or a missing new mechanic that a fight needs (a new defense, a new Skill kind)? `tests/test_tutorial.gd` plays every demo, so a balance change that breaks a lesson fails there.
2. **Kingdom tour**: every stop is a real place with the right text. Grep the intros for words that no longer exist (`grep -niE "gem|ultimate|merge|slot|coming soon|enchant|salvage|arena" data/tutorial/kingdom_tour.tres scripts/game/kingdom_tour.gd`). A new courtyard stop needs a `TourStop` (id, spot, title, intro, instruction) added to the `stops` array in walking order; a changed place needs its instruction (where to walk) rechecked against `CourtyardLayout`. Update the welcome loop and the closing "Where to start" list.
3. **Glossary**: every new mechanic has a line in its part (`_basics`, `_skills`, `_stats`, `_kingdom`, `_open_world`, `_dungeons`, `_attributes`, ...) and no part describes something removed. A new part needs an entry in `TOPICS` and `topic()`. Numbers must come from the data, not typed in.
4. **Tips**: a new first-time moment (first patrol, first unique, a new resource) may get a line in `Tips.TEXTS` and a trigger; one line, no numbers.
5. **Info and menu text**: the pitch, the main menu blurbs and `QuestGuide` stops still describe the game (a new quest goal or flag key needs a stop in `QuestGuide`).
6. **Button names**: the keyboard and pad defaults in the text match `InputBindings` (J Combo, K Unique, L Defend, Q and E Specials, I Super, P or Enter Interact, Space dodge at the time of writing).

## 3. Visual first
For each thing you add, ask what picture could say it: a marker on the map, an icon from `art/icons/`, a requirement chip (`StatMarks`), the guide arrow. Add the picture and shorten the sentence. A card is two or three short sentences at most.

## 4. Test and ship
- Run `tests/test_glossary.gd`, `test_guidance.gd`, `test_courtyard.gd` (the tour), `test_tutorial.gd` and `test_first_hour.gd`, with `godot --headless --path . --import` first if a script was added.
- Add one dated paragraph to `docs/design/tutorial.md` ("<Topic> pass (date, wording Proposed)") saying what changed, and a Decisions Log line only if Ricardo decided something.
- Open the PR, merge it to main as usual, and say in the release message either what changed or "no tutorial changes". List anything not seen in the running game as a hand-check.
- If this skill itself needed a fix, regenerate the skills page (`python3 tools/gen_skills_page.py`) and republish the same Artifact (see `todo-on-close`, step 6).

## Past passes
- 2026-12-03 (onboarding review, PRs #1089 to #1093 and the first steps PR): level 0 is the **First fight** (five short lessons and a roles card, played once after a device's first character, `Tutorial.first_fight_due`); a mechanic every new player needs goes there, everything else in level 1 or 2. First arrival runs the **first steps** (four `TourStop.first_step` stops with a `hint` line each), not the full tour: a new courtyard stop joins the full tour only. A changed painted attack shifts demo timing: rerun `tests/test_tutorial.gd -- trace`.
- 2026-11-07 (PR #787): Open World gate stop, Attributes tab, boss-only uniques, binary carry weight, 5 slots, patrol tip. The combat lessons needed nothing.
