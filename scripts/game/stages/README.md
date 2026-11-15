# Skill stages

A stage is the whole look of one Skill (or a few that promise the same picture): a **before** (the gather
through its startup), a **peak** (its active frames) and an **after** (what is left once it is done), owning a
good part of the screen. The five Supers restaged in the skill look pass V6 (Time Warp, Starfall, Eye of the
Storm, Hunt's End, Nightfall Execution) are the guideline (strips in project files `impact-review/skills-v3/`).
Spec: project files `specs/skill-stages-all.md`. The inventory of every Super and Special and its stage:
[docs/content/skill-stages.md](../../../docs/content/skill-stages.md).

## The pieces

| File | What it is |
|---|---|
| `stage_base.gd` (`SkillStage`) | The hooks a stage overrides and every shared drawing helper. Read it whole. |
| `<name>_stage.gd` | One stage: `extends SkillStage`, `const LOOK := &"<look>"`, its constants and hooks. `constellation_stage.gd` is the plainest example. |
| `group_<group>.gd` | One per archetype group: `STAGES` (look -> preload of the stage file) and `SKILLS` (Skill id -> look). |
| `../super_stages.gd` (`SuperStages`) | The registry and dispatcher: merges the group files once, keeps one run per fighter, calls the hooks. Nobody edits it to add a stage. |

Groups (one agent per group file, so nobody collides in git): `group_core.gd` (the five; their ids stay in
`EffectLooks.super_stages` in `art/style/effects.tres`), `group_might.gd` (Barbarian, Gladiator),
`group_arcane.gd` (Wizard, Scholar), `group_hunt.gd` (Ranger, Assassin), `group_faith.gd` (Cleric, Crusader),
`group_wild.gd` (Druid, Monk, Neutral body Skills, trophies). Which Skill is in which group:
`docs/content/skill-stages.md` (the archetype is `SkillShapes.archetype_of`).

## Adding a stage

1. Write `scripts/game/stages/<name>_stage.gd`:
   ```gdscript
   class_name SpiresStage
   extends SkillStage
   ## Stone Spikes and Ice Spires: ... (what the picture is, before, peak, after, in one paragraph).

   const LOOK := &"spires"
   const AFTER_TICKS := 90
   const SPIKE_HEIGHT := 70.0

   func after_ticks() -> int:
       return AFTER_TICKS

   func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
       ...
   ```
   The `class_name` is optional (the tests reach a stage through the registry); give one if a test reads its
   constants. After adding a `class_name`, run `godot --headless --path . --import`.
2. Register it in your group file: `STAGES` gets `&"spires": preload("res://scripts/game/stages/spires_stage.gd")`.
3. Map every Skill that uses it in the same file's `SKILLS`, **follow-ups included** (each action of the chain
   its `next_action` walks): `&"stone_spikes": &"spires"`. Ids are unique across every group and
   `EffectLooks.super_stages`; `tests/test_super_stages.gd` fails on a duplicate or a look with no stage.
4. Rerun the inventory: `godot --headless --path . --script res://tools/stage_inventory.gd`.
5. Shoot a before and after strip (below) and look at every frame.

A staged Skill skips the shared cast mark, strike shape, area shape and aftermath (and its Super gather ring
still plays), its hits' shared burst is toned down into its own colours (`ImpactFx.STAGED_*`), and the true
reach of an area is the stage's to show (`reach_ring`). Supers and Specials both work: nothing in the
dispatcher assumes a Super (a Special runs at rung 3).

## Where the Skill hits (2026-11-15: the picture is where the blow lands)

Ricardo: "The hitboxes of the skills and their animations have nothing to do with each other." The rule: **a
picture lands where the Skill hits and is as big as what it hits.** A stage never places by a constant "ahead" or a
raw prey position and never sizes its floor footprint by the rung alone. The run carries the hit (`run.hit`, a
`HitShape`: kind AREA / BOX / SHOT / ZONE / ORBIT / SEEK / RAIN / NONE, radius, ahead, near, far, half, travel,
burst) and follows its projectile (`run.shot_pos`, `shot_live`, `shot_seen`):

| Call | What it gives |
|---|---|
| `hit_center(run)` | The screen point of the hit's centre now: the caster's feet (an area round it), the middle of a box, the run's projectile once it is out |
| `hit_radius(run, fallback)` / `hit_far` / `hit_half` | The hit's radius, its reach ahead (a shot's whole flight), its half width, in px; the fallback only for a Skill that hits nothing |
| `hit_spot(run, world_pos)` | A prey or a spot ahead pulled into the hit: where a picture aimed there may land at most (`prey_feet` of the might, hunt and wild parts already does) |
| `hit_round_caster(run)`, `hit_dir(run)`, `hit_shots(run)` | Whether the hit is a circle round the caster; the facing on the floor; the live projectiles |

A Super stays big by height, brightness, density and the sky, not by floor footprint; a cast mark or gather round
the caster stays within about 55 px. The check is measured, not read: `tools/hit_look.sh` (the `hit-look-audit`
skill) draws every Skill with the real view and compares the picture's span with the hit's;
`tests/test_hit_look.gd` fails when a Skill is flagged or its row is older than its stage file.

## The hooks (all optional; `al` already holds the boss-telegraph yield and the after's fade)

| Hook | When |
|---|---|
| `after_ticks()` | Ticks the after stays once the Skill and its chain are over. |
| `start(run, sim, i, f)` | A run begins: add keys, e.g. `run.target = prey(sim, i, f, 360)`. |
| `draw_under(run, f, feet, al)` | Under the caster's body while it runs: floor marks, the back of a wall. |
| `draw_over(run, f, feet, al)` | Over the caster's body while it runs: what stands in front of it. |
| `draw_after_floor(run, al)` | After it ended, under every fighter: decals (never with Reduced effects). |
| `draw_air(run, al)` | Over everything, running and through the after: the sky, falling things. |
| `body_alpha(run, f)` | How much of the caster shows (a vanish). |
| `ghost(f, colors)` | Afterimages while the Skill moves the caster. |
| `draw_cap()` | The most pieces one run draws a frame (default `DRAW_CAP`). |

The run's keys (`action`, `at`, `start`, `origin`, `pos`, `facing`, `colors`, `archetype`, `element`, `rung`,
`hits`, `reach`, `seed`, `ended`, `hit_tick`, `hit_pos`, `target`, `target_pos`, `part_start`) are listed at the
top of `stage_base.gd`. One stage may serve several Skills by taking its sizes from them (colour from the
element, size from the rung, counts from the hits, radius from the reach); two Supers of one archetype must
still not look the same.

## The helpers (in `stage_base.gd`)

Reading: `tick`, `run_tick`, `ended`, `startup_share`, `reduced`, `yield_share`, `count` (halves decorative
counts in a crowd), `colors_of`, `archetype_of`, `rung_of`, `style`, `ease_out`, `ease_in`, `noise`.
Placing: `to_screen`, `ground`, `screen_dir`, `head_top`, `prey`.
Drawing: `inked`, `facet`, `arc`, `band_line`, `band_polyline`, `floor_arc`, `ring`, `reach_ring`, `wash`,
`bolt`, `light`. Motifs: `star`, `lune`, `knife`, `shards`, `halves` (a floor circle's front and back halves,
so a wall wraps round the body).

## Depth kit (Skill depth pass D1, 2026-11-13)

Ricardo: "This is a 3 d game please make skills all 3d or at least 3d emulating." The rule: **no flat icon.** Every piece
is a solid with a lit side, a shaded side, thickness and a shadow along the one light (`ArtStyle.shadow_dir`; the light is
upper left, `light_dir()`). The kit is `stage_solids.gd` (`StageSolids`, which `SkillStage` extends, so every stage calls
it by name). Tones come from the style: `lit_tone(c)` and `shade_tone(c)` push a base colour by `lit_side` / `shade_side`.
A solid is 3 to 6 flat polygons plus ink (`SOLID_MAX_FACES`), no shaders; static `*_faces` builders return the polygons.

| Call (space) | What it is |
|---|---|
| `solid_ball(c, r, base, al)` (air) | Disc, shaded crescent away from the light, lit rim, one highlight |
| `solid_pillar` / `solid_post(foot, h, w, base, al)` (standing) | Cylinder: lit left, shaded right, top cap, dark foot |
| `solid_cone` / `solid_spike(foot, h, w, base, al, lean)` (standing) | Two faces split by a ridge |
| `solid_blade(from, tip, width, base, al)` (air, standing) | Two facets along a ridge |
| `solid_rock(c, r, seed, base, al)` (standing) | Six facets in three tones |
| `solid_slab` / `solid_box(c, w, d, h, base, al, ang)` (standing) | Top face plus the front faces the camera sees |
| `solid_disc(c, r, tilt, base, al)` (air) | Coin: edge band, face, hub; tilt from camera-facing to edge-on |
| `solid_ring(c, r, width, base, al, part, lift, squash)` (floor) | Torus: far half thin and dim, near half thick and bright; `RING_PART_FAR` / `_NEAR` split it round a body |
| `solid_shell(c, rx, ry, base, al, dome)` (air, standing) | Dome or bubble: see-through, rim light, darker base |
| `thick(pts, side_vec(depth), base, al)` / `inked_thick(pts, fill, w)` (any) | A flat silhouette gets a shaded side face, a two-tone top and ink |
| `cast(foot, half_width, height, al)` (floor) | Shadow along the light, longer and softer with height |
| `drop_shadow(ground, height, size, al)` (floor) | Under an air thing: smaller and fainter as it rises |
| `floor_pit(c, rx, ry, depth, base, al)` / `floor_crack(pts, w, depth, base, al, glow)` / `floor_plate(c, rx, ry, height, base, al)` (floor) | Crater with rim and lit far wall; crack with a lit lip; raised seal with a riser |
| `turned(foot, dir, local)` / `turn_span(dir)` (standing plane) | A wall, crescent, fan or wings that foreshortens with the facing |
| `depth_scale(y, ref_y)` / `depth_tone(c, y, ref_y)` / `orbit_scale` / `orbit_tone` / `orbit_near` | Far a little smaller and dimmer (at most 12%); an orbit's far half behind, near half in front |
| `lob(a, b, u, height)` / `lob_height` / `lob_ground` (air) | A thrown or falling thing: arc, height, and the ground point for its `drop_shadow` |

Flat thing -> use this: a circle or orb -> `solid_ball`; a rectangle pillar or beam body -> `solid_pillar`; a triangle spike or
thorn -> `solid_spike` plus `cast`; a polygon blade, arrowhead or knife -> `solid_blade`; a stone -> `solid_rock`; an icon
or emblem (shield, book, skull, heart, wing) -> `inked_thick`, plus a `drop_shadow` under it; a ring on the floor ->
`solid_ring` (`ring`, `reach_ring` and the groups' floor rings already are); a crater or crack -> `floor_pit` /
`floor_crack`; a raised seal -> `floor_plate`; a flying thing -> `lob` and `drop_shadow`; a wall, crescent or fan ->
`turned`; things circling a body -> split by `orbit_near`.
The shared helpers already use the kit: `facet` (opaque is a ball), `ring`, `reach_ring`, `star`, `knife`, `shards`,
`stand(foot, drawer, height)` and `contact_shadow(foot, r, al, height)` (cast along the light), and each group's parts file.

## Creature kit (round 3, 2026-11-13)

Every Skill that summons an animal draws it through `stage_creatures.gd` (`StageCreatures`, static helpers; the stage
`s` is the first argument, `self` from inside a stage). Low-poly toy animals: lit top plane, mid side, shaded belly, ink,
a cast shadow, 10 to 20 polygons each. `size` is the length in fighter heights (`FIGHTER_H` = 64 px; 0.6 to 3 reads well),
`facing` a sign, `stride_t` / `flap_t` a phase in cycles (pass `tick() * rate`). Tones come from the base colour.

| Call | Kinds |
|---|---|
| `quadruped(s, foot, facing, size, kind, base_color, alpha, stride_t)` | wolf hound boar bull lion bear stag fox ram; `foot` is the floor point under the body |
| `bird(s, pos, ground, facing, size, kind, base_color, alpha, flap_t)` | falcon raven eagle owl crane phoenix; `pos` the body in the air, `ground` the floor under it (shadow shrinks with height) |
| `serpent(s, points, width, kind, base_color, alpha)` | snake wyrm dragon; `points` tail first, head last, `width` the thickest body px; far loops behind, near in front |

Check a change with `tools/creature_sheet.gd` (every kind, two sizes, both facings, under xvfb). Keep creatures off the
health bars above the fighters' heads: stand them on the floor or lift them clear of `ArenaView.RIG.shoulder_height` + the bar.

## The rules

- **View only.** The sim, hitboxes, damage, frame data and gameplay `.tres` never change. Online and rollback
  are untouched.
- Every size and time is a **named constant** or comes from the run (data and rung). Nothing hard-coded inline
  that a reader would want to tune.
- **Deterministic from sim ticks**: `tick()`, `run.seed`, `noise()`. Never `randf`, engine time or frame time.
- **Reduced effects** keeps every shape and drops washes (`wash` does it), camera moves and decals (the after
  floor is not called).
- **Colours** from the run (`run.colors`: the element's, or the archetype's accent for a physical Skill) or
  `ArenaView.STYLE` (`style()`), never a literal colour.
- **Ink outlined, flat, bold.** Never a white starburst: the stage owns the peak in the Skill's colours.
- **Cap the cost.** Keep under `draw_cap()`; use `count()` for decorative pieces so a crowd of casters halves.
  Players' effects already fade to 40% while a boss telegraphs (the dispatcher folds it into `al`).
- The name of the Skill must be readable in the picture; two Supers of one archetype never look the same.

## Shooting a before and after strip

```sh
# once: a checkout of main to compare against, imported
git worktree add /tmp/kf-main main && godot --headless --path /tmp/kf-main --import
# then, for any Skill id (subfolders such as trophies/ and forms/ are found by themselves):
python3 tools/stage_strip/stage_strip.py stone_spikes --before /tmp/kf-main --out stone_spikes.png
# the generic look (SkillStaging.off) as an extra row, and with Reduced effects:
python3 tools/stage_strip/stage_strip.py stone_spikes --off --out stone_spikes_off.png
python3 tools/stage_strip/stage_strip.py stone_spikes --reduced --out stone_spikes_reduced.png
```

It plays the Training Room under `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver
opengl3` with the Skill in the Super slot (I) or the first Special slot (Q), casts it at the dummy and takes 8
shots at fixed ticks after the key. The preset is the Skill's archetype's (from the inventory); `--preset`,
`--walk` and `--shots 2,6,10,...` override. Keys today: J Combo, K Unique, Q Special 1, E Special 2, I Super.

## Familiar sizes (Ricardo, 2026-11-14: "Careful with familiar sizes so that they don't spam the screen")
Anything that stays on the field (a familiar, a companion, an orbiter) is smaller than a fighter: a familiar's half size is `ArcaneSpBeastStage.FAMILIAR` (36 px, at most 1.25 times by variant), an orbiter's size is its variant size times `SIZE_BOOST` 1.6, a Super wheel's motif is `MOTIF_SIZE` 18 to 32 px, and the glow round each is faint. The moment it arrives may be big; what lingers is small, because several are on screen at once in a party.
