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
