# Content Data Reference

How game content is stored: which resource types exist, what each field does, and how a `.tres` file is written by hand. Used by the content skills in `.claude/skills/` (the weapon class skills such as `create-bow`, and `create-special`, `create-super`, `create-ultimate`, `create-armor`). The scripts in `scripts/sim/` are the source of truth: if this page and a script disagree, the script wins, and this page should be fixed.

## Units
- **Frames** are sim ticks (60 per second). SF / AF / RF = `startup` / `active` / `recovery`.
- **Distances** in data are **pixels** (the sim converts them to 1/100 px).
- **Health, Stamina, Mana** in data are whole points (the sim stores them ×1000).
- **Speeds** are pixels per second.
- **Special cost** is in **bars** (1 for a Super, 3 for an Ultimate).
- Everything is an integer. No floats anywhere in `data/` or `scripts/sim/`.

## Enums (written as integers in `.tres`)

| Enum | Values |
|---|---|
| `ActionData.Kind` | 0 ATTACK, 1 PARRY, 2 DODGE, 3 BLOCK, 4 WEAPON_SWAP |
| `ActionData.Poise` | 0 LIGHT, 1 MEDIUM, 2 HEAVY, 3 SUPER, 4 ULTIMATE |
| `ActionData.GatlingSlot` | 0 NONE, 1 LIGHT, 2 MEDIUM, 3 HEAVY |
| `ActionData.WeaponClass` | Weapon and Skill types: 0 NONE (Neutral Skills; for `scaling_type`, the weapon's first type), 1 MELEE, 2 MAGIC, 3 HOLY, 4 RANGED |
| `ArmorData.Slot` | 0 HELM, 1 GLOVES, 2 CHEST, 3 PANTS |
| `ArmorData.Rarity` | 0 NORMAL, 1 UNCOMMON, 2 RARE, 3 LEGENDARY |
| `ArmorData.ArmorType` | 0 NONE (untyped, no requirement), 1 PLATE (Strength, defense), 2 ARCANE (Intelligence, Barrier), 3 DUELIST (Precision, Delayed damage), 4 VESTMENTS (Spirit, Health), hybrids needing both stats: 5 BRIGANDINE (Str / Prec), 6 TEMPLAR_MAIL (Str / Spirit), 7 BARKHIDE (Str / Int), 8 SHADOWWEAVE (Int / Prec), 9 RUNECLOTH (Int / Spirit), 10 PILGRIM_WRAPS (Prec / Spirit) |

## ActionData (`scripts/sim/action_data.gd`)
Every move: weapon attacks, parries, the dodge, Specials, Supers, Ultimates and their follow-ups.

| Field | Meaning |
|---|---|
| `id` | Unique `StringName`, snake_case, prefixed by its owner for weapon moves (`club_light`). Also the key in `art/human/rig.tres` `attack_motions`. |
| `display_name` | Shown in the HUD and menus. |
| `kind` | ATTACK, PARRY, DODGE or BLOCK (a shield's defense). |
| `startup`, `active`, `recovery` | SF / AF / RF. Tick 0 is the first SF frame; the first AF frame is tick `startup`. |
| `stamina_cost` | Paid in full when the action starts. 0 for Supers and Ultimates. |
| `damage` | **Spells (Magic and Holy Skills) and Neutral Skills**: damage per hit at 0 stats. Scaled by the attacker's stats (see StatScaling), then reduced by armor (`× 70 / (70 + defense)`, `SimConfig.defense_scale`), then soaked by the target's Barrier. Unused by attacks. |
| `damage_percent` | **Attacks** (a weapon's own moves, Melee and Ranged Skills): percent of the weapon's `damage` each hit deals (rounded to whole points at 0 stats). Weapon attacks follow their commitment (slower hits harder, see balance.md, 2026-10-21; the old defaults were light 60, medium 100, heavy 150); parries and guards 0. Strength's flat bonus joins a Melee weapon's damage on melee hits before the percent (other weapons get none); then the weapon's scaling and armor apply. A Skill with a weapon of its type in each hand averages the two hands (`StatRules.combine_hands`). |
| `hitstun`, `blockstun` | Frames the target is stunned on hit / on parry or block. |
| `poise` | Which ranks flinch. Weapon attacks: light, medium, heavy by slot. Specials: light, medium or heavy. Supers: SUPER. Ultimates: ULTIMATE. |
| `hitstop` | Frames both fighters freeze on contact (defender only if it flinches). Fists: 8 / 10 / 12. |
| `area_radius` | When above 0, the hitbox is a circle of this radius around the user instead of a rectangle in front (an area attack). Targets are pushed away from the user. |
| `reach`, `half_width` | Melee hitbox: `reach` px in front of the body edge, `half_width` px to each side. **Every weapon attack has one** (a reach or an `area_radius`), projectile or not; a test checks every attack in `data/weapons/`. An attack that fires a projectile keeps a short one (24 to 40): it can gatling, the projectile can't. 0 for parries. Optional for Specials, Supers and Ultimates that fire a projectile (0 = the projectile only). |
| `auto_face_range` | Proximity lock: turn toward an opponent this close when starting (the one closest to the held direction). Set on **light attacks only** (Fists 45, Club 50); other attacks and Skills (0) use the current weapon's light value. |
| `dodge_cancel_on_hit` | Can dodge-cancel on hit. Keep `true` (design rule). |
| `rehit_interval` | During AF, hit the same target again every N frames (a barrage). 0 = once. |
| `gatling_slot` | Place in the light → medium → heavy chain. Weapon attacks only; Specials, Supers and Ultimates are NONE. |
| `required_class` | Specials, Supers and Ultimates: the type (Melee, Magic, Holy, Ranged) of weapon needed in hand (either hand of the current weapon set; Fists are MELEE) to start it. It scales with the held weapons' scaling of that type, added together when both hands hold one. NONE = Neutral: needs no weapon, scales with `own_scaling`. Follow-ups use the same type. Weapon moves leave it at NONE. |
| `scaling_type` | A weapon's own attacks: which of the weapon's scalings they use. NONE = the weapon's first type (in the order Melee, Ranged, Magic, Holy). |
| `own_scaling` | Neutral Skills: a `StatScaling` sub-resource (e.g. Stomp, Rage Grab: Str 100). Empty = no scaling. |
| `requires_strength`, `requires_intelligence`, `requires_precision`, `requires_spirit`, `requires_dexterity` | Specials, Supers and Ultimates: stat points needed to learn and use the Skill (see [archetypes.md](../design/soft-classes/archetypes.md)). Shown in the Character tab; **not enforced** by the sim yet. 0 = none. |
| `is_special` | A Special (X / B / Y): costs Mana, deals Special damage, a heavy cancels into it on contact. |
| `mana_cost` | Specials only. |
| `projectile` | A `ProjectileData` fired on the first AF frame, with its own hitbox (its `radius`). A weapon attack keeps its melee hitbox too (a Skill may have one, but doesn't need to); one attack hits a target once, by whichever connects first (a multi-hit projectile counts the melee hit as its first hit and deals the rest). |
| `heal` | Health restored to the user on its first AF frame (Heal). Scales with stats like damage. |
| `no_hitbox` | The action hits nothing (Heal, buffs, teleports). |
| `super_cost` | Bars: 1 for a Super, 3 for an Ultimate. |
| `is_gauge_move` | `true` on Supers, Ultimates and every follow-up they chain into. |
| `cancels_anything` | The Ultimate: cancels any action, even on whiff. Ultimates only. |
| `contact_buff` | A `BuffData` applied to the attacker on contact (hit or block). |
| `hit_status` | A status effect (a `BuffData` from `data/statuses/`) put on the target on a hit (not a block or parry), replacing its current one. See [combat.md](../design/combat.md#status-effects-crowd-control). |
| `self_buff` | A `BuffData` applied to the user on the action's first AF frame, hit or miss. |
| `next_action` | Starts by itself when this action ends, free (a finisher). Its `startup` begins right after this action's last frame. |
| `block_stamina_drain_per_second`, `block_arc`, `guard_cancel_frames`, `guard_counter` | BLOCK only: Stamina per second while held past the AF (the AF is the minimum block), directions covered on each side of the facing, frames after a blocked hit (after the hit freeze) when LB gives `guard_counter` or the dodge cancels the blockstun. |
| `is_guard_counter` | The action only starts in a guard cancel window (e.g. the Shield Counter). It stands for the medium attack: give it the medium's gatling slot, and pressing LB again continues the chain. |
| `invulnerable_from`, `invulnerable_frames` | Frames (counted from tick 0) during which nothing can hit the user. Supers: `0` and `startup`. Ultimates: `0` and `startup + active`. |
| `push_distance`, `push_frames` | Push along the attacker's facing when the target flinches. Positive pushes back, negative pulls in. Never on parry. |
| `move_distance`, `move_start`, `move_frames` | The user travels this many px in its facing, starting on `move_start`, spread over `move_frames`. Negative moves backward. |
| `pass_through` | Passes through fighters while moving (Lightning Dash). |
| `stop_on_contact` | Movement stops once it connects (Rage Grab). |
| `stop_in_range` | Movement stops once another fighter is inside the hitbox: a step-in that only closes the gap to the attack's range (weapon attacks whose art is shorter than their range, see [balance.md](balance.md#attack-range-2026-10-17)). The AI counts the step in the attack's reach. |

## ProjectileData (`scripts/sim/projectile_data.gd`)
Hits with its action's damage, hitstun, poise, hitstop and push.

| Field | Meaning |
|---|---|
| `speed` | px per second along the shooter's facing (Fireball 330, beam 600). 0 = an area strike that stays where it spawns. |
| `lifetime` | Frames before it fades. Range = `speed × lifetime / 60`. |
| `radius` | px. |
| `spawn_distance` | px in front of the shooter's center. |
| `max_hits` | Hits before it's gone. More than 1 = a beam. |
| `hit_interval` | Frames between hits of a multi-hit projectile. |

## BuffData (`scripts/sim/buff_data.gd`)

| Field | Meaning |
|---|---|
| `id`, `display_name` | |
| `duration` | Frames (1200 = 20 s). |
| `poise_bonus` | Ranks added when attacked (1: a Normal-rank fighter ignores light attacks). |
| `cost_percent` | Stamina and Mana costs × this % (25 = 75% cheaper). |
| `move_speed_percent` | Movement speed in percent (130 = 30% faster). |
| `action_speed_percent` | Attacks and Specials play their SF and RF this much faster (AF unchanged). |
| `hit_bonus_damage` | Extra damage on every hit of a weapon attack or Special (a small lightning strike). |
| `refill_stamina_percent`, `refill_mana_percent` | Percent of the bar refilled when applied: a refill tier (33, 66 or 100) of `data/buff_tiers.tres`. |
| `rooted` | As a status effect: can't walk. |
| `dot_damage`, `dot_interval` | As a status effect: this much damage (after armor) every `dot_interval` frames, with no hitstun. 0 = none. |

As a status effect (`hit_status`), `move_speed_percent` and `action_speed_percent` below 100 slow the target down (Slow), and `duration` is cut on higher ranks.

## WeaponData (`scripts/sim/weapon_data.gd`)
`id` (also the art folder `art/weapons/<id>/`), `display_name`, `damage` (base damage: its attacks deal `damage_percent` of it), `two_handed` (`true` for two-handed weapons like the Spear: the off hand is ignored, and its scaling gets `StatRules.two_handed_scaling_percent`), `is_shield` (off hand only; its defense is a BLOCK), `weight` (counts toward equip weight), `scaling` (one `StatScaling` sub-resource: it converts into the wielder's Power, see StatRules.power), `melee`, `ranged`, `magic`, `holy` (its types: set at least one), `light_attack` (RB), `medium_attack` (LB), `heavy_attack` (RT), `defense` (LT). All four moves are required.

## StatScaling (`scripts/sim/stat_scaling.gd`)
`strength`, `dexterity`, `intelligence`, `precision`, `spirit`: weights in hundredths of a percent per **effective** stat point (after diminishing returns, see StatRules; 100 = +1% damage per point). Damage = `base × (10000 + Σ effective stat × weight) / 10000`, before armor (two-handed: the bonus × 120%). Example weights: War Hammer Strength 100; Staff, Wand and Catalyst Intelligence 100 + Precision 20; Sacred Mace Str 50 + Spirit 50; Hunting Bow Precision 100 + Dexterity 30. In a weapon `.tres`:

```
[ext_resource type="Script" path="res://scripts/sim/stat_scaling.gd" id="9_scaling"]

[sub_resource type="Resource" id="StatScaling_1"]
script = ExtResource("9_scaling")
strength = 100

[resource]
...
weight = 5
scaling = SubResource("StatScaling_1")
melee = true
```

A Neutral Skill's `own_scaling` is written the same way, as `own_scaling = SubResource("StatScaling_1")` in the ActionData.

## ArmorData (`scripts/sim/armor_data.gd`)
`id` (also the art folder `art/armor/<id>/`), `display_name`, `slot`, `rarity`, `armor_type` (see the enum above), `requirement` (points needed in the type's stat, or in **each** of a hybrid's two stats: Plate Strength, Arcane Intelligence, Duelist Precision, Vestments Spirit; below it the piece gives nothing, but its weight counts), `defense` (Plate, its hybrids and untyped pieces), `barrier` (Arcane and its hybrids: max Barrier added), `glancing_percent` (Duelist and its hybrids: percent of the Health damage from hits that becomes Delayed damage), `health` and `health_regen_milli` (Vestments and its hybrids: max Health added, and thousandths of Health regenerated per second), `weight`. Rarity only sets the number of gem slots (see [equipment-and-loot.md](../design/equipment-and-loot.md)); it never changes stats.

## FighterStats stats (`scripts/sim/fighter_stats.gd`)
`max_health`, `max_mana`, `max_stamina`, the regeneration numbers and `move_speed` are the **base** numbers (level 1, no stats). `level` (1 to 30; higher counts as 30), and the 7 stats `strength`, `intelligence`, `precision`, `spirit`, `dexterity`, `endurance`, `carry_weight`: 0 by default. What levels and stats add is in StatRules; the totals are on `FighterState` (`max_health()`, `max_mana()`, `max_stamina()`, `max_barrier()`).

`learned_specials`, `learned_supers`, `learned_ultimates`: every Skill the fighter learned on the way to its level (one Special every 3 levels, a Super every 5, an Ultimate every 10), equipped or not. Only shown (the Presets tab's "Also learned"); the Character tab can still equip any Skill.

## RaceData, UnitData and RaceBudget (`scripts/sim/race_data.gd`, `unit_data.gd`, `race_budget.gd`)
A fighter's `race` and `unit` (both optional: empty is a human Fighter) are set on its FighterStats. See [races.md](../design/races.md).
- **RaceData** (`data/races/<id>.tres`): `id`, `display_name`, `description`, the 8 star chart percents `health_percent`, `mana_percent`, `stamina_percent`, `spirit_percent`, `damage_percent`, `speed_percent`, `size_percent`, `carry_weight_percent` (100 = a human), and the passive: `passive_name`, `passive_text`, `dodge_distance_percent`. A new race must pass the budget: run `python3 tools/race_chart.py --check` and `tests/test_races.gd`.
- **UnitData** (`data/units/<id>.tres`): `category` (0 Soldier, 1 Fighter, 2 Boss, 3 Civilian), `health_percent`, `damage_percent`, `speed_percent`, `size_percent` (stacking on the race's), `rank` (poise: 0 Normal, 1 Champion, 2 Elite, 3 Boss) and what it can do: `allow_medium`, `allow_heavy`, `can_block`, `can_dodge`, `uses_skills`, `has_mana`, `has_super_gauge`. A boss also has a **kit** (2026-10-25, see [bosses](../design/bosses.md)): `weapon`, `specials`, `ai`, `phases` (`BossPhase`: `health_percent`, `action`), `ward_unit`, `ward_gain_per_second`, `ward_max`, `hover_px`. `ActionData` has `telegraphed` (the view draws the move's reach during its startup), `summon_unit` and `summon_count`; `ProjectileData` has `burst_radius` (a bomb: bursts when its lifetime ends); `AiProfile` has `special_weight`; for the skeleton bosses `UnitData` has `revives`, `bones_hits` and `rise_action` (a boss's bones), and `ActionData` has `guard_cut_percent` (a guard) and `min_boss_phase` / `max_boss_phase`; `DungeonTheme` has `boss_coins` and `boss_potions`.
- **Soldier level** (2026-10-25): a soldier's `FighterStats.level` (1 to 30) adds `StatRules.soldier_damage_per_level_percent` (5) of its damage per level past 1, on top of the Health every fighter gets per level.
- **Soldier gear** (2026-10-25): `RaceData.soldier_weapons` lists the weapons the race's soldiers carry, each with `WeaponData.soldier_unit` (`&"grunt"`, `&"champion"`, `&"elite"`; empty = a normal weapon); `UnitData.helm`, `gloves`, `chest`, `pants` are the armor its soldiers wear and `ArmorData.soldier_gear` tags it. Keep both out of `data/training_catalog.tres` (a test checks it). `FighterStats.equipped_as_soldier(variant)` puts them on. A soldier weapon follows the same weapon rules as any (`data/weapons/<id>/`), needs `rig.tres` arm motions and `effects.tres` looks like any weapon, and its art is `art/weapons/<id>/weapon.png`; soldier armor art is `art/armor/<piece>/`.
- **RaceBudget** (`data/races/budget.tres`): the points per percent of each stat (`<stat>_weight`), `tolerance`, `min_percent`, `max_percent`, `min_cons`.

## SimConfig (`scripts/sim/sim_config.gd`, `data/sim_config.tres`)
Global combat numbers. The ones the balancing pass (2026-10-14) set:

| Field | Value | Meaning |
|---|---|---|
| `defense_scale` | 50 | Damage taken × `scale / (scale + total defense)`: 10 defense cuts about 17%, 30 about 38%. |
| `mana_gain_percent` | 100 | Mana restored by weapon attack damage, in percent of the damage dealt. |
| `super_bars`, `super_bar_size` | 3, 100 | The Super gauge: 3 bars of 100 points. |
| `super_gain_milli_per_damage` | 300 | Thousandths of a gauge point the attacker gains per point of damage dealt (weapon attacks and Specials). |
| `super_taken_milli_per_damage` | 150 | Thousandths of a gauge point the target gains per point of damage taken (half the dealt rate). With 300 and 150, the average level 30 duel round (775 dealt, 775 taken) makes about 3.5 bars. |
| `root_immunity_frames` | 90 | After a root ends, roots can't land for this long. |
| `status_rank_cut_percent` | 30 | Status effects last this much less per rank above Normal. |

## StatRules (`scripts/sim/stat_rules.gd`)
What levels and stats do. Set on `SimConfig.stat_rules` (empty = the defaults). Every number is a **Proposed** first pass except the diminishing returns.

| Field | Default | Meaning |
|---|---|---|
| `thresholds`, `percents` | [20, 60, 80], [120, 100, 75, 50] | Diminishing returns: points up to each threshold are worth that percent. Effects use effective points in thousandths (`effective_milli`: 20 points give 24000). |
| `stat_points_per_level` | 5 | Per level past 1. |
| `health_per_level`, `mana_per_level`, `stamina_per_level`, `carry_capacity_per_level` | 22, 1, 4, 1 | Added per level past 1. |
| `base_carry_capacity` | 20 | Carry capacity at level 1 with no Carry Weight. |
| `free_skill_weight` | 1 | The raffle tickets of a Skill with no requirements (the Neutral body Skills); see [skills.md](../design/skills.md#the-offer-raffle-decided-2026-10-16-reworked-2026-10-18-built-on-the-characters-screen). |
| `offer_lookahead_points` | 9 | A Skill can be offered while the character is at most this many stat points short of its requirements (all its stats added up). |
| `offer_missing_point_penalty` | 2 | Raffle tickets a Skill loses per point the character is short of its requirements. |
| `two_handed_scaling_percent` | 120 | Two-handed weapons get this percent of their scaling bonus (+20%). |
| `dual_wield_bonus_percent` | 0 | Extra damage, in percent, when a Skill uses both hands (the parked dual wielding bonus). |
| `melee_bonus_milli_per_point` | 125 | Strength: flat damage added to the base of melee hits (before the attack percent and scaling), in thousandths per effective point (+0.125). Only Melee weapons (their attacks and the Melee Skills they power); not other weapons, Neutral Skills, spells or projectiles. |
| `mana_per_point`, `mana_regen_milli_per_point` | 4, 200 | Intelligence: max Mana, and Mana per second in thousandths (+0.2). |
| `stamina_cost_cut_per_point`, `stamina_cost_cut_cap` | 8, 500 | Precision: Stamina cost cut in tenths of a percent (−0.8% per point, cap −50%). Also cuts a held block's drain. |
| `points_per_dodge_iframe`, `dodge_iframes_cap` | 6, 6 | Precision: +1 dodge i-frame per 6 effective points, up to 6, taken from the start of the dodge's RF. |
| `super_gain_percent_at_first_level` | 175 | Super gauge gain at level 1, in percent; slides down evenly to 100% at `max_level`. |
| `super_gain_percent_per_point`, `super_capacity_milli_per_point` | 3, 4000 | Spirit: Super gauge gain (+3%, on gauge from damage dealt and taken) and capacity (+4 gauge points) per effective point. |
| `action_speed_per_point`, `move_speed_per_point` | 4, 4 | Dexterity: tenths of a percent faster (+0.4%). Action speed skips SF and RF frames of attacks and Specials only. |
| `stamina_per_point` | 3 | Strength: max Stamina per point. |
| `health_regen_seconds`, `mana_regen_seconds`, `stamina_regen_seconds` | 60, 30, 10 | Seconds to refill each from empty (decided 2026-10-27), the same for everyone. |
| `carry_capacity_per_point` | 1 | Carry Weight. |
| `health_per_point` | 4 | Health stat (`FighterStats.vitality`): flat Health per effective point, before the armor's Percent Health. |
| `barrier_delay_ticks`, `barrier_refill_ticks`, `barrier_overflow_percent` | 600, 600, 100 | Barrier: ticks without damage before it refills, ticks from empty to full, and the share of the breaking hit's rest that goes into Health. |
| `stagger_interval_ticks`, `stagger_tick_percent`, `stagger_min_tick_damage`, `stagger_recovery_percent` | 60, 10, 10, 100 | Delayed damage: ticks between Delayed damage ticks, the percent of what's left each tick deals (Barrier first, then Health), the least a tick deals, and the percent of the damage dealt that comes off it. |

## Sim events
A `hit` event carries `damage` (after armor, Barrier included), `lightning` (a buff's bonus strike) and `barrier` (how much of it the Barrier soaked; the rest went into Health). A `status` event (`target`, `status`) says a status effect landed; a `dot` event (`target`, `damage`, `status`) is one tick of damage over time.

## FighterStats loadout fields (`scripts/sim/fighter_stats.gd`)
`weapon` (main hand), `off_hand` (a one-handed weapon or shield: gives the medium and defense next to a main-hand weapon), `weapon_2` and `off_hand_2` (the second weapon set, switched with RT + LT), `dodge`, `specials` (array of 3: X, B, Y), `supers` (array of 2), `ultimate`, `specials_2`, `supers_2`, `ultimate_2` (the Skills of weapon set 2; an empty slot uses set 1's), `helm`, `gloves`, `chest`, `pants`, `ai`. The player is `data/fighters/player.tres`, the Brigand is `data/fighters/brigand.tres`.

## Where files go

| Content | Data | Art |
|---|---|---|
| Weapon | `data/weapons/<weapon>/<weapon>.tres` + `light.tres`, `medium.tres`, `heavy.tres`, `parry.tres` | `art/weapons/<weapon id>/weapon.png` |
| Armor in a set | `data/armor/<set>/<slot>.tres` (`helm`, `gloves`, `chest`, `pants`) | `art/armor/<armor id>/` |
| Armor not in a set | `data/armor/standalone/<armor id>.tres` | `art/armor/<armor id>/` |
| Special | `data/specials/<id>.tres` (+ `<id>_projectile.tres`) | arm motion in `art/human/rig.tres` |
| Super / Ultimate | `data/supers/<id>.tres` (+ projectile, follow-ups, buff) | arm motion in `art/human/rig.tres` |
| Preset character | `data/presets/<archetype>_<weapon family>.tres` (written by `tools/gen_presets.py`) (a FighterStats: level, stats, weapons, armor, Skills of both sets, learned Skills) | |

## Training catalog (`scripts/game/training_catalog.gd`)
`data/training_catalog.tres` lists what the Training Room's Loadout tab offers: `weapons`, `armor` (all slots; the tab sorts them), `specials`, `supers`, `ultimates`, and `presets` (FighterStats in `data/presets/`: the Presets tab's characters; the first is the starting loadout). Add new content to the matching array. The design-rules test (`test_training_catalog_follows_design_rules`) checks every entry.

## Writing a `.tres` by hand
Copy the closest existing file and change it. The header names the script class; each referenced resource is an `ext_resource` with a unique id.

```
[gd_resource type="Resource" script_class="ActionData" format=3]

[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="1_script"]
[ext_resource type="Resource" path="res://data/specials/fireball_projectile.tres" id="2_projectile"]

[resource]
script = ExtResource("1_script")
id = &"fireball"
display_name = "Fireball"
startup = 14
active = 2
recovery = 16
projectile = ExtResource("2_projectile")
```

- Fields left out use the script's default.
- After adding a new `class_name` script, run `godot --headless --path . --import`.
- Check that every file loads: run the test suites (they preload the data).

## Art hooks
- `art/human/rig.tres` `attack_motions` maps an action id to a motion in `motions` (unlisted ids play `default_motion`). A motion is data: `windup` (the swinging arm's pose at the end of SF), `strike` (the poses it sweeps through in AF), `off` (the other arm's pose), and the flags `both` (both arms play the swing), `spin` (the fighter turns through AF) and `barrage` (the arms take turns), the body moves `hop` (px the fighter rises over the move's travel or AF), `crouch` (px the body drops through SF and AF), `lean` (the body's lean in AF), `stride` (legs planted wide), `kick` (a leg kicks out in AF, rising to this many radians; sized by `kick_length`, `kick_width` and colored by `kick_leg_color` on the rig) and `kick_flurry` (kicks high and low by turns), plus `wrist` (default 1: how much the wrist turns the weapon ahead of the arm; low values make the weapon follow the arm, for overhead smashes and wide sweeps). Poses are (forward, outward, up) arm directions. Every weapon has its own motions (e.g. `jab` / `hook` / `haymaker`, `thrust` / `spear_lunge`, `staff_jab` / `staff_sweep` / `cast`, `bow_shot` / `bow_power`), as does every Special, Super and Ultimate.
- Two-handed weapons are held in both hands: one hand holds the butt near the hip and the other grips `two_hand_grip` px up the shaft. The hand nearer the camera holds the butt, so both hands stay in view from every facing. Weapons in `off_hand_held` (the bow) are held in the off hand while the main hand draws.
- All sprite art is low poly, from `tools/gen_lowpoly_art.py`: the base human in `tools/lowpoly/human.py`, armor in `armor.py` (see the create-armor Claude skill), weapons in `weapons.py` (modeled along -z from the grip at the origin; canvas sizes in `WEAPONS`, in screen px; bows and the shield are centered). Files are saved at 3x (`RES` in `mesh.py`). Part canvases are in `human.py` (`LEGS`, `BODY`, `HEAD`, `ARM`, with how far each reaches below its anchor). Draw the 5 directions S, SE, E, NE, N; the other 3 are mirrored.
- Projectiles, strikes (speed 0) and area attacks are drawn by `scripts/game/arena_view.gd` from their action's look in `art/style/effects.tres` (`EffectLooks`): an element for the colors and a shape (`projectile_shapes`, `area_shapes`, and `melee_shapes` for unarmed blows drawn on the target: fist, palm, kick, knee, crash). See [art-style.md](../design/art-style.md#skill-effects) for the shapes.
