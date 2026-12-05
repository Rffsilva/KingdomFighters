# next/: the migration spike (Phase 0)

A trial of moving Kingdom Fighters from Godot to PixiJS and TypeScript. Nothing here ships. Plan: the "Migration plan: Kingdom Fighters to PixiJS and TypeScript" doc. Godot ignores this folder (`.gdignore`).

- `src/sim.ts`: the first slice of `scripts/sim/combat_sim.gd`: walking, body separation, the arena clamp. Integer math; `div` truncates toward zero like GDScript.
- `test/trace_parity.test.ts`: the parity gate. It replays the scenario in `test/traces/walk.json` and compares every fighter on every tick with what Godot did.
- `src/main.ts`, `index.html`: a PixiJS scene of real sprites moved by the TypeScript sim (`?n=30&renderer=webgl|webgpu&seconds=20`, result in `window.__kf`).

```
npm install
npm test                      # parity check against the stored Godot trace
npm run dev                   # the scene
godot --headless --path .. --script res://tools/trace_dump.gd -- walk test/traces/walk.json   # record a new trace (run from next/)
```

## Data (`npm run data`)
`tools/export_data.gd` writes every `.tres` under `res://data` to `next/data/<path>.json` (2,591 files, 16 MB, not committed). Shape: a resource is `{"$class": "ActionData", "$path": "res://data/...", <every stored property as a key>}`; a resource in its own file is `{"$ref": "res://..."}`; `Vector2i` is `{"$v2i":[x,y]}`, `Vector2` `{"$v2":[x,y]}`, `Rect2i` `{"$r2i":[x,y,w,h]}`, `Color` `{"$color":"#rrggbbaa"}`; enums are integers; packed arrays are arrays. Shared integer helpers: `src/util/int.ts`.

## The sim port (`src/sim`, generated)
`scripts/sim/*.gd` is transpiled to `src/sim/*.ts` by `tools/gd2ts/gd2ts.py` (never edit those files; see the skill `sim-to-ts`). Runtime: `src/gd/runtime.ts`; data loader: `src/gd/data.ts`. Golden traces: `tools/sim_trace.gd` records Godot, `test/golden/sim_golden.test.ts` replays the scenarios of `test/scenarios` in TypeScript and compares the state hash of every tick.
