---
name: impact-pass
description: Make an attack land by its size on the impact ladder (five rungs from a Combo hit to a big Super): the hit freeze, shake, flash, camera punch, bursts, scars, weapon trails, body motion and layered sound all follow the rung. Use whenever an attack, Skill, Super, boss move or hit effect is added or changed, or when something "feels weak".
---

# Impact pass

Ricardo, 2026-11-11: Skills and attacks are "not as impactful as I want". The pass built one ladder and made picture, motion and sound climb it together. Spec (approved "Go, all of it"): project files `specs/impact-pass.md`. Numbers are Proposed until he plays and listens. Sound rules: [sound-bible](../sound-bible/SKILL.md); design text: [combat.md](../../../docs/design/combat.md#hitstop-hit-freeze), [audio.md](../../../docs/design/audio.md), [art-style.md](../../../docs/design/art-style.md#the-impact-ladder-2026-11-11).

## The five rungs
**1** Combo hit, **2** Combo ender and Unique (the chain's heavy slot, and any other heavy blow in no chain), **3** Special, **4** Super of 1 bar, **5** big Super (2 or 3 bars). `ImpactWeight.rung(action)` reads it from data the sim already has (`is_gauge_move`, `super_cost`, `is_special`, `gatling_slot`, the ender and unique ids, poise); `rung_of_event` reads a hit event. Soldiers and bosses use the same function. A new move needs no entry: set its data right and it lands on its rung.

## Levers (change the lever, never a Skill)
| What | Where |
|---|---|
| Hit freeze 6 / 10 / 12 / 16 / 20 (the only sim data) | `tools/hitstop_ladder.json` and `hitstop_ladder.py`, applied by the generators (`gen_weapon_moves.py`, `gen_skill_pools.py`, the supers' generators) and `tools/apply_hitstop_ladder.py` |
| View: shake, burst, ring, chips, flash, camera punch, scar, trail width, Super dim | `ImpactWeight` tables (`scripts/game/impact_weight.gd`) |
| Effects: tiered bursts per element, ground scars, weapon trails, the Super's gather and release | `ImpactFx` (`scripts/game/impact_fx.gd`) |
| Motion: coil, dip, lean, step, head lead, overshoot, hold, freeze push, off arm, gather, the victim's knock | rig keys `rung_*`, `gather_*`, `victim_*` in `scripts/game/sprite_rig.gd` |
| Sound files | Since 2026-11-12 the combat sounds are CC0 recordings: `tools/audio/sfx_sampled.py` (hits, blasts, `blast_boom`, aftermath, kill, `hit_super`, `super_start`; `finish` lays the recorded crack by share and sets each id's frozen loudness from `sampled_targets.json`; `FLIPPED` keeps rung 4 and 5 layers in phase), the direction in `sampled.DIRECTION` / `PROFILES`. The synthesized `dark.crack` / `dark.bite`, `HIT_DB`, `CRACK_SHARE` in `sfx_lib.py` no longer make these ids. Levels between rungs: change the director's `*_MIX`, never a frozen target. |
| Skill staging (cast marks, auras, strike shapes, aftermath decals, sky moment) | `SkillStaging` with sizes from `ImpactWeight` `CAST_*`, `STRIKE_*`, `SKY_*`; archetype and colours only from `SkillShapes.archetype_of` / `colors_of` (requirements first, else the caster) |
| Every Super's stage and every Special's motif | `SuperStages` (`scripts/game/super_stages.gd`) dispatches to the registry in `scripts/game/stages/` (group files with `STAGES`, `SKILLS`, `VARIANTS`; guide `scripts/game/stages/README.md`; inventory `docs/content/skill-stages.md`). Every Super has a stage (before, peak, after) and every Special a motif at rung 3 size (`<group>_sp_<name>_stage.gd`). A new Skill must be registered there (`test_super_stages` fails otherwise) and follow the 3D space rule: floor parts squashed under fighters, standing parts with a foot and shadow, air parts anchored by a floor shadow. Every piece is a solid from the depth kit (`stage_solids.gd`, README "Depth kit"): no flat icon, a lit and a shaded side, thickness, a shadow along the one light (Ricardo 2026-11-13: "make skills all 3d or at least 3d emulating"), and never less bold or readable than a flat silhouette would be. A staged Skill skips the shared cast mark, strike shape, area shape and aftermath |
| Sound mix | `SoundDirector` `HIT_MIX`, `BLAST_MIX`, `SUPER_MIX`, `BOOM_MIX`, `AFTERMATH_MIX`, `CRY_MIX`, `KILL_MIX` |

## Rules
- The ladder lifts the top and never lowers the bottom: a rung is bigger than the one under it in picture, motion and sound (blindfold and mute tests: the five are told apart by ear alone and by eye alone).
- Nothing per Skill: always by rung. A new element needs its `blast_<element>` and burst look or the ladder skips it.
- View only except the hit freeze; the sim stays silent and unchanged. Online and rollback are untouched.
- Reduced effects keeps sizes and turns flashes, shake, dim and punch off. Crowds are capped (chips, scars, trails).
- Dark stays dark: the crack is driven noise in the first milliseconds, never a ring or a tone; tails stay rolled off. Only the caster's own screen dims for a Super.

## How to check
- Look video: `python3 tools/look_video.py` clip `impact_ladder` (`tools/play/look/impact_ladder.txt`), before and after; `art_shots.gd -- moves` strips (8 facings).
- Sound: `python3 tools/sound_audit.py check` (DULL, LADDER) and `ladder`; listening file `python3 tools/audio/impact_ladder.py out.mp3`.
- Tests: `tests/test_impact_weight.gd`, `test_impact_motion.gd`, `test_impact_sound.gd`, `test_skill_staging.gd`, `test_super_stages.gd`; `tools/balance_sim.gd` when the freeze changes.
- Skill strips: a steps file per Skill (`preset ... super=<id>`, `tap I 3`, `waituntil 0 STARTUP 0`, shots at fixed offsets) played by `tools/play_script.gd` under xvfb at 1280x720, before (main) and after side by side; the V6 strips are in project files `impact-review/skills-v3/`. Look at every strip before calling it done.

## Gotchas found in the pass
- Rung 1 got weaker when the old glow was removed: keep a floor for it.
- A multi-hit Skill must not stack blasts or bursts per hit; the rung's blow lands once. The 50 melee multi-hit Skills still keep their old per-hit freeze (todo: a final-hit freeze in `ActionData`).
- A delay under one tick needs the cue's `delay_ms`, not ticks.
- The Super start sound must end before the first active frame.
- Some generators (`gen_trophy_skills.gd`, `gen_skill_pools.py`, `gen_weapon_moves.py`) also rewrite unrelated values and `rig.tres` / `effects.tres`: diff before committing.
- The sfx bank has a size cap; new families pay for themselves (shorter tails, fewer takes).
