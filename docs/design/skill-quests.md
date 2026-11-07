# Skill quests v3: quests that make sense

Decided 2026-11-04 (Ricardo: "the quests look pretty dumb, it's only use stuff, redo the entire thing"). Every number is **Proposed**. This replaces the quest wording and counters of [skill-rework.md](skill-rework.md) section 4 (the ladders, their themes and the book stay) and keeps section 11's rule: **a count is a play time times how often the thing happens**.

## 1. What was wrong

Every step of every ladder said the same thing: "Land N hits with Melee weapons". A quest should tell you **what the Skill is for** and ask you to practise it, using only what you already have.

## 2. The three rules

1. **Always achievable.** A step can only ask for something the character can already do: the universal kit (Combo, Unique, Defend, Dodge, the Super gauge), or a Skill learned in an earlier step of the same ladder. So **no step asks for a heal before the ladder has given a heal**, no step asks for a Mark before a Mark Skill. The generator checks it; a test fails if a step's counter needs a feature no earlier step gives.
2. **The quest matches the Skill.** The Skill a step teaches has a purpose (`data/skill_purposes.json`: reversal, mobility, starter, finisher, control, crowd clear, ...) and features (it heals, Marks, burns, roots, has Hyperarmor, a familiar). The quest asks for the act that purpose is about.
3. **Variety by design.** A ladder mixes kinds of condition: stats, level, practising the Skill you just learned, the theme's own act, the purpose's act and a one-run feat. No two steps in a row are the same kind.

## 3. The vocabulary (what a quest can ask)

| Kind | Example quest line | Counter | Needs |
|---|---|---|---|
| **Stats** | Reach 20 Strength | the character's stats | nothing |
| **Level** | Reach level 12 (and 30 Strength) | level and stats | nothing |
| **Practice** | Land 40 hits with *Cleave* | hits with that one Skill (`use:<skill>`) | the earlier step's Skill |
| **Weapon type** | Land 300 hits with Melee weapons | `hits_<type>` | a weapon of the type |
| **Kills** | Defeat 60 enemies / 100 Goblins / 25 Champions or Elites | `kills`, `kills_<race>`, `kills_elite` | nothing |
| **Defend** | Block 40 attacks / Parry 20 attacks / 10 Perfect parries | `blocks`, `parries`, `perfect_parries` | nothing (block needs an off hand: offered only when the ladder's stats fit one) |
| **Dodge** | Dodge through 30 attacks | `evades` | nothing |
| **Get hit** | Take 100 hits and stay standing / Take 40 hits in Hyperarmor | `hits_taken`, `armored_hits` | nothing / a Hyperarmor Skill |
| **Come back** | Recover from under 25% Health 5 times | `comebacks` | nothing |
| **Combo** | Finish 50 Combo chains / Defeat 30 enemies with a Combo's last hit | `chains`, `chain_kills` | nothing |
| **Poise** | Stagger 20 enemies | `staggers` | nothing |
| **Crowd** | Hit 3 or more enemies with one move 20 times | `multi_hits` | nothing |
| **Range** | Land 50 hits from far away (300 px or more) | `far_hits` | a ranged move (weapon or earlier Skill) |
| **Status** | Burn 30 enemies / Root 15 enemies | `status_<id>` | an earlier Skill that inflicts it |
| **Class act** | Heal 800 Health / Land 60 hits on Marked enemies / 80 familiar hits | `healed`, `mark_hits`, `familiar_hits` | an earlier Skill with that unique |
| **Skills** | Cast 40 Specials / Use your Super 8 times | `specials_cast`, `supers_used` | nothing |
| **Feat (one run)** | In one run: 15 Perfect parries / clear a floor without falling / 10 kills with one Super | the best of one run (`best:<counter>`) | as its counter |
| **Places** | Clear 3 dungeon floors / Survive 10 minutes in a Survivor run | `floors`, `survivor_minutes` | nothing |

## 4. The shape of a ladder (5 to 7 Skills)

| Step | Kind | Why |
|---|---|---|
| 1 | **Stats** of its Skill | always achievable: you see the ladder once you can learn it |
| 2 | **Practice** with step 1's Skill | learn the new tool |
| 3 | the **purpose** of step 3's Skill (table 5), else the **theme act** | learn what the next Skill is for |
| 4 | **Level** and stats | a breather that comes with play |
| 5 | the **theme act** (Melee hits, Hyperarmor hits, heals, Mark hits) | the ladder's identity |
| 6 | a **feat** in one run, from the purpose of step 6's Skill | a challenge, not a grind |
| 7 | **Level** and stats | the capstone comes with investment |

A step whose wanted kind is not achievable yet (rule 1) falls back to the next kind in the row: purpose, then theme act, then a universal kind matching the purpose (table 5's last column).

## 5. Purpose to quest

| Purpose | The quest | Universal fallback |
|---|---|---|
| Reversal | Perfect parries (feat: in one run) | Parry attacks |
| Mobility | Dodge through attacks | Dodge through attacks |
| Combo starter | Finish Combo chains | Finish Combo chains |
| Combo extender | Land hits with Skills right after a Combo (practice the earlier Skill) | Finish Combo chains |
| Combo finisher | Defeat enemies with a Combo's last hit or a Skill | Defeat enemies |
| Control | Inflict the earlier Skill's status | Stagger enemies |
| Crowd clear | Hit 3 or more with one move | Defeat enemies |
| Burst | Defeat Champions or Elites | Stagger enemies |
| Displacement | Hit 3 or more with one move | Stagger enemies |
| Zoning | Hits from far away | Defeat enemies |
| Buff | Cast Specials | Cast Specials |
| Sustain | Heal Health (an earlier heal) | Recover from under 25% Health |
| Poke | Land hits with Specials | Cast Specials |

## 6. The other pages

- **Ascension** (the pinnacle): only the stats, the deep investment in the archetype's stat: **122** (61 and 61 for a hybrid). The page shows the stat's progress ("Strength 84 / 122"), never a count (built 2026-11-04).
- **Races**: a Special at 100 kills of the race, a 1-bar Super at **25 Champions or Elites** of the race, the 3-bar Super at 1000 kills.
- **Boss trophies** and **deeds** stay (beat the boss; Perfect parries, Survivor minutes, Duel Pit wins).

## 7. Counting

`SuperTally` counts the new counters from the sim's events (block, parry, evade, hit, ko, status, stagger, heal, deflect) and the fighter's state; a feat keeps the best of one run beside the total. Survivor runs still add a quarter (`SURVIVOR_SHARE`), deeds and bosses in full. Rates for the new counters start as guesses and are measured with `tools/skill_quest_rates.gd` (both modes), then the generator writes the counts.

## 8. Saves

Skills already learned stay learned. Old counters stay in `quest_flags` and are unused; the new ones start at 0 (one exception, section 9: a ladder's own weapon type count keeps counting toward its theme step).

## 9. Built (2026-11-04, numbers Proposed)

`SuperTally` counts every counter of table 3 (`guards` is blocks and parries; `poise_breaks`, `multi_hits`, `far_hits`, `status_<id>`, `use:<skill>` and `cast:<skill>`, `floors` and `floors_clean` from the dungeon's end) and writes `best:<counter>` (the best of one run, at the mode's share) in `save_into`. `tools/gen_skill_quests.gd` builds each step from `SHAPE` and the purpose table (`PURPOSE_COUNTERS`), checks rule 1 with `SkillQuests.features_of` / `needs_of` and writes the step's `kind`, `counter`, `count`, `text` and `needs`. `SkillQuests.goal` / `progress_text` show a level step as "Level 8 / 12" and a stats step (the Ascension) as "Strength 84 / 122" with a bar. `tests/test_skill_quests.gd` fails when a step needs a feature no earlier step gives, when a Healing ladder asks for heals in its first two steps, when two steps in a row share a kind, and tests the new counters in small sims. Rates: [skill-quest-rates.md](../content/skill-quest-rates.md).

**Where building changed the plan** (Claude's choices):
- **The purpose step falls back to the purpose's universal act, not the theme act**, and also when the purpose's act *is* the theme act (a Healing ladder's sustain step asks for comebacks, since step 5 asks for heals): more kinds per ladder (rule 3).
- **Practice counts casts for a Skill that can't hit** (a self heal, a buff): "Use *Mending Light* 30 times".
- **Defend quests ask for parries, not blocks**: a block needs an off hand and a two-handed weapon has none. `guards` (blocks and parries) is counted, not asked yet.
- **"Stagger" reads "Break the poise of N Champions, Elites or Fighters"** (`poise_breaks`: a hit that makes one flinch out of no hitstun; a Grunt flinches at any hit, a boss never), so it is not mistaken for the Staggered status, which has its own line ("Leave N enemies Staggered").
- **Far is 200 px** (body edges), not 300: the measuring Ranger bot landed almost nothing from 300.
- **A feat asks for what 8 minutes give** (`FEAT_MINUTES`, a good floor; floors last about 6), times the counter's rate.
- **A counter that needs an earlier Skill counts only the minutes since that step** (practice, a status, heals): the count is (minutes now minus minutes when that Skill was learned) times the rate.
- **A ladder's own counters keep their key** (`skillq:<counter>@<ladder>`): the hits a character already landed with a ladder's weapon type count toward that ladder's theme step, which asks the same thing. Every other old counter is unused.

**Settled the same day** (Ricardo: "Do all that is not settled please"; Proposed):
- **A two-type weapon counts for both its types** (a Sacred Mace hit is a Melee hit and a Holy hit), so the hybrids' Holy and Ranged ladders move.
- **The rates bot plays like a person** (`tools/skill_quest_rates.gd`, `Player`): Combo, Unique and Super automatic while an enemy is near, a Special by hand about every 2.5 seconds (automation fires one the moment it can, so the Combo never came out), and once a chain starts, the Combo alone until its last hit; of the melee attacks that start within 150 px it presses Defend at 30% (2 to 14 frames before the hit, so about 5 in 13 of its parries can be Perfect; with an off hand Defend is a held block) and Dodge at 15% (1 to 3 frames before), the rest it takes; a ranged player (no Melee main hand) backs off under 70 px for at most 1.5 seconds (holding farther away left automation out of range and the floors unfinished). RATES come from the full 180-floor measurement ([skill-quest-rates.md](../content/skill-quest-rates.md)).
- **A level step is a milestone**: its Skill's total requirement / 3 (a character with 4 points a level in its stats meets the Skill near total / 4), at least level 6 at step 4 (2 for a theme's first ladder, 2026-11-07, section 10) and 12 at step 7 (step 4 comes about 35 minutes after the ladder opens and step 7 about 95; a dungeon covers 5 levels in about half an hour), 5 more for each later part of a theme (II, III), and 3 over the ladder's level step before. "Reach level 3" is gone: the first Healing ladder reads level 6 and 12, the first Melee ladder level 6.
- **The two feats of their own**: a crowd clear or burst Super's feat is "Defeat N enemies with one use of your Super" (`best:super_cast_kills`, the most one cast defeated, kept in full in every mode; the fixed kit always holds a Super), and a sustain Skill's feat is "Clear 2 dungeon floors without falling" (`floors_clean`, since the ladder opened).

**Example ladders** (as the book reads them, 2026-11-05):

| Healing (Spirit) I | Melee (Strength) I |
|---|---|
| *Mending Light*: Reach 6 Spirit | *Skull Cracker*: Reach 6 Strength |
| *Temple Bell*: Use Mending Light 10 times | *Chain Snap*: Land 15 hits with Skull Cracker |
| *Warding Word*: Recover from under 25% Health 4 times | *Gut Cleave*: Hit 3 or more enemies with one move 8 times |
| *Penitent Prayer*: Reach level 6 | *Gut Hook*: Reach level 6 |
| *Psalm of Mending*: Heal 1550 Health | *Beast Lunge*: Land 970 hits with Melee weapons and Skills |
| *Shove of Faith*: Clear 2 dungeon floors without falling | *Mountain Shove*: In one run: hit 3 or more enemies with one move 3 times |
| *Incense Trail*: Reach level 12 | |

## 10. Continuous pacing (2026-11-06, Ricardo: "make the progression more continuous")

The level steps clumped at 6, 11 to 12, 17, 21 to 22 and 30, so levels 7, 13 to 15, 19 to 20 and 23 to 25 gave nothing new. Each level step is now pushed later by 0 to 3 levels (`LEVEL_SPREAD`, staggered by ladder number and step, never above 29 unless the stats already need level 30), keeping the gap between a ladder's level steps. Result: Skills open at every level from 1 to 28 (the earliest-level map is in project files `skill-progression/pacing-map.md`); 34 capstones still wait for level 30 because they need 87+ stat points. Numbers Proposed.

**Per archetype (2026-11-06, Ricardo: "do it per archetype")**: the first spread was a flat 0 to 3 push, which still left each archetype about 10 levels with nothing new. Each level step now has its own push (`LEVEL_OFFSETS` in `tools/gen_skill_quests.gd`, 0 to 5 levels, found by a search over every archetype's pool plus the Neutral body Skills), which cuts the levels with nothing new to 3 to 9 per archetype. The map is in project files `skill-progression/pacing-by-archetype.md`. Redo the search when ladders change.

**Fixing the gaps with the current Skills (2026-11-06, Ricardo: "we can work with the current skill set")**: the first per-archetype map ignored that the Bare hands ladders open one after another (`after`), so it put 15 Neutral Skills at level 1. With the chain modelled, the PR before this one left about 2x the gaps of the best spread. The search now models the chain and may push a level step up to 8 levels (`LEVEL_OFFSETS`); levels with nothing new are 2 to 10 per archetype (5 to 10 before the fix, the early levels 2 to 4 are stat-gated and need new Skills to fill). Map: project files `skill-progression/pacing-by-archetype.md`.

**Early levels (2026-11-07, Ricardo: "reshuffle skills to have more 2-4 level skills")**: levels 2 to 4 were thin because step 4 of every ladder asked for at least level 6. The first level step of a theme's first ladder (step 4, part I) now has a floor of level 2 (`LEVEL_EARLY_FLOOR`) and its push is cut by 4 (`LEVEL_EARLY_CUT`), so the cheap Skills open at levels 2 to 5 and dear ones stay where their stat requirement (total / 3) puts them. Later steps and parts keep their floors (6 and 12, +5 a part). Section 5's old rule "at least level 6 at step 4" reads level 2 for the first ladder of a theme. `tests/test_skill_quests.gd` now checks the lowest level step is 2 to 4. Numbers Proposed.
