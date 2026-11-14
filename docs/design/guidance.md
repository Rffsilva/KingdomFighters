# Guidance: the arrow, the tips, plain cards, help and lessons

Built 2026-11-02 (streamlining round 3, group B: ideas 4, 11, 14 and 15 of the proposal in the project files, `streamlining/proposal-round-3.md`). Numbers are **Proposed**. The goal is to teach at the moment a thing matters, without taking a choice from anyone: every part is view side (the sim never knows), nothing changes a save but a small per device file, and one switch turns all of it off.

## The Hints switch
Settings > Display has **Hints (guide arrow, tips, button legend)** (on by default, `ViewSettings.hints`, saved in `user://view.cfg`) and **Show every tip again**. With Hints off there is no arrow, no tip, no legend and no run lesson. Cards (the plain sentence) and the "?" buttons stay: they are content, not interruptions.

## The guide arrow (`QuestGuide`, `Courtyard.guide_spot`)
- The courtyard points at the stop the **tracked quest** wants (a bobbing marker over the stop, or an arrow at the screen edge when it is off screen: the Kingdom tour's own arrow, now `Courtyard._draw_pointer`), with a **"Next: the Gemsmith"** line under the quest note.
- `QuestGuide.spot_of(quest)` maps a quest's goal (and flag key) to a stop of `CourtyardLayout.spots` or the pen. A main quest is always in hand (2026-11-11), so it points at the Helper only for his own quests; with nothing tracked or every quest done at nothing; **levels waiting** (the Trainer's four level buttons) point at the Trainer first ("you have levels to spend").
- No arrow in the pen, during the tour, or once the player stands at the stop. `tests/test_guidance.gd` fails when a quest has no stop: **a new quest goal or flag key needs a line in `QuestGuide.GOAL_SPOTS` / `FLAG_SPOTS`**.

## One line tips (`Tips`, `TipTracker`)
- Each tip is told once per device (`user://tips.cfg`, like the tour's finished stops) the first time its moment holds for half a second: **low Stamina** (under a fifth), **a Skill ready**, **the Super ready**, **the Ultimate ready**, **a first Perfect parry**, and in the courtyard **levels waiting** ("Walk to the Trainer").
- `TipTracker` lives in the `ArenaView` (`view.tips.enabled = true` in the dungeon, Survivor mode, party Survivors and the courtyard's pen), reads the HUD fighter and the sim's events, shows one line on a plate at the bottom for 6 seconds, and holds a second tip back until the first is gone (a tip is only spent when it is shown).
- **Button legend**: the first 3 runs of a device (`Tips.LEGEND_RUNS`) show every button of the kit by name in two lines at the bottom (`ArenaView._draw_legend`, the player's own keys and pad buttons).
- **A better piece came home** (`better_piece`, built 2026-11-11): told once when a loot summary closes and the Armory holds a piece Equip best would put on (`GearChest.better_waiting`); the summary already marks it with the green arrow.

## Plain sentence on cards (`PlainText`)
Every Skill and gear card opens with one sentence built from its data, above the numbers: **"Hits everything around you and leaves the target Burning. Costs 20 Mana."**, **"A one-handed melee weapon that grows with Strength. Its Unique attack is ..."**, **"A chest piece that gives defense and Health. It weighs 14, and your carry capacity limits what you can wear."** It reads the resource (shape, projectile, heal, buff, status, cost), never a hand written line, so a retuned Skill stays true and a new one has a sentence without work. Shown in the Armory's Equipment and Skills tabs, the level-up offer cards and the Character page. Since 2026-11-14 a Skill's card in the Armory shows this sentence in place of the hand written description and its kind line (the description shows only for a Skill with no sentence), so the card says what the Skill does once. `tests/test_guidance.gd` checks every Special, Super and Ultimate, weapon and armor piece has one.

## "?" help (`HelpPopup`, `MenuHeader.help_topic`)
A "?" in the title row of the Armory (Gems on Equipment, Skills on Skills), the Gemsmith (Gems), the Celestial Blacksmith (Upgrade levels), the Kingdom Bank (The Kingdom) and the Gatekeeper (Dungeons) opens that part of the Glossary in a box over the menu (`Glossary.topic(id)`, ids in `Glossary.TOPICS`, the same text as the Info screen so the numbers stay true). Esc or B closes it. A screen adds its own by setting `header.help_topic`. The Characters screen (the Wardrobe's slots, Trainer, Stats, Weapons, Armor and Skills pages) has one too (`CharactersScreen.HELP_TOPICS`, 2026-11-04). The level-up pages keep their own Help pages.

## The lesson a run ends on (`RunCoach`)
*(2026-11-12: the Duel Pit, Versus and the Tutorial's final test end on a lesson too: the Duel Pit under the result for player 1, Versus on the end-of-match menu "Lesson for P1" when a person plays side 1, the Tutorial on the last level's closing card. Same rules and thresholds, Hints switch applies.)*
`RunCoach` counts what the followed fighter did and was done to (hits taken, hits taken mid swing, blocks, parries, dashes, Skills used, ticks with a Super or Ultimate ready and unused, ticks with empty Stamina) and `lesson()` picks the first rule that fits: an Ultimate never used, a Super never used, half the hits taken mid attack, no block, no dash, empty Stamina, no Special used, or praise for a clean run. A run under 30 seconds says nothing. The line rides with the run's loot summary (`RunLoot` entry `lesson`) and the courtyard's summary shows it as **"Lesson: ..."** under the tiles. Thresholds are constants at the top of `run_coach.gd`.

## Where it lives
`scripts/game/quest_guide.gd`, `tips.gd`, `tip_tracker.gd`, `plain_text.gd`, `help_popup.gd`, `run_coach.gd`; edits in `courtyard.gd`, `arena_view.gd`, `menu_header.gd`, `glossary.gd`, `display_settings.gd`, `view_settings.gd`, `run_loot.gd`, `chest_reveal.gd`, `dungeon.gd`, `survivors.gd`, `survivors_party.gd`, `gear_chest.gd`, `characters_screen.gd`, `character_page.gd`. Test: `tests/test_guidance.gd`.

## On-screen check (2026-11-12)
`tools/guidance_shots.gd` shoots each element (modes courtyard, arena, help, loot, versus_end, conflicts; see its header). A tip longer than the plate was cut off at its edge: it now wraps to at most 3 rows and the plate grows upward (`TipTracker.wrap_rows`); the legend is three short rows so it stays left of the Skill bar. Hand-check left: Ricardo's look in play.
