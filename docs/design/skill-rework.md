# Skill rework 2: Skill quests, Super modifiers and the new controls

Decided 2026-11-03 (Ricardo, thread "Redesign how Skills are earned"); every number is **Proposed**. The game before this rework is kept on the branch `pre-skill-rework-2`. Background: the Skill pool audit (four pure archetypes play differently, the six hybrids are mostly their parents' Skills repainted, and no Skill reads the parry, Stamina, the Super gauge or Mana).

**Build status:** step 1 (controls) built 2026-11-03; step 2a (Ultimates retired into 2-bar Supers, one Super slot) built 2026-11-03; step 2b (Super modifiers, the forge in the Armory) built 2026-11-03; step 3 (fixed kits, no raffle, rerolls or upgrade trees) built 2026-11-03; step 4 (Skill quests and the Skill book) built 2026-11-03; step 5 (transformations, race themes, boss trophies) built 2026-11-03 (see [todo.md](../todo.md)). Sections 2 and 6 below give the order, section 10 replaces the fixed Super costs of section 2, and section 11 sets the quest counts.

## 1. Decided so far (Ricardo, 2026-11-03)

- **Three kinds of moves:** attacks (Combo, Unique), **Specials** and **Supers**. **Ultimates are retired.**
- **A Super costs 1, 2 or 3 bars**, its own fixed cost. The gauge stays 3 bars.
- **Every Skill is gained through a quest.** No Skill at level-up; levels give stats only.
- **Every Skill has a theme**, and the theme says what you do to earn it. All are hinted, or shown, in the big book.
- **Fixed starting Skills** per archetype.
- Equip any Skill you have the stats for, swaps are free, and there are no Skill tiers.
- **A interacts**, B dodges, LT defends. Gamepad, keyboard and touch all change.
- **Soulslike preset retired**: Default and Custom only.
- **Bar cost is a playstyle**: 1 bar a frequent tool, 3 bars a lasting transformation.

## 2. The kit

| Slot | Gamepad | What |
|---|---|---|
| Combo | X | weapon chain, free |
| Unique | Y | weapon move, Stamina |
| Special 1, Special 2 | LB, RB | Mana |
| Super | RT | 1, 2 or 3 bars |
| Defend | LT | block with an off hand, parry without |
| Dodge | B | the dash |
| Interact | A | use the world |

**One Super slot.** You pick a cheap Super to fire often or an expensive one to save for. Within the slot the bar cost is the choice, and that replaces the old Super-or-Ultimate choice.

**Converting today's Skills:**
- Today's Supers become **1-bar Supers**.
- Today's Ultimates become **2-bar Supers**, keeping their invulnerable startup and active frames.
- **3-bar Supers** are new and rare: the last reward of a theme (see 4), and the boss trophies.

Supers keep their own rules (super poise, invulnerable through startup); a 2- or 3-bar Super keeps the old Ultimate rule (through active frames too).

**Bars are a playstyle, not only a price** (Ricardo, 2026-11-03):

| Bars | Role | Feels like | Example |
|---|---|---|---|
| **1** | a tool you fire often | utility, pressure, crowd clearing | a rain of arrows on the nearest group |
| **2** | the big moment | one spectacular hit, a reversal (today's Ultimates) | a cinematic grab, a meteor |
| **3** | a **transformation** | a mode that lasts after the cast and changes your moves | you become an avatar of light: for a while your Unique is a beam that clears half the screen |

A player who wants a Super every fight picks a 1-bar one; a player who saves the whole gauge picks a 3-bar transformation.

**Transformations are a new mechanic.** Today a buff (`BuffData`) can change numbers (poise, speed, costs, bonus damage) but not your moves. A transformation is a buff that also **swaps moves while it lasts** (Proposed: the Combo, the Unique, or both, become the form's own actions), with its own look, and ends on a timer (Proposed 10-15 seconds). It stays deterministic: the swapped actions are data like any other. Each archetype gets at least one, from its themes' last quests. **Look (built 2026-11-12, to-do sweep, view only):** each form wears a low-poly crown, halo or ring of its own over the head while it lasts (`tools/lowpoly/form_armor.py`, `data/form_gear/<form>_crown.tres`, drawn by `CharacterPainter.helm_of`), and the body tint is half what it was (`ArenaView.FORM_TINT`).

## 3. Starting Skills

Each archetype starts with a **fixed kit**: 2 Specials and one 1-bar Super, all from its starter shelf (requirements waived, as `CharacterSheet.starter` does now). The creator's first-Skills pages go away; the archetype page shows the kit instead. Proposed rule for which ones: the shelf's first Special of each kind the archetype uses (one that hits close, one that reaches), and its Neutral 1-bar Super.

## 4. Themes: every Skill is a quest

> **Skill quests v3 (Ricardo, 2026-11-04, built the same day): the quest of each step is now in [skill-quests.md](skill-quests.md).** The themes, ladders, reveal rules and the book below stay; what each step asks for changed: every step has its own kind (its stats, practice with the Skill just learned, the act its purpose is about, a level, the theme's act, a feat in one run), only asks for what the character can already do, and counts its own counter. Where a line below says a theme's quest is "land N hits of that type", that doc wins.

A **theme** is a page of the big book and a chain of **Skill quests**. A quest names what to do; finishing it teaches the Skill. Five families of theme:

| Family | Themes | The quest is... | Example |
|---|---|---|---|
| **Weapon type** | Melee, Ranged, Magic, Holy, Bare hands | land N hits of that type | Land 100 Combo hits with a Melee weapon: learn *Gut Hook* (cancels off the end of a Combo) |
| **Class unique** | Hyperarmor, Mark, Familiar, Heal | use the unique N times | Take 50 hits in Hyperarmor: learn *Juggernaut* |
| **Race** | Goblins, Skeletons, Orcs, Trolls, Demons, Dragonkin | kill N of that race | Kill 100 goblins: learn a goblin Special (a scrap bomb) |
| **Boss** | each of the 18 bosses | beat it (first kill, then a harder condition) | Beat Boom the Bomb King: learn *Bomb Lob*; beat him at Hard: his 3-bar Super |
| **Deed** | parry, Survivor, Duel Pit, dungeons | a feat | 10 Perfect parries in one run: learn a counter Special; finish a Survivor run: a 2-bar Super |

**Who sees which quests:**
- Weapon type and class unique themes follow your archetype's pool: a Barbarian has Melee, Bare hands and Hyperarmor; an Assassin has Magic, Ranged, Familiar and Mark. A hybrid has both parents' pages.
- Race, boss and deed themes are **for everyone**. Their Skills are Neutral, so any archetype can use them; the stat requirement is low or none.

**Order inside a theme:** the Skills go by their stat requirement, the order `tools/skill_pools/` already gives them. Each quest's count grows (Proposed: 100, 300, 600, then +500). Each theme's last quest teaches its 3-bar Super. Race themes: 100 kills a Special, 500 a 1-bar Super, 2000 the 3-bar Super.

**What counts:** dungeons, Survivor runs and the Duel Pit, not the training pen or Versus. In co-op, every player counts their own hits and kills; a kill counts for everyone in the party.

**Quests are quests:** they live in `QuestBook` as a new kind, *Skill quests*, beside the main chain and the side quests. They run on their own (no need to take them at the Helper), show in the quest log, and the tracker can follow one.

**Quest line fixes built 2026-11-04 (Proposed, thread "Fix Skill quest line distribution"):** (1) *Why 17 Hyperarmor Skills:* the pools give nearly every Strength Skill Hyperarmor (a Crusader's pool has 17 of them), and the generator put a Skill with a class unique only in that unique's ladder, so Hyperarmor swallowed the Melee ladder and a Skill that also heals never reached Healing. Now `tools/gen_skill_quests.gd` assigns Skills in stat order, each to the theme (its unique or its weapon type) with the fewest Skills so far, so ladders stay near even (Crusader: Melee 7, Holy 7, Hyperarmor 8, Healing 7). (2) *The first Skill of every weapon and class ladder needs only its stats* (count 0, taught on the next book opening or run end, no guide arrow), so a Healing ladder no longer starts with a quest that needs a heal you do not have. (3) *The book only shows what the character has met* (`SkillQuests.visible_themes`): weapon, class and Bare hands pages always; a Race page after one kill of that race (a Skeleton page after the first Skeleton falls); Boss trophies after meeting a first boss; a Deed (Perfect parries, Survivor minutes, Duel Pit wins) once its counter moves; the Ascension always (since 2026-11-04 it has no counter). The quest log's Skills tab and the tracker follow the same rule; reaching a count still teaches the Skill whether its page shows or not.

**Ladders v2 built 2026-11-04 (Proposed, same thread):** quests are **not locked by archetype**. `tools/gen_skill_quests.gd` pools every archetype's Skills (and the Neutral body Skills) into one shared set of **ladders of 5 to 7 Skills** (`data/skill_quests.json`, key `all`; each archetype adds only its transformation), grouped by theme (class unique, else weapon type) and the stats the Skills ask for, in order of requirement, cut into equal parts ("Melee (Strength) I", "II"); a stat mix with under 3 Skills joins the theme's biggest group. **Not every step is a quest:** the 1st step of a ladder needs only its stats, the 4th and 7th only a level (`level` = total requirement / 4, at least 3), the rest are quests, so a ladder is about 3 quests. **You see only what your stats open:** a ladder shows once the character's stats meet its first Skill (a Barbarian sees no Healing until it puts points in Spirit), a ladder that asks for no stats once the one before it is learned (`after`); a Skill the kit already holds counts as learned. A weapon or class ladder counts its own hits (`skillq:<counter>@<ladder>`) and only while it is shown. Race, boss and deed themes keep the reveal rules above.

## 5. The big book

A book on a lectern in the courtyard (it replaces the Armory's Skills tab and the level-up Skill pages).

- **One tab per family**, one page per theme: the learned Skills in full, the next one with its quest and a progress bar ("Goblins 64 / 100"), and the ones after as silhouettes with a one-line hint.
- **Shown or hinted, nothing secret.** Weapon, unique and race quests show their numbers. Boss and deed quests show a hint until you first meet that boss or do that thing once.
- **Equip from the book:** your 2 Specials and 1 Super. A learned Skill you can't equip shows its stat chip in red ("Str 18 / 30").
- The guide arrow and tips point to the book the first time a Skill quest is done.

## 6. Controls

### Gamepad (Arcade preset)

| Button | Now | Proposed |
|---|---|---|
| A | Dash | **Interact** (and confirm in menus) |
| B | Block / parry | **Dodge** |
| X | Combo | Combo |
| Y | Unique | Unique |
| LB / RB | Special 1 / 2 | Special 1 / 2 |
| LT | Super | **Defend** (block / parry) |
| RT | Ultimate | **Super** |

**Interact** covers NPCs, doors, chests, the exit gate, levers, the book, floor items, and Survivor cards. Potions and coins are still taken by walking over them. A does nothing in a fight unless something can be used.

**Defend on a trigger:** read it as pressed at a low threshold (Proposed 20%), so the 5-frame Perfect parry window feels like a button. This needs a hand check on a real pad.

**Presets:** the **Soulslike preset is retired** (Ricardo, 2026-11-03). Only **Default** (the layout above, called Arcade until now) and **Custom** remain. A player who had Soulslike moves to Default.

### Keyboard

| Key | Now | Proposed |
|---|---|---|
| W A S D | move | move |
| J / K | Combo / Unique | same |
| I / O | Special 1 / 2 | same |
| L | Block / parry | same (Defend) |
| Space | Dash | same (Dodge) |
| Q | Super | same (Super) |
| E | Ultimate | **Interact** (also Enter) |

Keyboard players barely notice the change: E becomes the PC's usual "use" key, Q stays Super, and nothing else moves. Today "Use" is the Combo key, Enter or A; it becomes **E, Enter or A** only, so a Combo press never interacts.

### Touch

Same diamond as the pad: X Combo, Y Unique, **B Dodge**, **A Interact**; LB / RB Specials; **LT Defend**, **RT Super**. Touch-only rule: **the Interact button shows only when something is in reach** (with that thing's name), so the screen keeps 7 buttons in a fight. Survivor cards are tapped.

### Survivor cards (every input)

Picked with Interact (A, E or Enter, or a tap). For the first **20 frames** (Proposed) after the window opens, no press counts, so a player mashing in a fight never picks by accident.

## 7. What it touches (from `docs/dependency-map.md`)

- **Sim:** the Ultimate slot and `ultimate` input go; `super_cost` becomes 1 to 3 bars on one slot; the old Ultimate invulnerability rule moves to Supers of 2+ bars. `SimInput`, `NetInput` and `StateCodec` lose a button, so Online needs a version bump.
- **Skills:** 30 archetype Ultimates and 6 Neutral body Ultimates become 2-bar Supers. New content: transformations (a buff that swaps moves, new sim support), a few 3-bar Supers per theme, race Skills (6 races x 3), boss trophies (18 bosses).
- **Progression:** the offer raffle, rerolls, level-up Skill pages, Skill upgrade trees and the Trainer's tree reset go. A new `SkillQuests` kind in `QuestBook`, with counters on `CharacterSheet` (hits by type, kills by race, uses of uniques, bosses).
- **Menus:** the big book (new), the creator's first-Skills pages (go), the Armory's Skills tab (goes), the Trainer (stats only).
- **Combat options:** the Ultimates checkbox goes; Survivor preset = all but Super.
- **Tutorial, Glossary, HUD, tips, button legend:** button names and the Ultimate lesson.
- **AI and presets:** Race Fighters and the 20 presets lose the Ultimate slot (the presets carry their old Ultimate as the 2-bar Super).
- **Saves:** learned Skills kept, with Ultimates mapped to 2-bar Supers; upgrade picks dropped; an equipped Ultimate goes to the Super slot when it is empty.

## 8. Build order

1. **Built 2026-11-03.** Controls: new Default layout, Soulslike retired, keyboard E, touch Interact, card lockout. Until step 2 the Ultimate sits on the right stick's click (pad), R (keyboard) and a small RS button (touch).
2. Supers by bars: retire Ultimates into 2-bar Supers, one Super slot. **2a built 2026-11-03:** the Ultimate slot, its input (`SimInput.ultimate`, the Online bit, the Combat options box), its bindings (right stick click, R, touch RS) and its menu rows are gone. Every old Ultimate is a **big Super** in the catalog's Supers: 2 bars, `cancels_anything`, invulnerable through SF and AF, Ultimate poise (the only poise that makes a Boss flinch). Saves read their Ultimates as learned Supers, and an equipped Ultimate takes an empty Super slot. The 21 presets carry their old Ultimate as their Super (doc rule above); Race Fighters keep their 1-bar Super and learn their old Ultimates. The AI's Ultimate chance became a big Super chance (`AiProfile.big_super_percent`). The level-up's Ultimate picks (levels 10, 20, 30) went: the Super picks offer the big Supers too, until step 3 removes the raffle. **2b built 2026-11-03 (Proposed):** `tools/gen_super_modifiers.gd` gives every Super up to 6 modifiers by its shape from a shared list, class unique first (`data/super_modifiers.json`, `SuperMods`); the first carried is free, each further one +1 bar and +35% damage, 3 bars at most; nothing saved means the first modifier (zero setup). They are baked with the Skill upgrades (`SkillUpgrades.bake_super`, new fx keys `bars`, `seek`, `set_status`, `pull`, `hyperarmor`, `mark`, `mend`), saved per character (`CharacterSheet.super_mods`, sent in `to_code`; locked ones are refused when picked, never when the fighter is built, so both sides of an Online fight agree). The 4th to 6th unlock by use, kills and a boss hit (`SuperTally`, in dungeons and Survivor runs, as `super_use:<id>` and so on in `quest_flags`). The forge is the Super slot of the Armory's Skills tab until the book. `tests/test_super_mods.gd`.
3. Fixed starting kits; remove the Skill raffle, rerolls and tiers. **Built 2026-11-03:** a new character gets `ArchetypeData.fixed_kit` (the first 2 shelf Specials its weapons can use and the first shelf Super; the creator's first-Skills pages are gone). Levels give stat points only: the Trainer's Level specials / Level supers rows, the offer raffle (`SkillOffers`), rerolls, the level-up upgrade page and the Trainer's Skill trees page (`SkillTreeView`) are removed, with their `StatRules` numbers. Saves drop their offers, rerolls, Skill pick counts and upgrade credits, and a save from before (`CharacterSheet.SKILLS_VERSION` 2) drops its upgrade picks; the learned Skills stay. The upgrade trees' data and baking stay for Survivor runs' upgrade cards (that run only) and the Race Fighters. The two Skill upgrade quests became Super modifier quests (*Shape your Super*, *A full gauge*).
4. Skill quests and counters, plus the big book, using the existing pool Skills as the weapon and unique themes. **Built 2026-11-03 (Proposed):** `tools/gen_skill_quests.gd` writes `data/skill_quests.json`: every archetype's pool Skills and the Neutral body Skills (the fixed kit left out) go into one theme each, their class unique when they carry one (Hyperarmor, Familiars, Mark, Healing), else their weapon type (Melee, Ranged, Magic, Holy; Neutral is Bare hands), in order of their total stat requirement. Each step's count is play time (5, 15, 15, then 30 minutes) times the counter's rate (section 11: 40 hits a minute per weapon type, a share of the old 60 Combo hits; Bare hands 6; Hyperarmor 5, Mark 15, familiars 15, healing 100). `SkillQuests` reads it; the counters live in `quest_flags` as `skillq:<counter>`, fed by `SuperTally` in dungeons and Survivor runs (hits by the weapon type of the move, weapon attacks by the main hand's type, Fists and Neutral Skills as Bare hands; hits taken in Hyperarmor; hits on a Marked enemy; familiar hits; Health healed), and a reached count teaches the Skill at the run's end (named in the loot summary) or when the book opens, equipped into a free slot. **The book** is a lectern in the courtyard (`CourtyardLayout.book`, west of the keep's door) that opens the Armory on its third tab, **Skill book**: a page per theme with the learned Skills, the next one with its quest line and a progress bar, and the rest as silhouettes. Race, boss and deed themes come with step 5. **Follow-ups built 2026-11-03 (Proposed):** a learned Skill on a book page is equipped by pressing it (`SkillQuests.equip`: a Super in the Super slot, a Special in an empty Special slot or in place of the one the book filled longest ago); a boss trophy reads *Defeat a boss you have yet to meet* until that boss has been in one of your fights (`seen_<unit>`, counted by `SuperTally`); the courtyard's tracker shows a third line with the Skill quest closest to done (`SkillQuests.tracker_line`) and the quest log has a **Skills** tab with every theme's next quest and its progress; the first Skill a quest teaches sends the guide arrow to the book with a one line tip (`book_new`, cleared when the book opens); a finished Duel Pit duel counts for player 1's quests too; **a Survivor run adds a quarter** of each counter (`SuperTally.SURVIVOR_SHARE`, the rest carried as `skillq:<counter>%`; bosses met and beaten count in full), since `tools/skill_quest_rates.gd` measured 2 to 4 times a dungeon's hits and about 24 Supers a minute in a horde ([skill-quest-rates.md](../content/skill-quest-rates.md)); the book's last page is the **Super forge**, the equipped Super's modifiers with what it costs and its damage now (it stays on the Armory's Super slot too). The counters are in the character's save, so the server vault carries them already (`tests/test_vault_sync.gd`). `tests/test_skill_quests.gd`. **Rates set and tour card built 2026-11-04:** the generator's `RATES` are now the Survivor measurement divided by 3 (melee 20, ranged 25, magic 30, holy 20, bare hands 25, armored 4, mark 13, familiar 35, healing 40 a minute), and the Kingdom tour has a **Skill book** stop after the Armory. **Dungeon rates measured 2026-11-04:** `tools/skill_quest_rates.gd -- mode=dungeon` (solo floors played by a walker bot, [skill-quest-rates.md](../content/skill-quest-rates.md#dungeon-floors)) finds the weapon types and Hyperarmor within 15% of `RATES`, bare hands, Mark and healing 1.6 to 4.5 times faster, Holy and familiars slower (a two-type weapon counts only its first type), and about 10 Supers a minute, so the Ascension came in under an hour (its count was then dropped, 2026-11-04); the retune waits for Ricardo (to-do list).
5. New content: race themes, boss trophies, 3-bar Supers. **5a built 2026-11-03 (Proposed): transformations.** A buff can now be a form (`BuffData.form_moves`, `form_damage_percent`): while it lasts, `CombatSim.weapon_of` swaps the Combo chain and the Unique for the form's (the defense stays), the form's Combo hits with the main hand's damage (`weapon_with_move`) and the form's moves deal `form_damage_percent`. `tools/gen_transformations.gd` writes one per archetype in `data/supers/forms/` and adds them to the catalog: a 3-bar big Super (14 / 6 / 20, an area hit, invulnerable through SF and AF, cancels anything) whose 12 second form takes the Combo chain of the archetype's other weapon family and makes the archetype's capstone Special its Unique for 30 Stamina, no Mana; +20% damage and +1 poise level. **It is the class's pinnacle Super** (Ricardo, 2026-11-03: thematically, it need not be the strongest): it needs 122 in the archetype's damage stat (61 and 61 for a hybrid), what a character has at level 30 when it puts 4 points a level into them (6 at level 1, then 4 x 29); it asks for those stats only, never a level. Nothing else in an archetype's pool asks more of a stat (Ricardo, 2026-11-03): the six hybrid capstone Supers came down from 78 and 78 to 61 and 61, a Skill asking two stats keeps its numbers capped at 61 (so its total still marks the capstones), and a hybrid Skill asking one stat over 48 was spread between 48 and 61 in its old order (`r' = 48 + (r - 48) x 13 / 36`: 54 to 50, 60 to 52, 66 to 54, 72 to 57, 78 to 59, 84 to 61). Learned by the new **Ascension** theme. **Since 2026-11-04 (Ricardo) it asks for the stats only**: the form is learned the moment the character meets its requirement (`needs_stats` on the step, count 0; the page is always in the book and reads "Reach 122 Strength"). Before that it was "use your Super 500 times" (30 until 2026-11-03), but the dungeon measurement found about 10 Supers a minute, so the count ended in under an hour and only the stats gated it; `supers_used` is no longer counted. A form carries one modifier (3 bars is the gauge). The view draws a ring and rays in the form's colors (`effects.tres` buff_types). Their looks and arm motions copy their sources' (`effects.tres`, `rig.tres`). `tests/test_transformations.gd`, `tools/icon_shots.gd form`. **5b and 5c built 2026-11-03 (Proposed): race themes and boss trophies.** `tools/gen_trophy_skills.gd` turns boss moves into player Skills (`data/specials/trophies/`, `data/supers/trophies/`, in the catalog; what teaches each in `data/trophy_skills.json`): Neutral, no stat requirement, the body Skills' scaling (135 in every stat), startup 30% of the boss's (8 to 18), recovery 40% (14 to 26), no telegraph, a Special at 25% of the boss's damage (35 Mana, 12 Stamina; Specials then deal x2.5), a 1-bar Super at 35%; a bomb bursts 180 px away. Every boss's signature move is its **trophy**, learned by beating it once (18, one *Boss trophies* page whose steps each count their own boss, `boss_<unit>`); each **race** teaches two more of its bosses' moves, a Special at 100 kills and a 1-bar Super at 500 (`kills_<race>`; a kill counts for the whole party). Every archetype sees the same race and boss pages. `SuperTally` counts the kills; `SkillQuests.step_value` reads a step's own counter. `tests/test_trophy_skills.gd`.

## 9. Open questions

1. ~~Retire the Soulslike preset?~~ Retired: Default and Custom only.
2. Are the counts (100 / 300 / 600 / +500; races 100 / 500 / 2000) the right pace? They are not measured yet; a play log or sim run can tell how many hits a floor takes.
3. Do race and boss Skills need any stat, or are they open to every archetype at any stats?
4. Does a theme always teach a fixed next Skill, or can some quests offer a choice of two?

## 10. Super modifiers (Ricardo, 2026-11-03, replaces the fixed 1 / 2 / 3 bar costs above)

- **Every Super = a base version + 6 modifiers of its own.** The base costs **1 bar**.
- **The first modifier is free; each further one costs +1 bar.** The gauge holds 3 bars, so a Super carries at most 3 modifiers: 1 free at 1 bar, 2 at 2 bars, 3 at 3 bars. Every Super is customized.
- **Modifiers are per Super and unique** (Rain of Arrows: *the rain follows you*, *Roots*, *Bleeds*, ...).
- **A bar must be worth it.** Proposed: **both**. Each paid modifier brings its effect **and** a damage step (Proposed +35% of the base per extra bar), so a 3-bar Super always hits far harder than the base and the effect is the flavour on top.
- **A new screen**: the Super forge, a page of the big book. It shows the base, the 6 modifiers as tiles, the bar cost, and a preview of the result. Free to change, like the rest of the loadout.
- **Determinism**: the chosen modifiers are baked into one copy of the Super when the fighter is built, as Skill upgrades are today, so the sim and Online do not change.

**Proposed ways to keep 600 modifiers manageable** (about 100 Supers x 6):
- The modifiers come from a **shared list of effect kinds** (follows you, wider, longer, extra wave, a status, pull, push, aftershock, Mark, heal, familiar, a lingering zone, a transformation), and each Super gets the 6 that suit it, tuned and named for it. The generator writes them, like the pools today.
- Class uniques stay gated: only Strength Supers get an **Aftershock** modifier (**Hyperarmor left the Supers 2026-11-04**: a Super is invulnerable through its SF and AF, so armor only covered the recovery; see the decisions log), Spirit Supers a heal one, and so on (the class identity rule).
- **Transformations become a modifier** that some Supers have ("Ascend": you stay in the form after the cast). Taking it with 2 others costs the full 3 bars.

**Unlocking (decided, Ricardo 2026-11-03): 50/50.** 3 of a Super's 6 modifiers come with it; the other 3 unlock one by one through that Super's own quests (Proposed: use it 5 times, kill 15 enemies with it, land it on a boss; see section 11 for the pace rule), shown in the forge with their progress.

## 11. Quest pace: counts follow how often you can do the thing (Ricardo, 2026-11-03)

Quests must not all use the same numbers: a Combo hit happens every second, a Super every couple of minutes. **Rule: every quest is set by time, not by count.** Each step of a theme aims at a play time, and its count is that time multiplied by how often the thing happens.

**Target play time per step** (Proposed):

| Step | Aim |
|---|---|
| 1st Skill of a theme | about 5 minutes of play |
| 2nd and 3rd | about 15 minutes each |
| later ones | about 30-40 minutes each |
| a Super's locked modifiers | about 10, 20, 30 minutes of using that Super |

**How often each thing happens** (Proposed guesses, per minute of dungeon play, to be measured):

| Counter | Rate / min | 5 min | 15 min | 40 min |
|---|---|---|---|---|
| Combo hits | 60 | 300 | 900 | 2400 |
| Unique hits | 10 | 50 | 150 | 400 |
| Special hits | 6 | 30 | 90 | 240 |
| Kills | 12 | 60 | 180 | 480 |
| Kills of one race | 12 (in that race's dungeon) | 60 | 180 | 480 |
| Hits taken in Hyperarmor / hits on a Marked target / familiar hits / Health healed | 5 / 15 / 15 / 100 HP | 25 / 75 / 75 / 500 | ... | ... |
| Perfect parries | 1 | 5 | 15 | 40 |
| Super casts | 0.5 | 2-3 | 7 | 20 |
| Boss kills | about 1 per 20 minutes | - | 1 | 2 |

So a Super's modifier quest is **use it 5 times** or **kill 15 with it**, not 20 and 50, and a Combo quest is 300 hits, not 100.

**Measuring the rates:** the sim already reports every hit, kill and cast as an event, so a short headless run of the presets through a dungeon floor and a Survivor run can count them per minute (a small tool like `tools/balance_sim.gd`). The numbers in the table above are my guesses until then; the counts are then written by the quest generator from the rates, so changing a rate changes every quest of that kind.

**Buff Supers' modifiers** (built 2026-11-03, Proposed): a Super whose buff is not a transformation gets three kinds of its own after the others, so every buff Super has 6: **Empowered** (its buff's effects 50% stronger, `buff_power`), **Restoring** (refills half your Stamina and Mana as it starts, `refill`) and **Unshaken** (one more poise level while the buff lasts, `buff_poise`), baked by `SkillUpgrades._buff_stronger`.

**Race 3-bar Supers and deeds** (built 2026-11-03, Proposed, `tools/gen_trophy_skills.gd`): each race's page has a third step, a 3-bar big Super from one more of its bosses' moves at 1000 kills (60% of the boss's damage, cancels anything, Ultimate poise, invulnerable through startup and active: Bomb Line, Dread Rend, Ghost Wail, Mire Pound, Hellfire Slam, Frost Breath). Three **deed** pages: *Perfect guard* (Shield Wall at 25 Perfect parries, Grave Charge at 150; `perfect_parries`), *Survivor* (Wing Buffet at 60 minutes alive in Survivor runs; `survivor_minutes`) and *Duelist* (Hex Bolt at 5 Duel Pit wins; `duel_wins`); the two mode deeds count in full in Survivor runs. **Hand-made names and hidden deed hints** (built 2026-11-04, Proposed): the 40 player copies of boss moves have names and second person sentences of their own (Skull Crusher is *Crown Breaker*, Bomb Lob *Fuse Toss*, Wing Gust *Cold Gust* ...; `NAMES` in `tools/gen_trophy_skills.gd`; ids and looks are unchanged, so effects and sounds stay), and each deed (Perfect guard, Survivor, Duelist; the Ascension until 2026-11-04, when it lost its count) shows a one line hint instead of its count and bar until the character is 20% of the way (`SkillQuests.deed_hidden`, `DEED_REVEAL_PERCENT`). Still to come: a 3-bar trophy for beating a boss at Hard (Hard is not open yet).

**New kinds and hand names** (built 2026-11-04, Proposed): four new kinds join the shared list, all baked into the Super's copy (`SkillUpgrades._apply_super_fx`, `_extra_wave`), so the sim and Online do not change: **Following** (a planted zone becomes an ORBIT at radius 0 that hits everyone, so it rides on you; `follow`), **Twin wave** (a shot Super is cast again right after, free, a third of the startup, 60% damage, `wave`), **Familiar** (the Intelligence class unique, first in line: the shot becomes a SEEK familiar, `familiar`) and **Lasting** (active frames +40%, `lasting`, the filler for a Super with fewer than 6, which gave Singularity its sixth). `data/super_modifier_names.json` holds hand-written names per Super and kind that `tools/gen_super_modifiers.gd` lays over the shared ones: since 2026-11-12 (to-do sweep, Proposed) **every Super has its own six names** (two or three words in the Super's own fantasy, no word repeated inside one Super's six, no name used twice in the game: `tests/test_super_mods.gd`), and a name without a sentence keeps the shared sentence, which names the Super and says exactly what the modifier does (the 11 first Supers, Arrow Storm to Singularity, keep their hand sentences). The list for a skim: project files `todo-sweep/names/super-modifier-names.md`. Saved picks of a kind that moved out of a Super's 6 are dropped.
