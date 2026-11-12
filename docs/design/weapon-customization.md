# Weapon customization (decided and built 2026-11-03, numbers Proposed)

Ricardo, thread "Review weapon combat" (2026-11-03). Proposal and review in the project files: `weapon-review/review.md` and `weapon-review/engaging-weapon-combat.md`.

## The rule: zero configuration, depth on request
A player can go from level 1 to 30 without opening any of this. The defaults are the weapon's own moves; unlocks are silent (a line in the fight, nothing to pick); nothing is required to progress. A player who wants depth visits the **Weapon Master**. The same rule applies to every new system (Skill quests, Super modifiers).

## What a family has
Every main hand family (20) has:
- **3 Combo enders**: the Combo chain's third hit. The first is the family's heavy move (as before), the other two are new. They keep the weapon's one Combo box (reach, width, cone, 2026-11-01) and differ by timing, damage, step-in, push, a status or a shot.
- **3 Uniques** (Y): the family's Unique and two more, each a different shape.
- **Equally strong, different purposes** (Ricardo): none is an upgrade. A test keeps each new move's damage per frame between 55% and 160% of its family default's.
- **No new inputs**: X is still X and Y is still Y. The equipped ender is the third hit, the equipped Unique is Y.

Templates (`tools/gen_weapon_moves.py`): enders are **breaker** (single target, slower and harder), and a type ender: **rush** for Melee (the hit carries you forward), **shot** for Ranged and Magic (the hit looses the family's or its type's projectile), **smite** for Holy (sets the target Burning). Uniques are two of **impale** (single target), **lunge** (mobility), **cleave** (crowd in front), **nova** (crowd all around), **hook** (pull in), **volley** (fast shot), **bolt** (slow heavy shot), **repel** (knock away), picked so each family's three Uniques do different jobs.

| Family | Enders (default, 2nd, 3rd) | Uniques (default, 2nd, 3rd) |
|---|---|---|
| Bloodsand Axe | Axe Throw, Headsman's Chop, Hatchet Toss | Arena Cleave, Gut Hook, Arena Charge |
| Censer Flail | Smite, Censer Crush, Burning Incense | Orbiting Censer, Censer Smite, Chain Hook |
| Codex of Ages | Sacred Glyph, Tome Breaker, Page Bolt | Tome Slam, Page Storm, Codex Pull |
| Colosseum Halberd | Halberd Hurl, Pike Breaker, Spear Cast | Impaling Sweep, Whirling Halberd, Halberd Hook |
| Dawnbreaker | Dawn Smite, Sunfall, Searing Dawn | Dawn Cleave, Sunwheel, Radiant Rush |
| Dawnfist Wraps | Palm of Dawn, Rising Palm, Ki Wave | Fist Flurry, Sun Palm, Dawn Step |
| Elderthorn Spear | Spear Heavy, Heartpiercer, Thorn Charge | Impaling Lunge, Thorn Burst, Javelin |
| Galewing Recurve | Power Shot, Stave Strike, Snap Shot | Piercing Shot, Rapid Shot, Kick Away |
| Gloamfrost Spellblade | Gloam Wave, Gloam Cut, Frost Bolt | Storm Beam, Frost Nova, Blink Slash |
| Greatmaul | Maul Smash, Anvil Drop, Mountain Step | Colossus Crush, Titan Sweep, Ground Breaker |
| Kestrel Throwing Knives | Spinning Hurl, Heartseeker, Parting Knife | Quick Hurl, Knife Dance, Shadow Step |
| Sceptre of the Last Rite | Holy Orb, Last Rite, Sanctify | Rite of Judgment, Judgment Bolt, Consecrate |
| Litany Scroll | Illuminated Ray, Closing Verse, Spoken Ray | Recitation, Verse of Binding, Holy Word |
| Penitent's Lash | Overhead Lash, Penance Crack, Searing Lash | Scourge, Lash Pull, Judgment Crack |
| Rimeblood Kris | Rime Lunge, Rime Breaker, Ice Shard | Rime Stab, Frost Fan, Shadow Lunge |
| Staff | Arcane Bolt, Staff Breaker, Arcane Spark | Arcane Surge, Arcane Lance, Gravity Well |
| Thornroot Cudgel | Club Heavy, Rootbreaker, Bramble Charge | Briar Lash, Bramble Ring, Root Rush |
| Wand | Wand Blast, Hex Strike, Spark Flick | Spark Burst, Arc Nova, Hex Bolt |
| War Hammer | Hammer Crush, Skull Crack, Hammer Drive | Earthshaker, Skull Splitter, Hammer Rush |
| Windreaper | Leaping Reap, Reaper's Toll, Wind Blade | Reaping Gale, Gale Blade, Reaper's Hook |

## Weapon mastery (how the extras unlock)
- Each family has its own **mastery points**, saved on the character (`CharacterSheet.weapon_mastery`). Every hit landed with the main hand earns them: a Combo hit (light, medium or any ender) **1**, a Unique hit **3**. Blocked hits, other fighters' hits, the off hand and the Fists earn none.
- Counted in **dungeons, Survivor runs (solo and Online) and the Duel Pit**, not the training pen or Versus.
- **Ranks** at 300, 1000, 2200 and 4000 points (about 5, 15, 30 and 50 minutes with the weapon). Rank 1 unlocks the second ender, rank 2 the second Unique, rank 3 the third ender, rank 4 the third Unique. A new rank says so once in the fight ("War Hammer mastery 1: Skull Crack unlocked at the Weapon Master").
- Mastery follows the **family**, not the item: every tier of a War Hammer shares it.

## The Weapon Master
A new courtyard stop in the training yard, south of the pen's gate (west of the Helper until the organic layout of 2026-11-04; `CourtyardLayout.weapon_master`, `weapon_master.gd`), a figure by a weapon stand; not solid, works in Online courtyards too. Closed to a new character until the first loot (the exit gate) or level 3 (`StopReveal`). His page shows the main hand's family, its mastery rank and points, the 3 enders and 3 Uniques (name, purpose, frames, damage %, the Unique's Stamina; locked ones say which rank opens them), and **Recommended** (the newest unlocked of each). Picks are free and change any time (`CharacterSheet.weapon_picks`).

## How it is built
- `WeaponMoveSet` per family in `data/weapon_moves/<family>.tres` (and `index.tres`), written by `tools/gen_weapon_moves.py`, which also writes the 80 new moves next to the family's move files and hooks them into `art/human/rig.tres` (an ender plays its heavy's motion, a Unique its family Unique's) and `art/style/effects.tres` (element, melee and projectile shapes, the nova's area).
- `WeaponMastery.bake` puts the picks into a **copy of the main hand** when the fighter is built (`CharacterSheet.to_preset`): its heavy and Unique are swapped. The sim is unchanged, as with Skill upgrades and Survivor's Empower cards. Picks and mastery travel in the character code, so Online builds the same fighter.
- Tests: `tests/test_weapon_moves.gd`.

## Not built yet
- A balance sim run (ask first).
- **Built 2026-11-04 (Proposed):** the 80 new moves have arm motions of their own (`move_<id>` in `art/human/rig.tres`, `tools/gen_weapon_move_motions.py`, run after `gen_weapon_moves.py`: the borrowed motion changed by the template's kind, the final strike pose kept) and a pitch of their kind (`SoundMap.MOVE_KIND_PITCH`); an ender swings like its weapon (`SoundMap._weapon_of`). A move whose template does not fit its weapon has a hand-made motion instead (`OWN_MOTIONS` in the same generator: the Censer Flail's Impale drives the head straight at the target, 2026-11-04). The rest are not yet all seen or heard on a real GPU or speakers.
- Off hand weapons (dual wield) keep their own moves; mastery counts the main hand only.
- The Fists have no move set.

## Race Fighters and presets pick too (built 2026-11-12, Proposed)

Each of the 24 Race Fighters and each level 30 preset plays a fixed ender and Unique of its family (`RaceFighterData.ender_pick` / `unique_pick`, `FighterStats.ender_pick` / `unique_pick`, tables `PICKS` in `tools/gen_race_fighters.py` and `tools/gen_presets.py`), baked into a copy of the weapon by `WeaponPicks.baked` (the same bake `WeaponMastery.bake` uses): a Fighter when it is built, a preset where it becomes a fighter (`Versus.dress`, `TrainingRoom.load_preset`). The picks follow the Fighter's role (a sniper's slow hard arrow, a brawler's pull). A character borrowing a preset's gear gets the family's own moves, never the preset's picks. `tests/test_race_fighters.gd`.
