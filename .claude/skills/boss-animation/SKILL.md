---
name: boss-animation
description: Make bosses and gods move with weight and character: the boss_* motions, how a boss rears back, steps, breathes and stomps, slam dust and shake, telegraph poses, and how to check it in screenshots. Use whenever you add or change a boss, god or boss Skill move, or when a boss feels weak, floaty or poorly animated.
---

# Boss animation

Ricardo (2026-11-07): "Bosses should be a very well designed part of the game. They should reflect power and strength." Read [create-animation](../create-animation/SKILL.md) (how the rig works) and [art-bible](../art-bible/SKILL.md) first; this skill is only what bosses add. Art and animation only: never change frame data or hitboxes (frame data is the sim's, [bosses.md](../../../docs/design/bosses.md)).

## What makes a boss move differently
All of it is **render only**, in `scripts/game/character_painter.gd` (`_animate`), keyed by `BossRules.is_boss(f)`, with the numbers in `scripts/game/sprite_rig.gd` (`boss_*` exports, never hard-coded):
- **Rear back and throw the weight**: the lean of an attack is multiplied (`boss_lean_mult`), the wind-up dip (`boss_dip_mult`) and the step into AF (`boss_step_mult`) are much bigger than a fighter's.
- **Telegraph from the body**: a boss eases into its wind-up pose slower (`boss_windup_follow`), so the player can read the attack from the body as well as from the marked zone.
- **Idle and walk**: slow deep breaths (`boss_breathe_mult`, `boss_breathe_speed_mult`), a weight shift from foot to foot (`boss_sway`), a stomping walk (`boss_walk_bob_mult`).
- **Impact** (`ArenaView._boss_strikes`): every boss blow that reaches AF throws dust and chips where it lands (scaled by the boss's size) and shakes the screen for a player within `BOSS_SHAKE_RANGE_PX` (`boss_slam_shake_share`), hit or miss.

## The motions
Every boss and boss Skill action plays one of the `boss_*` motions in `art/human/rig.tres`, written by **`tools/gen_boss_motions.py`** (edit the `MOTIONS` and `MAP` tables there, never the generated block): `boss_smash` (overhead), `boss_pound` (leaping pound), `boss_stomp` (zones: quakes, spikes, anvils), `boss_roar`, `boss_call` (summons), `boss_hurl` (boulders, bones), `boss_lob` (underhand: bombs, gears, gravy), `boss_breath`, `boss_cast`, `boss_ring`, `boss_charge`, `boss_leap`, `boss_spin` (tails, whirls), `boss_sweep` (a medium), `boss_jab` (a light), `boss_drum` (drums and horns), `boss_brace` (a shield wall), `boss_wail`. Keys (`both`, `crouch`, `hop`, `lean`, `stride`, `spin`, `barrage`, `wrist`, poses) are explained in `sprite_rig.gd`.
- **A boss's weapon attacks** (light, medium, heavy) keep a motion that fits the weapon's class (halberd, maul, staff) when they have one; a boss without one gets `boss_jab`, `boss_sweep`, `boss_smash`.
- **A new move**: pick the motion that matches what the body does (a slam is a pound, not a roar), add its id to `MAP`, run `python3 tools/gen_boss_motions.py`. A move that needs a new shape gets a new `boss_*` entry with a comment saying what the body does. `python3 tools/gen_boss_motions.py --check` fails when a boss action has no motion (run it before every PR that adds a boss move).
- A **god** (docs/design/open-world.md) is the same rig at a bigger size; its phases' attacks are the fight's marks (`SkrabbaFight`) and helper figures. Give each mechanic a visible cause, never only a floor mark. Skrabba's (built 2026-11-07, `WorldPainter._draw_god_*`, view only): the heap she rises from with drifting lullaby notes, giant hands (an arm, a palm, fingers with gold rings) that lift as a blow's telegraph runs out and come down on it, plumes of slime that rise before a geyser blasts. A helper whose body the scene draws itself goes in `ArenaView.SCENE_DRAWN` so its goblin figure is hidden (its shadow, bar and hits stay). A god or boss with its own look gets a set in `tools/lowpoly/god_armor.py` (copy `skrabba_*`; `python3 tools/gen_lowpoly_art.py <set>`) wired by `god_gear` in `tools/gen_field_bosses.py`. Her mouth (`_draw_god_mouth`) opens with the carts' pull. The orcs' (`OrcYards`, `scripts/game/orc_yards.gd`) follow it: a banner on a post with a closing ring, drums with shelter rings, a red cord between twins, the Red Maw's teeth and a dome of shields. A new god copies this: read the fight's state (`strikes`, `geysers`, `carts`...), never write it.

## Rules
1. A boss's strike must **read before it lands**: a wind-up pose that differs from idle, held long enough to see (the sim's SF), the body committed in AF, dust at the end.
2. Different bosses of one race should not move the same: vary the motion of their signature Skill (the Bone King's spires are a stomp, the Lich's circle a ring).
3. Never let a move hide the weapon or leave it floating (create-animation rule 1).
4. Nothing leaks into `scripts/sim/`; anything animated is a function of the sim state and the tick.

## How to check
1. `python3 tools/gen_boss_motions.py --check` and the tests `test_animation_rig`, `test_animation_hitbox` (the weapon head must reach its hitbox), `test_sound`.
2. Look at it: the Training Room dummy takes a race and a boss unit (`set dummy_race N`, `set dummy_unit N`, `set dummy_type 2` for Full AI) in `tools/play_script.gd`; shoot a dozen frames 22 ticks apart and tile them (see [mac-testing](../mac-testing/SKILL.md), under xvfb in the cloud: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/play_script.gd -- steps.txt out/`). Look for the rear-back, the committed strike and the dust; compare with the Warlord and the Elder Wyrm. `art_shots.gd -- bosses ... press=hit1..hit3 ticks=<n>` shoots a boss mid attack and `walk=<ticks>` mid walk (2026-11-11).
3. Run [add-anything](../add-anything/SKILL.md) and update [art.md](../../../docs/design/art.md).

- A boss blow's size on screen and in the ears follows the impact ladder: see [impact-pass](../impact-pass/SKILL.md).
