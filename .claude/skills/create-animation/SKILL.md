---
name: create-animation
description: Animate Kingdom Fighters fighters so how they hold and use gear makes sense: the arm poses and motions in art/human/rig.tres, grips (one hand, two hands, off hand, shield, bow, book, chain), weapon art anchors, hold-vs-use rules per weapon class, and how to check an animation with screenshots. Use this whenever you add or change an attack motion, a weapon's grip or art anchor, a Skill's body motion, a held item, a dangling weapon, a book, or when a swing, a hold or a pose looks wrong.
---

# Create animation

**Look rules first:** read [art-bible](../art-bible/SKILL.md) (what never changes, where the look is set, the art revamp's status) before making art, and run [art-audit](../art-audit/SKILL.md) and the [look-book](../look-book/SKILL.md) scenes it shows up in before calling it done.

Ricardo's complaint (2026-10-26): how characters **hold** items and **use** them sometimes makes no sense. This skill is the rules for fixing that and for not adding more of it. It is about **art and animation only**: it never touches frame data (startup, active and recovery come from the action's data, [combat.md](../../../docs/design/combat.md)) and never changes a hitbox. Models and the weapon sprites themselves are [create-sprite](../create-sprite/SKILL.md); icons are [create-icon](../create-icon/SKILL.md). Run [add-anything](../add-anything/SKILL.md) before calling anything done.

**Monsters:** a race moves through the same rig; its personality is data on the `RaceLook` (see [monster-art](../monster-art/SKILL.md)), never a second rig or a per-monster hack.

## How a fighter is animated (read this first)
- **Legs, body and head** are baked sprites in 5 drawn facings (`S SE E NE N`, mirrored to W, SW, NW). **Arms and held gear are posed by code** in `scripts/game/character_painter.gd`, from `art/human/rig.tres` (`SpriteRig`, `scripts/game/sprite_rig.gd`), so one motion works in all **8 directions**. There are no per-facing animation frames and no free rotation.
- An arm pose is a **Vector3 (forward, outward, up)** in the fighter's own frame: forward along the facing, outward away from the body on that arm's side, up. `_arm_geometry` projects it to the isometric view (`_project`), so a pose is a 3D direction, not a screen angle. Poses are never given in screen space.
- **The whole body moves, not just the arms** (Ricardo, 2026-11-06: "still very arm only based"). Through a move the painter twists the torso (it coils away from the swinging arm in SF and unwinds past the facing in AF; past 22.5 degrees the body uses the neighbouring facing's art, and the head follows at `head_twist_follow`). It also tilts the torso around the hips with the lean (`tilt_per_lean`), dips in SF, steps in AF (`attack_step`), plants the legs in a lunge (`lunge_recovery_part`), and twists the body on a hit (`hit_twist`). The twist scales with the motion's sideways travel (`_sweep_of`); a motion can set `"twist"` itself (0 for a straight thrust that should stay square). The coil unwinds back to square by the end of SF (`twist_coil_part`), so the weapon is where its hitbox is on the first active frame; `test_animation_hitbox` checks it, and a long weapon that reads LONG or LATE gets its own motion with a smaller `"twist"` (as `blade_slash_long`, `whip_overhead`). Judge a new motion by the body in the look book strip and a video, not by the arm alone.
- The **motion** of an attack is chosen by the action id: `attack_motions` (id → motion name, else `default_motion` "forward"), the motion itself in `motions`. A motion has `windup` (the end of SF), `strike` (one or more poses swept through AF), and optional `off`, `both`, `spin`, `barrage`, `hop`, `crouch`, `lean`, `stride`, `kick`, `kick_flurry`, `wrist` (all explained in `sprite_rig.gd`). **Phases come from the sim**: SF goes guard → windup (fast, then holds: anticipation; the pose peaks by `rig.windup_peak` (0.6) of SF and eases in at `rig.windup_follow` (0.8 a tick), Ricardo 2026-11-07: telegraphs that only arrive as the hit lands read too slow), AF snaps through the strike, RF eases back (`_pose`). So **the motion never decides timing**; to make a move read better you change poses and `wrist`, not frames.
- **The wrist** turns the held weapon away from the arm: `weapon_forward` (0.8) points it ahead, `weapon_lift` (1.2) lifts it when the arm hangs low, a motion's `wrist` scales both (1 = normal; 0.1 to 0.5 lets the weapon follow the arm so an overhead blow raises it high and brings it down; above 1, whips, snaps it).
- **Weapon art** is **one baked image per weapon** (`art/weapons/<id>/weapon.png`), grip at the **top center**, pre-turned by `TURN` 24° and tilted 14° in `tools/lowpoly/weapons.py`, then **rotated in 2D to the aim** and squashed by its foreshortening. It also has art per facing (`weapon_<dir>.png`, the model turned about its own axis by `FACING_TURN` of the fighter's turn, mirrored for W; used when present, so shields and blades turn with the fighter; bows are not turned). The grip is drawn at the arm's hand point (`origin + reach * 0.85`), under the arm so the mitten hand closes over it.
- The special holds: **two-handed** (`_grips_with_both_hands`, `_grip_shaft`: the off hand grips `two_hand_grip` up the shaft, the main hand is pulled back to `two_hand_main_reach`, the shaft aims level and ahead by `two_hand_level`), **off-hand held** (`off_hand_held`: bows, centered on the off hand, the main hand draws), **books** (`books`: upright at the hand with an `anchor`, a `guard` pose, `both_hands`, `turns`), **shields** (strapped to the forearm, upright, centered on the hand, `_swing_side` makes the left arm throw shield moves), **dangling** (`dangling`: a verlet chain swung by `_update_chains`, render only), **gloves and wraps** (`arm.png`, worn not held).
- Everything animated is **render-only**: the painter reads `FighterState` and never writes it. Eased poses and chains are kept per fighter in the painter. Nothing here may use engine time, `randf` or anything that leaks into `scripts/sim/`; a new animated thing is a function of the sim's state (`status`, `phase()`, `action_tick`, `facing`) and the tick passed in.

## The rules: how each weapon class is held and used
These are the targets. A motion that breaks one is a bug (audit findings are on [docs/todo.md](../../../docs/todo.md), "Animation and holding").

**General**
1. **A hand holds what the animation says it holds.** The weapon is in the hand during the whole move, the grip does not slide along the art, and the **art's grip point is where the weapon is really gripped** (a spear is held a hand's width from the butt, not at its very end).
2. **The weapon's business end leads the motion.** Blades cut along their edge, spears and points thrust along their axis, hammers and maces fall head first, bows are drawn from the side, throwing weapons leave the hand. If the weapon does something its shape can't do, change the motion.
3. **Anticipation, strike, follow-through.** SF pulls to the windup (the pose the player reads before the hit), AF crosses the target, RF returns. A heavier button has a bigger windup and a longer follow-through; a light one stays near the guard. Windup must differ from the previous move's end so a gatling reads as a new attack.
4. **The off arm does something with a reason**: it grips the shaft (two-handed), guards (one-handed), draws or holds (bows), carries the book, or swings with the other (`both`). It never floats at a stray pose.
5. **Body skills with a weapon in hand**: a Neutral body Skill (punches, kicks, shouts, claps, ki) must not look like the fighter is swinging a clap with a spear. Today the weapon stays drawn; see the audit entry. Until that is solved, pick motions that keep the weapon arm clear of the body move, and never use a `both` motion that brings both hands together on a weapon-holding fighter without hiding or lowering the weapon.
6. **Every class keeps its guard**: idle (`GUARD`) holds the weapon the way **Rest holds** below says (a staff upright, never level or pointing at the camera); a parry or block (`BLOCK`) raises the held item so it is plausibly between the fighter and the threat.

**By class**
| Class | Hold | Uses |
|---|---|---|
| Fists, wraps, Spirit Fists | Hands only; wraps are an `arm.png` glove. | Jab, hook, uppercut, palm: the arm travels in a line; both arms for pushes, claps, barrage (alternating). |
| Daggers, kris, kunai | One hand, blade forward, point leading. | Short stabs near the guard; thrown knives leave from the hand on `knife_throw` (**the held knife should not stay drawn while its projectile flies**). |
| Swords, spellblades, cleavers (one-handed) | Right hand, blade up and ahead. | Slashes pass the flat plane of a cut (`slash_flat`, `slash_down`), thrusts point the tip; heavy: overhead, wrist 0.2. |
| Axes | One hand, head up and forward. | Hack (overhead and down), cleave (a wide arc). A thrown axe leaves the hand. |
| Hammers, maces, clubs | One hand, head up. | The head falls: windup above the shoulder, strike down and ahead; a sweep is wide and low. |
| Two-handed hammers, mauls, greatswords | Both hands, off hand up the shaft, main hand low. | Shove (short), sweep (the shaft stays level), smash (overhead, wrist ≤ 0.15). |
| Spears, polearms (halberd, scythe-like) | Both hands, **shaft extends behind the rear hand**, head ahead. | Thrust along the shaft; sweep with the shaft level; a polearm light is a thrust or a hook, **not** an overhead bonk. |
| Staves, sceptres | Two hands (staff) or one (wand, short sceptre), head up. | Jab and sweep with the shaft; cast = head raised and pointed, off hand steadies. |
| Wands, catalysts, seals | One hand, held out. | Flick and point, small windups; the focus glows at the strike. |
| Books and scrolls | Upright, in the hand (the codex in both hands, turning with the fighter), open face to the front. | Raise, flick, hold up: **never swung or smeared** (no trail). |
| Bows | Off hand holds the bow across the aim, main hand draws back to the face, the string and the nocked arrow read. | Draw in SF, release at AF, hold the pose over RF; up and down shots tilt the bow. |
| Crossbows | Braced (two hands, or one for a hand crossbow), aimed along the stock. | Aim, fire at AF, recoil; a melee swipe with it is a bludgeon, not a slash. |
| Whips, flails (dangling) | One hand on the handle, the chain hangs by gravity. | Crack: the arm snaps forward and the tip trails then cracks; a flail swings its head round on the chain. The head's hit lands where the chain ends. |
| Shields | Strapped to the left forearm, face outward. | Guard in front of the body, bash and slam push the shield forward; the weapon arm stays ready. |
| Thrown weapons and projectile Skills | The throw starts with the weapon in the hand. | The arm winds back, the throw crosses the target line, the hand is empty after release. |

## Rest holds: how a weapon is carried when nobody is attacking
Idle, walking and the guard are most of what the player sees, so they matter more than any swing. The rule: **a weapon rests the way that tool is carried in games and film**, not at whatever angle the arm happens to give it. Today every weapon takes the same arm pose (`GUARD`) and the wrist turn works out its angle, so the rest hold is an accident of the formula (see the audit: a staff or sceptre points **outward**, level with the ground, because `weapon_forward` and `weapon_lift` turn a lowered arm's weapon to nearly horizontal, and `_grip_shaft` adds `two_hand_level` of forward on top).

| Tool | Rest hold (what players expect) |
|---|---|
| Staff, sceptre, crozier | **Upright, hand at chest to shoulder height, head of the staff at or above head height**: planted or at a slight forward lean, held a hand's width from the top (staff) or at the lower third (sceptre); the head is above the shoulder. One hand on the shaft, the other free or on the staff; attacks and casts tip it forward from there. Never level, never pointing at the camera. |
| Wand, catalyst, seal | One hand at the hip or chest, the tip up and slightly forward; a catalyst resting in the open palm. |
| Spear, halberd, polearm | Shaft upright against the shoulder or leaning forward at about 60° (point up and ahead), butt low behind the rear hand; couched level only when thrusting. |
| Greatsword, spellblade, greataxe, maul, greatmaul | Resting on the shoulder (blade up behind the head) or point down in front; level only mid-swing. |
| Sword, axe, mace, hammer, club (one-handed) | Held low at the side or across the body, edge or head pointing up and ahead; hammers and axes may rest on the shoulder. |
| Daggers, kris, kunai | Low, close to the hip, point forward or reverse grip. |
| Bow | Hanging low in the off hand, string side to the body; raised and drawn only for the shot. |
| Crossbow | Carried across the chest, stock tucked, muzzle up; aimed level for the shot. |
| Tome, scroll, seal | At the chest or hip, open face to the front (already built: `books` `guard`). |
| Whip, flail | Coiled or hanging from the hand; the chain hangs by gravity (already built). |
| Shield | On the forearm, held across the body, face outward. |

**Ricardo's direction (2026-10-26): idle holds are raised, closer to the head.** Not at the hip: the hand is at **chest to shoulder height** and the weapon's business end is up **near head height or above it**. A staff is the model case (a mage with a staff: the hand at chest height, the shaft near vertical with a slight forward lean, the head of the staff at or above the head, the butt behind or just off the ground); a hiking staff reaches at least the shoulder and the planted tip gives a 90° elbow, so the hand sits around the chest. Online references for a mage's idle and walk were thin (sprite packs with an idle and an 8-way walk, such as the Fab "Simple Mage-Staff Animation", OpenGameArt's wizard sheets, itch.io "Perspective 45 Mage"); the useful note is that **the staff must stay lined up with the hand in every frame** (a gap between hand and shaft when the arm is down reads as floating). In a walk, the staff stays upright and bobs a little with the stride, the free arm swings.

To change a rest hold, add **data** next to the weapon's family (a `rest` aim per family or per weapon class in `rig.tres`, like the books' `guard`, used in the FREE and walking states and blended into the first windup), not a one-off in the painter; the idle stays 8-direction, a pure function of facing, and the same on every client. A hold that depends on the grip (two-handed: the off hand follows the shaft through `_grip_shaft`) must be checked at all eight facings.

## Steps (adding or changing an animation)
1. **Find the closest existing motion** in `rig.tres` `motions` and copy it; only add a new motion when no existing one has the right shape. Reuse names across weapons only when the tool really moves the same way (a halberd is not a hammer).
2. **Set the motion** in `motions` (poses in (forward, outward, up) as above) and map the action id in `attack_motions`. Skills of a weapon class use that class's motions; a Skill that mimics another tool (a thrown hatchet, a wand flick) is allowed to, but check rule 5 and the class table.
3. **Edit the rig data, not the painter**, unless the painter lacks a feature (a new key). A new key follows the pattern in `sprite_rig.gd`: an `@export` or a motion key, documented in its comment, read in the painter, **never hard-coded**. A new key that scales with body size goes in `BODY_LENGTHS` so races keep their proportions.
4. **Weapon art anchor** (grip, butt, balance): changing where a weapon is gripped means changing its model in `tools/lowpoly/weapons.py` (or `tier_weapons.py`, `boss_weapons.py`) and regenerating that weapon only (`python3 tools/gen_lowpoly_art.py <weapon id>`); the canvas size and `centered` flag in `WEAPONS` are a contract with the painter.
5. **Look at it.** See "How to check" below. Check all eight facings, not just the one you animated.
6. **Tests**: `tests/test_tutorial.gd` and the archetype's `test_<name>.gd` still pass (the painter is not sim, but presets load it); add or extend a test when you add a rig key or a rule (for example: every `attack_motions` target exists in `motions`; every weapon family's moves have a motion; no motion pose is a zero vector). Never add anything to `scripts/sim/` for animation.
7. **Docs**: [art.md](../../../docs/design/art.md) (the rig and the animation), the weapon's `create-*` skill when a weapon's class rules change, and the to-do list.

## How to check an animation
Godot is not preinstalled in cloud sessions: download it (see `.github/workflows/deploy-web.yml` for the version), then render with the game's own painter so the check is what the player sees.
```
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- moves preset=<name> set=1|2 moves=light,medium,heavy,special_x facing=0..7 frames=14 out=moves.png
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- moves weapon=<weapon id> moves=light,medium,heavy facing=0 out=weapon.png
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- moves preset=<name> moves=special_x special=<id> out=skill.png
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- sheet only=<name> out=idle.png
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- poses weapons=staff,spear,greatmaul facing=0 out=poses.png
```
- `moves` also takes `hit1`, `hit2`, `hit3` (the Combo's three hits, entered directly since a chain needs a connecting hit), `defense` (block or parry), `dodge` and `act:<action id>` (any weapon move, such as a Weapon Master move set's ender or Unique, entered directly: `moves weapon=censer_flail moves=act:censer_flail_unique_hook ticks=0,10,18,19,22 hitboxes=1`; tick `startup - 1` is the first active frame).
- **Weapon Master move set moves** get their motion from `tools/gen_weapon_move_motions.py` (a template per move kind, or a hand-made one in `OWN_MOTIONS`); never edit their `move_*` lines in `rig.tres` by hand. Check them with `animation_audit.gd -- movesets=1 facings=1`. A hook's box is a forward line: reach out along it and drag back, never a side swing; a pose's direction is all that counts (the arm is always `arm_length` long), so when the weapon is short of the box only the torso `"twist"` (the shoulder thrown in) and a longer weapon add reach.
- `poses` is the **non-attack review**: a row per weapon (`weapons=<id>,...` or `only=<preset>,...`), a column per state (idle, walk, parry, dodge, block hit, hit, KO) at one `facing`. Run it at facing 2 (front) **and** 0 (side): a weapon carried level looks right from the side and points at the floor from the front. The 2026-10-26 review is in [pose-review.md](../../../docs/content/pose-review.md).
- `moves` makes a strip of frames per move, from the press to the end (`frames=<n>` spread across SF, AF, RF), so **look at the rows**: the windup frame, the first AF frame, the last AF frame and the return. Check the first AF frame lands on a pose different from the windup.
- **Check every facing**: render facings 0 to 7 (`facing=`) for at least the move's windup and strike. 8 directions is the contract; a pose that is right at S and wrong at NE is a bug (a weapon passing through the face, an arm hidden behind the body when it should be in front, the off hand away from the shaft).
- **Hold checklist per screenshot**: (a) is the grip at the hand, (b) is the weapon's business end where the motion implies, (c) does the off hand hold, guard or carry something, (d) does the weapon cross the head or body in a way that reads wrongly, (e) is the thing still in the hand after a throw or a cast that spent it, (f) the idle pose with the weapon (`sheet`).
- **Dangling weapons** need frames over time: `moves` with `frames` 20 or more, since the chain swings by physics.
- Put before / after strips in `docs/screenshots/animation/` when a look changes a lot (PR attachments).
- **Determinism check**: render the same strip twice and compare the PNGs; they must be identical. Anything that draws differently on a second run (an unseeded random, wall-clock time) is wrong.

## Rules that never bend
- **8 directions, no free rotation.** Everything that points somewhere is a function of the fighter's facing (one of 8) and the sim's state.
- **Art only.** The sim never reads the rig, the painter or a sprite; changing an animation never changes reach, hitboxes, timing or damage. Reach is in the action's data.
- **Deterministic.** Anything drawn in the painter is a pure function of sim state, tick and the rig, except the chain physics, which is render-only and never feeds back.
- **Data first.** A new motion, grip or chain is data in `rig.tres` or a documented key, never a number in the painter.
- **Never fix a weapon animation by changing a frame count.** If an attack reads too fast or slow, that is the weapon's design ([weapon-attack-design.md](../../../docs/design/weapon-attack-design.md)); ask.
- No hand-edited PNGs. A bad weapon grip is fixed in its model and regenerated.

## Body moves, throws, hits and KO (built 2026-10-26)
- A motion with `"unarmed": true` (kicks, knees, shouts) hangs the main weapon low (rest hold `lowered`); a motion with `"releases": true` hides the weapon from AF to the end of the move when the weapon's own attack is the throw (a Skill that throws a conjured knife keeps the weapon in hand). New body moves and throws need the flag.
- A hit snaps the head back (`hit_head_snap`) and keeps the weapon's rest hold; a KO kneels (`ko_squash`, `ko_lean`) with the weapon lowered.
- A dangling weapon's `rest_scale` shortens its chain while carried. `tests/test_animation_rig.gd` checks the rig's data is consistent; run it after editing `rig.tres`.

## Guards and bows (built 2026-10-27)
- A parry, block and blockstun hold the weapon in its **guard hold** (`SpriteRig.guard_holds`, `guard_hold_of`; blade, cross, dagger, wand, bow), same keys as a rest hold. Add a family to `guard_hold_of` when the default one-handed (`blade`) or two-handed (`cross`) guard reads wrong.
- A bow's weapon.png has **no string** (`STRINGLESS` in `tools/lowpoly/weapons.py`, regenerate bows with it); the painter draws the string and the arrow. A bow motion needs `"draw": true`, its windup pose being the full draw of the drawing hand. A new bow needs its family in `off_hand_held`, and a string color in `bow_string_of` when it is not cream.

## Hitbox match (built 2026-10-28)
- A melee strike is drawn where its hitbox is: the **first active frame is the first strike pose** (a longer strike path sweeps through the rest by the last active frame), and `CharacterPainter._strike_lunge` steps the fighter in (render only, `SpriteRig.strike_lunge_*`) when the weapon art is shorter than the reach the rules fix (light 90 / medium 135 / heavy 180).
- `godot --headless --path . --script res://tools/animation_audit.gd` prints every attack that is drawn short of (SHORT), beyond (LONG) or late to (LATE) its hitbox; `tests/test_animation_hitbox.gd` fails on any (flags: SHORT, LONG, LATE, SIDE). Add `facings=1` for all 8 facings, `skills=1 [weapon=<id>] [projectiles=1]` for the melee Skills (hand, foot or head against the box; a projectile Skill against its spawn point). Run both after changing a motion, a weapon model or a reach. `art_shots.gd moves ... hitboxes=1 ticks=12,13,14,...` draws the sim's hitbox over a strip, one column per action tick.

- Whips and flails (dangling chains) are audited too (2026-11-01): the chain's drawn tip against the box. A lash grows to its attack's reach (`stretch_ref` in its `dangling` spec: the reach it draws at rest, `CharacterPainter._chain_stretch`), so a new whip or flail needs one. The audit does not hold a chain to LATE or SIDE (it cracks out).

## Held weapons in front, one size (built 2026-10-28)
- A plain weapon's arm is drawn **in front of the body** unless the fighter faces away from the camera (N, NE, NW), so a two-hander is never hidden behind the torso (`CharacterPainter._posed`).
- A weapon is squashed along its length by the aim's foreshortening, but never below `SpriteRig.weapon_min_scale` (0.8) and never stretched, so it keeps one size in every facing.
- Check: `art_shots.gd holds weapons=<id>,... preset=<name>` (a row per weapon, all 8 facings; `move=light at=6` for a swing). Before / after: `docs/screenshots/animation/holds_*.png`.

## Hit recoil, the impact bite, the walk lean and the hair trail (2026-11-10)

`CharacterPainter._animate` reads the sim's push (`FighterState.push_total`) and hitstun to knock a hit fighter's upper body the way it was pushed, on a spring (`SpriteRig.hit_knock`, `hit_knock_stiffness`, `hit_knock_damping`, `hit_knock_max`, `hit_knock_head`), heavier for a longer hitstun (`hit_weight_ticks`, `hit_weight_min`, `hit_weight_max`). The attacker leans further through its hit freeze (`impact_lean`), a walking fighter leans forward (`walk_lean`) and hair trails the head (`hair_trail`, `hair_trail_max`). Tune these numbers in the rig, never in code; `tests/test_scene_light.gd` keeps them in range. Check a change with `tools/look_video.py record` (`hammer_closeup` has a Combo, a hit taken and a block).

## The impact ladder in motion (2026-11-11, impact pass)
An attack commits the body by its size, the rung of `ImpactWeight.rung` (1 Combo hit, 2 ender and Unique, 3 Special, 4 Super, 5 big Super). The rig's tables have one entry per rung (rung 2 is the look from before; rung 1 stays near the guard; bosses keep their own numbers): `rung_twist`, `rung_dip`, `rung_lean`, `rung_step` (the coil, dip, lean and step), `rung_head_lead`, `rung_overshoot` and `rung_hold` (the follow-through and how long RF holds the end pose), `rung_freeze_push` and `rung_off_throw` (the free off arm reaches out in SF, `off_reach_pose`, and is thrown back in AF, `off_throw_pose`). **Through the hit freeze the strike pose is held**: arms, lean, dip and head snap to their targets (no spring) and the body drives on into the target. **A Super gathers** in its SF (`gather_*`: crouch, squash, arms drawn in toward `gather_pose`, a slow rise to the release), through the motion families, never per Skill. **The victim sells the blow** by the rung `ArenaView` passes to `CharacterPainter.note_hit` (`victim_*`; a blow that does not stagger still jolts, `unflinched_knock`; a boss only `boss_knock`); the head and torso never leave the neck and hips (`head_reach_max`, `body_reach_max`). Check with `art_shots.gd moves ... opponent=dummy` (the freeze plays; `who=1` draws the victim, `gap=` sets the distance) and `tests/test_impact_motion.gd`. **Casters plant** (2026-11-12): a rung 3+ move with no weapon reach that is not a Melee Skill (a projectile, an area or a buff: `CharacterPainter._is_cast`) takes `cast_step` of the step and its coil is capped at `cast_twist_max`, under the 22.5 degrees where the body turns to the next facing, so a caster never shows its back through a long cast. **A long AF** (`long_active_ticks` or more) holds the step `active_step_hold` ticks, then eases it back to `active_step_rest` by the last AF frame.

- Attack motion by rung (coil, hold, victim knock) is the impact ladder's motion lever: see [impact-pass](../impact-pass/SKILL.md).
