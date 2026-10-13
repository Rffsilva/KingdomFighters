# Content Data Reference

How game content is stored: which resource types exist, what each field does, and how a `.tres` file is written by hand. Used by the content skills in `.claude/skills/` (`new-weapon`, `new-special`, `new-armor`, `new-super`, `new-ultimate`). The scripts in `scripts/sim/` are the source of truth: if this page and a script disagree, the script wins, and this page should be fixed.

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
| `ActionData.WeaponClass` | 0 NONE (Neutral Skills only), 1 MELEE (Martial), 2 MAGIC, 3 HOLY (Incantations), 4 RANGED |
| `ArmorData.Slot` | 0 HELM, 1 GLOVES, 2 CHEST, 3 PANTS |
| `ArmorData.Rarity` | 0 NORMAL, 1 UNCOMMON, 2 RARE, 3 LEGENDARY |

## ActionData (`scripts/sim/action_data.gd`)
Every move: weapon attacks, parries, the dodge, Specials, Supers, Ultimates and their follow-ups.

| Field | Meaning |
|---|---|
| `id` | Unique `StringName`, snake_case, prefixed by its owner for weapon moves (`club_light`). Also the key in `art/human/rig.tres` `attack_motions`. |
| `display_name` | Shown in the HUD and menus. |
| `kind` | ATTACK, PARRY, DODGE or BLOCK (a shield's defense). |
| `startup`, `active`, `recovery` | SF / AF / RF. Tick 0 is the first SF frame; the first AF frame is tick `startup`. |
| `stamina_cost` | Paid in full when the action starts. 0 for Supers and Ultimates. |
| `damage` | At 0 stats. Scaled by the attacker's stats (see StatScaling), then reduced by armor (`× 100 / (100 + defense)`). |
| `hitstun`, `blockstun` | Frames the target is stunned on hit / on parry or block. |
| `poise` | Which ranks flinch. Weapon attacks: light, medium, heavy by slot. Specials: light, medium or heavy. Supers: SUPER. Ultimates: ULTIMATE. |
| `hitstop` | Frames both fighters freeze on contact (defender only if it flinches). Fists: 8 / 10 / 12. |
| `area_radius` | When above 0, the hitbox is a circle of this radius around the user instead of a rectangle in front (an area attack). Targets are pushed away from the user. |
| `reach`, `half_width` | Melee hitbox: `reach` px in front of the body edge, `half_width` px to each side. 0 for projectile moves and parries. |
| `auto_face_range` | Proximity lock: turn toward an opponent this close when starting. **Light attacks only** (Fists 45, Club 50). |
| `dodge_cancel_on_hit` | Can dodge-cancel on hit. Keep `true` (design rule). |
| `rehit_interval` | During AF, hit the same target again every N frames (a barrage). 0 = once. |
| `gatling_slot` | Place in the light → medium → heavy chain. Weapon attacks only; Specials, Supers and Ultimates are NONE. |
| `required_class` | Specials, Supers and Ultimates: the weapon class needed in hand (either hand of the current weapon set; Fists are MELEE) to start it, and whose weapon it scales with. NONE = Neutral: works with any weapon, scales with the main hand's weapon. Follow-ups use the same class. Weapon moves leave it at NONE. |
| `is_special` | A Special (X / B / Y): costs Mana, deals Special damage, a heavy cancels into it on contact. |
| `mana_cost` | Specials only. |
| `projectile` | A `ProjectileData` fired on the first AF frame. The action then has no melee hitbox. |
| `heal` | Health restored to the user on its first AF frame (Heal). Scales with stats like damage. |
| `no_hitbox` | The action hits nothing (Heal). |
| `super_cost` | Bars: 1 for a Super, 3 for an Ultimate. |
| `is_gauge_move` | `true` on Supers, Ultimates and every follow-up they chain into. |
| `cancels_anything` | The Ultimate: cancels any action, even on whiff. Ultimates only. |
| `contact_buff` | A `BuffData` applied to the attacker on contact (hit or block). |
| `self_buff` | A `BuffData` applied to the user on the action's first AF frame, hit or miss. |
| `next_action` | Starts by itself when this action ends, free (a finisher). Its `startup` begins right after this action's last frame. |
| `block_stamina_drain_per_second`, `block_arc`, `guard_cancel_frames`, `guard_counter` | BLOCK only: Stamina per second while held past the AF (the AF is the minimum block), directions covered on each side of the facing, frames after a blocked hit (after the hit freeze) when LB gives `guard_counter` or the dodge cancels the blockstun. |
| `is_guard_counter` | The action only starts in a guard cancel window (e.g. the Shield Counter). It stands for the medium attack: give it the medium's gatling slot, and pressing LB again continues the chain. |
| `invulnerable_from`, `invulnerable_frames` | Frames (counted from tick 0) during which nothing can hit the user. Supers: `0` and `startup`. Ultimates: `0` and `startup + active`. |
| `push_distance`, `push_frames` | Push along the attacker's facing when the target flinches. Positive pushes back, negative pulls in. Never on parry. |
| `move_distance`, `move_start`, `move_frames` | The user travels this many px in its facing, starting on `move_start`, spread over `move_frames`. Negative moves backward. |
| `pass_through` | Passes through fighters while moving (Lightning Dash). |
| `stop_on_contact` | Movement stops once it connects (Rage Grab). |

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
| `refill_stamina`, `refill_mana` | Refill to full when applied. |

## WeaponData (`scripts/sim/weapon_data.gd`)
`id` (also the art folder `art/weapons/<id>/`), `display_name`, `two_handed` (`true` for two-handed weapons like the Spear: the off hand is ignored), `is_shield` (off hand only; its defense is a BLOCK), `weapon_class` (MELEE by default; MAGIC, HOLY or RANGED), `scaling` (an array of `StatScaling`, written as sub-resources; with several, the one giving the most damage is used), `light_attack` (RB), `medium_attack` (LB), `heavy_attack` (RT), `defense` (LT). All four moves are required.

## StatScaling (`scripts/sim/stat_scaling.gd`)
`strength`, `dexterity`, `endurance`, `intelligence`, `precision`: weights in hundredths of a percent per stat point (100 = +1% damage per point). Damage = `damage × (10000 + Σ stat × weight) / 10000`, before armor. Class defaults: Melee Strength 100; Magic Intelligence 100 + Precision 20; Holy two entries, Strength 50 + Endurance 50 and Endurance 50 + Intelligence 50; Ranged Precision 100 + Dexterity 30. In a weapon `.tres`:

```
[ext_resource type="Script" path="res://scripts/sim/stat_scaling.gd" id="9_scaling"]

[sub_resource type="Resource" id="StatScaling_1"]
script = ExtResource("9_scaling")
strength = 100

[resource]
...
scaling = Array[ExtResource("9_scaling")]([SubResource("StatScaling_1")])
```

## ArmorData (`scripts/sim/armor_data.gd`)
`id` (also the art folder `art/armor/<id>/`), `display_name`, `slot`, `rarity`, `defense`, `weight`. Rarity only sets the number of gem slots (see [equipment-and-loot.md](../design/equipment-and-loot.md)); it never changes stats.

## FighterStats stats (`scripts/sim/fighter_stats.gd`)
`strength`, `dexterity`, `endurance`, `intelligence`, `precision`: 0 by default (base damage). For now they only scale damage and heals.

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
| Preset character | `data/presets/<id>.tres` (a FighterStats: weapons, armor, stats, Skills of both sets) | |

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
- `art/human/rig.tres` `attack_motions` maps an action id to a motion in `motions` (unlisted ids play `default_motion`). A motion is data: `windup` (the swinging arm's pose at the end of SF), `strike` (the poses it sweeps through in AF), `off` (the other arm's pose), and the flags `both` (both arms play the swing), `spin` (the fighter turns through AF) and `barrage` (the arms take turns), plus `wrist` (default 1: how much the wrist turns the weapon ahead of the arm; low values make the weapon follow the arm, for overhead smashes and wide sweeps). Poses are (forward, outward, up) arm directions. Every weapon has its own motions (e.g. `jab` / `hook` / `haymaker`, `thrust` / `spear_lunge`, `staff_jab` / `staff_sweep` / `cast`, `bow_shot` / `bow_power`), as does every Special, Super and Ultimate.
- Two-handed weapons are held in both hands: one hand holds the butt near the hip and the other grips `two_hand_grip` px up the shaft. The hand nearer the camera holds the butt, so both hands stay in view from every facing. Weapons in `off_hand_held` (the bow) are held in the off hand while the main hand draws.
- Placeholder art comes from `tools/gen_placeholder_art.py`: add a `draw_<thing>()` function and a `save()` line in `main()`, then run `python3 tools/gen_placeholder_art.py` and `godot --headless --path . --import`. Canvas sizes are fixed (2x): weapon 16×64 (grip at the top), head 56×52, body 56×48, arm 16×44, legs 48×44 (per direction: frame 0 standing, 1 to 4 walking; use `legs_of()`). Draw with the `Pen` helper, in the style of [art-style.md](../design/art-style.md): smooth round shapes, a flat color plus one shade, an ink outline added around each layer. Draw the 5 directions S, SE, E, NE, N; the other 3 are mirrored.
- Projectiles are drawn as circles by `scripts/game/arena_view.gd` (`_draw_projectiles`), colored by action id (`PROJECTILE_COLORS`); a fast beam (`max_hits` > 1) is drawn with a trail, arrows (`ARROWS`) as arrows, and a projectile that doesn't move (speed 0) as a column of light from the sky. Area attacks get their ring colors from `AREA_COLORS`.
