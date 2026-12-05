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
