---
name: sim-to-ts
description: How scripts/sim (GDScript) becomes next/src/sim (TypeScript) and is proven the same by golden traces: run the gd2ts transpiler, record Godot traces, compare tick for tick, debug a divergence. Use whenever a scripts/sim file changes while the migration is on, a transpiled class misbehaves, a construct is not handled, or a scenario is added.
---

# sim-to-ts (the sim port during the migration)

`scripts/sim/*.gd` is the source of truth while Godot ships. `next/src/sim/*.ts` is **generated** from it by `next/tools/gd2ts/gd2ts.py` and never edited by hand (hand-written: `state_util.ts`, `externals.ts`; both are named in the generator). The Godot side freezes rules; a change to a `.gd` file means regenerate and re-check.

## Commands (run in `next/`)
- `npm run sim:gen`: transpile (prints errors, the count of dynamic fallbacks and the unknown-typed attribute names).
- `npm run data`: export the `.tres` to `next/data` (needs `godot` 4.7.1 on PATH; first run `godot --headless --path . --import` at the repo root).
- `npm run sim:scenarios`: rewrite `test/scenarios/*.json` (classes, bosses, duels, party, every Special and Super, every armor set).
- `npm run sim:golden [filter]`: record Godot's traces into `test/golden/*.json` (4 parallel, about 8 minutes for all; it prints `FAIL name` when Godot logs a script error: read `/tmp/golden_<name>.log`).
- `npm test` (or `SCENARIO=boss_ npx vitest run test/golden`): every scenario in TypeScript must give Godot's per-tick hashes.
- `python3 tools/difftick.py <scenario> <tick>`: runs both sides to that tick and prints the first state fields that differ (which fighter record, which variable). Start at the first differing tick the test names.
- `npm run test:cov`: line coverage of `src/sim` (v8).

## What a hash is
Every tick: sha256 of the canonical text of `save_state()` plus the events (format in the header of `tools/sim_trace.gd`, mirrored in `test/canon.ts`). A scenario is data: fighters (presets, soldiers of a race and unit, loadouts), a seed, an input generator seed (`InputGen`: the same integer LCG in both), ticks.

## How to debug a divergence
1. `difftick.py` names the first differing field. Find who writes it in the `.gd` and in the generated `.ts` and read both.
2. Usual causes, in order: (a) a type the generator could not infer (`G.add`/`G.idx`/`G.mem`/`G.truthy` calls are the dynamic fallbacks: improve `type_of*` in gd2ts.py so the call becomes typed); (b) int division on unknown types (`G.div` truncates only integer values); (c) negative array index (GDScript counts from the end: the generator emits `G.at` unless the index is provably non-negative); (d) a Godot behaviour: `x in [1.0]` is false for int x, `sort_custom` is not stable, Dictionary order is insertion order, a bare `load()` is the global even in a class with its own `load(state)`; (e) a Resource `duplicate()` loses its path (the TS one does too).
3. Fix the generator or the runtime (`next/src/gd/runtime.ts`), never the generated file; regenerate; rerun the failing scenario, then all.

## Rules
- Integers: JS numbers are exact to 2^53; the generator routes `+ - *` inside bit operations through `G.iadd/isub/imul` (the RNG passes 2^53). Bit ops, shifts and `1 << 33` are exact via `G.band/bor/bxor/shl/shr`.
- Vector2i is immutable `V2i`; `v.x += 1` becomes `v = new V2i(v.x + 1, v.y)`. Dictionary is `GDDict` (insertion order, Vector2i keys by value). Builtin methods are `x.$name()` (so JS `Array.find` never clashes).
- A new scripts/sim construct that the parser or emitter rejects: extend `gdparse.py` / `gd2ts.py` and add a note here. Classes outside scripts/sim that the sim calls go in `externals.ts` as faithful ports.
- When a mechanic changes in GDScript (a bug fix that ships), regenerate and re-record the goldens in the same PR: the diff of `test/golden` is the proof the change is the intended one.

## Traps the transpiler has hit (add to this list)
- A member read on a value of unknown static type must be `G.mem(x, 'k')` (it may be a Dictionary); never emit a plain `.k` there.
- Integer literals above 2^53-1 are emitted as BigInt (`123n`); `+ - *` and bit ops go through `G.iadd/imul/band...`, and `%` on a call or bit-op result through `G.imod`.
- `Script.new()` on a dynamic receiver becomes `new (x)(...)`; data `$color` loads real `G.Color`s.
- New scenario groups go in `tools/make_scenarios.py` (`baked_` Skill trees, `long_` boss fights); record with `tools/regen_golden.sh <prefix>`.
- A sim change that alters fights also changes the body motion recordings: after `npm run sim:golden` run `sh tools/regen_anim_golden.sh` (needs `godot --headless --path . --import` once) and `node tools/bundle_data.mjs` after `npm run data`, or `test/anim_parity` fails and Hal serves old data. `sim:golden` can take 25 minutes; never run a Godot test while it runs.
