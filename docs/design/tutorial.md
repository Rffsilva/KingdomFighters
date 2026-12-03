# Tutorial

Built 2026-10-15 (the user asked for "a full fledged tutorial, not a text one: step by step explaining every mechanic of the combat"). The lesson list was approved by the user before it was built. The wording of the instructions, the fighters and positions in each lesson and the timings below are **Proposed**.

The **Tutorial** is the first entry of the main menu's **Battle** page. It teaches every combat mechanic in the game, one lesson at a time, in the arena:
- **Each step opens on a card that pauses the game** (decided 2026-10-18): the lesson's title, what the technique is and what it's for, and what to do. Nothing moves until the player presses **Enter**, the gamepad's **A** or the card's **Start** button (touch); presses in its first third of a second don't count, so a button still mashed from the last step doesn't skip it. **Show me** also works from the card. After a demo the step starts at once ("Your turn"), with no card.
- **Each step says what to do**, naming the buttons of the device the player is using (keyboard, gamepad with its preset or PlayStation names, or the touch buttons), from their own bindings.
- **It moves on by itself** once the player does it: a "Nice!" between steps, "Lesson complete!" at the end of a lesson, then the next one.
- **Show me** (the View button, Backspace, or the touch Show me button; also in the menu) plays a **demo**: the step starts over and the game presses the buttons for the player, showing them at the bottom of the screen and lighting the touch buttons, then says "Your turn". **A player stuck on a step for 20 seconds gets the demo once by itself.**
- Each step starts the lesson's fight over (positions, Stamina, Mana).
- **The menu** (Esc / Menu): Resume, Show me, Restart this step, Previous and Next lesson, every lesson by chapter (finished ones ticked) and Main menu. Finished lessons are saved; the tutorial opens on the first unfinished one.
- **The HUD is plain**: bars, the Super gauge, the Skill bar, the opponent's Health and rank. No frame data, AI state or hitboxes (the Training Room has those).

## Trim of 2026-12-03
The game is now simple to learn with lag-tolerant, WoW-like combat ([online-combat.md](online-combat.md)), so the lessons `07_combo_routes` (cancel routes, the long combo, dash cancel), `09_wall` (wall combos: a hitstun idea) and `22_reversal` (a Super reversal) were removed with their goals (`near_wall`, `after_parry`, the parry counter) and `15_shield` teaches the plain Block, one step (the Perfect Block was removed the same day). Lesson file numbers keep their gaps. Saved progress is by lesson name, so the removed names are ignored. The older tables below are history; the lessons in `data/tutorial/lessons/` are the truth.

## Three levels (built 2026-10-25)
Shortened 2026-10-27 (Ricardo's streamlining round 2): the 28 lessons became **16**, by putting lessons that share a setup into one lesson with several steps (the lessons are saved by name, so old progress on a merged lesson restarts it). The 16 lessons are **Beginner** (4), **Intermediate** (5) and **Advanced** (7), in that order (`LessonData.level`, order in `course.tres`):
- **Beginner**: Move; Combo and Unique attacks (the Combo, the Unique, the combo chain); Dodge.
- **Intermediate**: Shield block (Block); Specials and Mana (and a Unique into a Special); Projectiles.
- **Advanced**: Super and Ultimate (Super, dodge into Super, Ultimate); Poise; Slow; Root; Damage over time; Final test.
- The corner panel and the cards say the level and the lesson's place in it ("Beginner · Lesson 3 of 4 · Basics"). The tutorial still opens on the first unfinished lesson.
- **After a level's last lesson a closing card** (the game paused, like a step's card) says what the level taught and where to go next (the Training Room, the Presets tab, Kingdom, the Duel Pit), with **Continue** (the next level, or the main menu after Advanced) and **Replay level**.
- **The menu** has the three levels as buttons with their progress ("Beginner 2/4"); the picked level's lessons are listed below by chapter. **Continue** jumps to the first unfinished lesson, **Previous / Next lesson** skip around, **Reset progress** forgets every finished lesson (asks twice).
- **Controller**: the cards' buttons take the focus (Start, or Continue on a level's card, is focused), so the D-pad or stick walks between them and Show me / Replay level, and A presses the focused one; Enter and A on Start still go through the card's own confirm.

## The Helper (built 2026-10-25)
The user asked for "an npc in the courtyard called the helper, and let players do each of the tutorials separately from this npc". The **Helper** is a small figure in a green hooded robe with an open book, standing on the keep's steps west of where the character arrives (`CourtyardLayout.helper`; not solid, so the game server's walls still match until it is released). Use (light attack, Enter or A) opens his menu (`helper.gd`): Beginner, Intermediate and Advanced as buttons with their progress and what they cover. Picking one opens the Tutorial on **that level alone** (`Tutorial.only_level`): it starts on the level's first unfinished lesson (the first one when all are done), Previous / Next lesson and the lesson list stay inside the level, and the level's closing card (and the menu's last button) says **Back to the courtyard**, where the character stands by the Helper again. The progress is the same one the main menu's Tutorial saves. Online mode: the Helper says to pick Kingdom, like the Trainer.

## The Kingdom tour (built 2026-10-27)
The coordinator's polish list asked for "a short fourth Kingdom level in the courtyard tutorial (shops, Trainer, Dungeon, chest)"; Ricardo said to do it. It is the Helper's fourth button, **Kingdom** (with its progress, like the three combat levels), but it is not played in the arena: the character walks around the real courtyard (`Courtyard.start_tour`, `KingdomTour` in `data/tutorial/kingdom_tour.tres`, stops are `TourStop`s, wording **Proposed**).
- **8 stops**, in order: Armory, Gemsmith, Celestial Blacksmith, Kingdom Bank, Trainer, the training pen, the Arena and the Dungeon (the Gatekeeper in the gate hall, where the end chest is explained). Each has a name, what the place is for and where to walk.
- While walking, the top of the screen says where to go and a marker bobs over the place (an arrow at the screen's edge when it is off screen). The stop in the gate hall points at the Dungeon door first.
- On reaching a stop a **card** (`TourCard`, pauses the game like the lesson cards, Continue with Enter or A) says what it is for; Continue saves the stop and asks for the next one. The shops are not forced open: the card invites the player to press Use.
- Progress is saved in the tutorial's file (`user://tutorial.cfg`, section `kingdom_tour`); the tour starts at the first stop not finished. Talking to the Helper again ends a tour under way.
- Also in the Online courtyard (2026-10-30 with cards that paused nothing; replaced 2026-11-12 by the side panel, see below). Tests: `tests/test_courtyard.gd` (`_test_tour`).

### First steps (built 2026-12-03, wording Proposed)
Ricardo, 2026-12-03 ("Guide arrow through 4 stops"). On first arrival, solo and Online alike, a new player is no longer offered the welcome card. A short walk starts by itself: the guide arrow points to the Helper, the Armory, the Trainer and the Gatekeeper in turn, and the hint panel (`TourHint`, the Online courtyard's) shows the stop's emblem, "First steps n / 4" and one short line (`TourStop.hint`). Nothing pauses. A stop is done when the player stands at it (the rule of the hint tour) and is saved as finished; Skip (the button, Tab, the pad's View) ends the walk; after the fourth stop it ends with one line, "Go when you are ready." The stops are the ones with `TourStop.first_step` 1 to 4 in `data/tutorial/kingdom_tour.tres`. The full tour (all stops, cards) is unchanged and started only from the Helper; stops already finished count as done there. Offered once (`KingdomTour.should_offer`). The quest that counts the tour (`QuestBook` goal "tour") still needs every stop: it is completed by the Helper's full tour. Tool: `tools/first_steps_shots.gd`.

### The tour in the Online courtyard (built 2026-11-12, Ricardo: yes, a non-blocking hint panel; wording Proposed)
The live room can't pause, so a friend who only joins an Online room gets the tour as a small panel at the top left (`TourHint`, `Courtyard.tour_hint_mode`, set by `OnlineCourtyard`), under the name and clear of the quest band, the minimap, the HUD bar and the touch controls:
- It shows the current stop's emblem (`QuestIcons.spot_texture`, the Kingdom emblem where a stop has none), its title, one short line (`TourStop.hint`, 60 characters at most) and which way to walk (an arrow dial and "Walk south-west"; the world marker and edge arrow of the offline tour are drawn too). No card, no pause, no welcome card.
- It moves to the next stop when the player stands at the stop (the stop is saved done), skipping the stops closed to the character (`StopReveal`). After the last it says "Where to start" for 7 seconds and goes.
- **Skip**: one button in the panel (touch and mouse), Tab on the keyboard, View (Share) on the pad. It never takes focus and never reads movement. What was reached stays done.
- **Offered once**: the first time a device opens the room's courtyard (`KingdomTour.should_offer`, the same flag and file as the offline tour, so finishing or offering either counts) the panel starts by itself. The Helper's Kingdom button in the room restarts it at the first stop not done.
- Tests: `test_online_world` (`_test_tour_hint`). Shots: `tools/tour_hint_shots.gd` (over the offline courtyard).

### Full Kingdom tour (built 2026-10-28, wording Proposed)
Ricardo's friends had "no idea what to do": what a dungeon is, what to progress, what the items do. The tour grew from 8 to **10 stops** (11 since the Duel Pit, 2026-10-30; the tour walks the one castle's wards since 2026-11-14) and gained a welcome and a closing card (`KingdomTour`, `data/tutorial/kingdom_tour.tres`, `TourCard`):
- **The first run offers it by itself.** The first time a device opens the Kingdom courtyard (`KingdomTour.should_offer`: nothing finished and never offered; never headless), the **welcome card** shows the loop (fight, XP and loot, wear gear and spend levels, go deeper) with **Show me around** and **Not now**. Not now says where the Helper is. The offer is made once (`user://tutorial.cfg`, key `offered`).
- **Replay**: the Helper's Kingdom button (it resumes at the first unfinished stop, and opens on the welcome card when nothing is finished). The Info tab's pitch and the Glossary's new **Your Kingdom: what to do** section say where it is.
- **Stops, in walking order** (the Duel Pit joined after the Arena and the Helper's Quests after the Wardrobe on 2026-10-30, 12 in all): Armory (gear, the 2 Specials, Super and Ultimate, locks), Trainer (levels, 6 points, learn or upgrade, reset), Gemsmith (gem slots, the risk of setting), Blacksmith (+1 to +12, failures from +6, destruction from +10, Merge), Kingdom Bank, training pen, Wardrobe (5 slots, only look and name change), Herald (online, parties, colors), Arena (rounds, walk out for the chest), Dungeon (what it is, floors, monster level, the end chest, opening the next floor and dungeon). The **closing card** lists four first steps.
- **Online**: the Online courtyard walks the tour as a side panel (below); the Herald stop teaches the room, and the Dungeon and Herald cards cover parties.
- **Player colors** (a fix from the same feedback: "you don't know what your color is, so you don't know what your chest is"): in an Online dungeon party the player's own seat color is a ring under their feet and a line in the corner ("You are Blue: your chest has a blue ring"); names are Blue, Green, Violet and Ice (`DungeonMinimap.mate_color_name`).
- Tests: `test_courtyard` (`_test_tour`), `test_dungeon_run`, `test_glossary`.

The combat lessons were checked against the combat rework on the same pass: the Specials card named a third key that no longer exists (`{special_y}`), and the level blurbs and a chapter still spoke of weapon sets. `test_cards_name_real_buttons` now fails when a card names a button that isn't an action or mentions weapon sets.

## Rewrite pass (2026-10-30, wording Proposed)
Ricardo asked for the tutorial to be remade after a play test. Built so far: the Helper menu scrolls with the focus and LB / RB (Q / E) switch its Lessons and Quests tabs; the Kingdom tour gained a Duel Pit stop (11 stops); the Dodge, parry and counter lesson gained a **Perfect parry** step (`LessonStep.perfect`, reads the parry event's `perfect` flag); the new **Off hand weapons** lesson (Intermediate: a War Hammer with Kestrel Knives, the off hand parries, Perfect parry) and **Barrier** lesson (Advanced: `LessonStep.Goal.HURT` with `barrier`, counts hits the Barrier absorbed). `tests/test_tutorial.gd` plays every step.

## New player review (built 2026-10-26)
The user asked for feedback from the tutorial as a new player and then "fix all of it". What changed (wording **Proposed**):
- The Move lesson's card names the bars (red Health, green Stamina, blue Mana) and the Esc / Start menu.
- Timing words got numbers or cues: the guard counter, guard dash and parry counter windows were 5 frames, 12 since 2026-10-28 ("about a fifth of a second"), the link says "the moment the swing ends, while the dummy is still reeling".
- Jargon is explained where it first shows: gatling next to chain, Champion (a tougher rank), Slowed (slowed). Some cards were cut shorter (Long combo, Super reversal, Poise).
- Weapon swap says the Skill bar changes (the HUD no longer shows the set).
- Final test says you can't lose (a fallen player's Health refills).
- The closing cards say the defense button blocks with a shield, that the tutorial's Skills belong to ready-made fighters, and where to go to play (Kingdom, the Helper, the Trainer, the Dungeon door).
- **Send feedback** in the tutorial menu: type a note, it is saved with the level, lesson and step to `user://tutorial_feedback.txt` and copied to the clipboard to paste to the makers. A server inbox is not built (see the to-do list).
- Fixed: opening the Tutorial from the main menu always started on lesson 1 instead of the first unfinished one (`first_unfinished` assigned an untyped array).

### Language pass (2026-10-26)
A fresh agent with no knowledge of the game read every card in order and judged the wording (`/mnt/project-files/tutorial-review/naive-player-review.md`). Changes: "combo" is defined in the Light attack card, a link and a cancel are explained in plain words, timing words say "as the hit connects", the defense button is named as the parry/block button, Specials say which keys they are on and what the bottom (Skill) bar is, Poise is reworded, and the closing cards lost the place names (Helper, Trainer, courtyard...) and keep one next step each. Second pass: "attack" is what is thrown and "hit" what lands (no more strike, blow, swing), Slow is the kind of effect and Slowed the status, the window numbers became "press as soon as you see the flash".

## Lessons

The table is in the order the lessons were written (before the 2026-10-27 merge, so its numbers are the old lesson numbers); the course plays the 16 merged lessons in the three levels above.

| # | Lesson | The player does | Fighter |
|---|---|---|---|
| | **Basics** | | |
| 1 | Move | Walk onto 3 markers (8 directions) | Fists |
| 2 | Light attack | Hit 3 times with the light (proximity lock) | Fists |
| 3 | Medium and heavy | Land a medium, then a heavy | Fists |
| 4 | Stamina | Spend Stamina below 25%, then let it refill | Fists |
| | **Combos** | | |
| 5 | Gatling combo | Light ×3 on contact: light, medium, heavy | Fists |
| 6 | Medium gatling | Medium ×2: medium, heavy | Fists |
| 7 | Heavy into light | Links explained (an attack that stuns long enough to follow with another); a heavy, then a light that links (combo 2) | Fists |
| 8 | The long combo | A 6-hit combo (gatling, link, gatling) | Fists |
| 9 | Walls | Removed 2026-12-03 (wall combos are a hitstun idea) | |
| | **Defense** | | |
| 10 | Dodge | Dodge through 2 strikes | Fists |
| 11 | Dash attack | Dodge, then the medium at the end of the dodge | Fists |
| 12 | Dash cancel | A heavy that hits, canceled into a dodge | Fists |
| 13 | Parry | Parry 3 strikes | Fists |
| 14 | Counter a parry | Hit back while still immune from a parry | Fists |
| 15 | Shield block | Block 3 painted attacks (no Perfect Block since 2026-12-03) | War Hammer + Round Shield |
| 16 | Guard counter | The guard counter after a block | War Hammer + Round Shield |
| 17 | Guard dash | A dodge out of a block | War Hammer + Round Shield |
| | **Skills** | | |
| 18 | Specials and Mana | Fill Mana with weapon hits, spend it on Ground Slam (a line on the short cooldown of control Specials) | War Hammer |
| 19 | Heavy into Special | A heavy canceled into a Special | War Hammer |
| 20 | Projectiles | Parry a Fireball, then dodge through one | War Hammer |
| 21 | Supers | Land Super 1 | War Hammer |
| 22 | Super reversal | Removed 2026-12-03 (a reversal is a fighting-game idea) | |
| 23 | Dodge into Super | A dodge canceled into a Super that lands | War Hammer |
| 24 | Ultimate | Land the Ultimate | War Hammer |
| 25 | Weapon swap | Swap sets, then land a set 2 Special | War Hammer / Greatmaul |
| | **Poise and status effects** | | |
| 26 | Poise | Combo a Champion (start with a medium) | Fists |
| 27 | Slow | Chill the dummy (Rime Knife) | Kris + Censer Flail |
| 28 | Root | Root the dummy, then dodge while rooted | Kris + Censer Flail |
| 29 | Damage over time | Bleeding, Burning, then Poisoned | Kris + Censer Flail |
| | **Final test** | | |
| 30 | Final test | Defeat the Brigand (no demo) | War Hammer / Greatmaul |

The War Hammer fighter is the Barbarian preset (level 30) without its shield. The opponents are the training dummy (standing), a dummy with a Greatmaul swinging its slow heavy every 2.5 seconds (the dodge, parry, counter, block, guard counter, guard dash and Super reversal lessons, so the player has time to react), a dummy that throws Fireballs, one that casts Entangling Roots, and the Brigand's full AI.

## How it works
- **Lessons are data** (`data/tutorial/lessons/`, in order in `data/tutorial/course.tres`): a `LessonData` with the fighters, positions, training options (Stamina, Mana, Super gauge), the opponent's rank and the button it presses on a timer, and its steps. A `LessonStep` has the intro (what the technique is and what it's for, on the card), the instruction (what to do, on the card and then in the corner; both with `{action}` placeholders for buttons), a **goal** and the **demo**.
- **Goals** (`LessonStep.Goal`): reach markers, hit (filtered by the attack's role: light, medium, heavy, special, super 1, ultimate, guard counter...; what it canceled out of, like a dodge or a heavy; combo count; a wall; parry immunity; weapon set), parry (projectiles only, optionally), block, evade (dodge or invulnerability), start an action (out of a dodge or a block, while rooted), put a status on the opponent, KO, Stamina below or full, Mana above.
- **Completion** is checked by `TutorialRunner` (`scripts/game/tutorial_runner.gd`) from the events the sim already reports (hit, block, parry, evade, status, KO) and the fighters' state. It only reads the sim.
- **The opponent only presses buttons**, like the AI: the runner turns it toward the player and presses its button on its timer, counted from the step's start.
- **A demo is an input track** (an `Array[String]`: the web export dropped a `PackedStringArray` when it converted the lessons to binary, which left Show me with nothing to play; the deploy runs `tools/check_web_export.gd` to catch it): lines like `10 light`, `95-125 block` or `0-84 NE` (a button pressed on a tick, held over a range, or a direction held). The sim is deterministic, so a track always plays out the same.
- **Tests** (`tests/test_tutorial.gd`) play every step's demo and check that it completes its step, so a balance change that makes a lesson impossible fails. Run it with `-- trace LESSON_FILE STEP` to print the fight tick by tick while writing a track.

## Open World pass (2026-11-07, wording Proposed)
Ricardo asked for the tutorial and guide to reflect the new world. The Kingdom tour's Open World gate stop no longer says "coming soon": it teaches Go from level 3 or the first loot, camps, Interact on chests, patrols, the Quartermaster, the board, the Hoard Gate and the fall rule; the welcome and closing cards name the Open World; the Blacksmith stop names the Attributes tab (Merge is gone); the Armory stop says over-weight armor cannot be put on; the Wardrobe has 5 slots; the Dungeon stop drops gems and says only bosses drop Legendary and unique pieces; the Herald stop names Open World parties. The Glossary's Kingdom and Open World parts, Carry Weight and Uniques lines say the same, and a first patrol sighting tells a one line tip (`world_patrol`). The combat lessons needed no change (they name buttons from the player's own bindings).

## Combat options step (2026-11-12, wording Proposed)
The last step of the Basics lesson "Combo and Unique attacks" teaches the Combat options: the player stands near the dummy, presses nothing, and the game fires the Combo three times (`LessonStep.auto_flags`, `TutorialRunner.step`; every other step is still played by hand whatever the account's setting says). It points to the Trainer and Settings. The Kingdom tour's Trainer card names the Combat options too.

## Tutorial-update check (2026-11-12)
Tour stops match the courtyard's stops (17); the Trainer card now names the Combat options; the Basics lesson has the Combat options step; the final test's closing card carries RunCoach's lesson; no retired words in the tour. Not seen on a real pad or touch (hand-check on the to-do list).

## Combat for online play pass (2026-12-02, wording Proposed)
Lessons that taught hitstun, links and on-hit cancels were rewritten to the new rules (hits do not interrupt, the poise bar stuns, dodge cancels any recovery, a Skill pressed in an action waits). New lesson `19_casting.tres` after Specials: start a cast and walk while the bar fills, dodge out of it, and Interrupt a dummy's Fireball (new step goal `INTERRUPT`, from the `interrupted` event). The Glossary has an entry each for Stun, Stagger, Poise bar, Cast, Channel, Interrupt, Painted attacks and the Skill queue.

## Release tutorial-update pass (2026-12-03, wording Proposed)
Checked the lessons, tour, Glossary, Tips, QuestGuide and menu text against the release (Mana and Stamina gone, one weapon, Block on Y, third Special, Precision, casts, no parry, hosted Online). The lessons (15 in `course.tres`), Tips and QuestGuide needed nothing. Fixed: the Armory and Gambler tour cards named the off hand and "2 Specials"; the Glossary's Skill icon line named Dexterity and Speed marks (now Precision only) and said six buttons (seven); the main menu Info text said parry and light, medium and heavy. The lesson table above is the old course and is kept as history.

## First fight (built 2026-12-03, wording Proposed)
Decided by Ricardo 2026-12-03 (card "First fight teaches it"): a first character plays about 6 short lessons as their first fight, skippable; the longer lessons stay optional at the Helper. Level 0 (was Beginner) is now **First fight**, level 1 **More moves** (was Intermediate), level 2 **Advanced**; the indices stay 0, 1, 2 because quests count them (`tutorial_beginner` is still key 0). The five played lessons, each card at most two short sentences: **Move** (2 markers), **Attack** (3 Combo hits, then the Unique), **Dodge a painted attack** (the new `data/tutorial/fighters/dummy_painter.tres`: the Greatmaul dummy with the `tutorial_painter` unit, `telegraphs` on, so its Unique is painted on the ground before it lands; the goal is two dodges), **Cast a Skill** (`05_first_cast`: Fireball, keep walking, hit with it; the casting lesson in level 1 keeps the dodge-cancel and Interrupt steps) and **Block** (`15_shield`: the Hammer fighter blocks 2 painted attacks with the Unique button). **Fight together** is the sixth: the closing card of the level, with the three role icons (`PartyRole`, `role_damage`, `role_tank`, `role_healer`) and one line each (`TutorialCourse.ROLE_LINES`), no play goal; the runner holds only two fighters, so a played ally step was not modest work (Proposed). Dodge charges, the Combo chain (`03_combo_chain`, with the Combat options step) moved to level 1.

It **plays by itself once**: when the first character a roster ever held was just made, the Kingdom screen's walk into the courtyard (`CharactersScreen._enter_courtyard`) opens the tutorial on level 0 alone with `Tutorial.first_fight`, before the courtyard. Every card shows **Skip** (a button: mouse, touch, D-pad and A); skipping or finishing goes to the courtyard the player was heading to (not the Helper's spot). The offer is saved as `first_fight_offered` in `user://tutorial.cfg` the moment it starts, so it comes once per device, never for a player who finished level 0 or has an older character. The Online path (`online_mode.gd`) is not wired (another thread edits it): the trigger is the solo path only.
