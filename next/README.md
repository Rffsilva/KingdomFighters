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

<<<<<<< HEAD
## Menus (DOM over the canvas): `src/ui/`
All game menus are HTML and CSS over the Pixi canvas, not Pixi drawing. Dev page: `npm run dev`, then `/menus.html#armory` (also `skillBook`, `skillTree`, `castle`, `kingdoms`, `party`, `settings`, `landing`). Screenshots of all: `node tools/menu_shots.cjs <dir>` with the dev server on port 5199.
- `stack.ts`: `MenuStack` (windows, back, hint footer that switches between keyboard and pad glyphs). `nav.ts`: spatial focus for arrows, d-pad, left stick; A / B / LB / RB / Start; the pointer moving onto a `[data-f]` control focuses it. Mark every control `data-f`.
- `kit.ts`: compare card (worn → new, green up / red down, have / need chips), tabs, bars. `theme.css`: ink and gold from `art/style/kingdom.tres`.
- `screens/`: armory (gear only), skills (Skill book stand, Skill tree), kingdom (castle), lobby (Online Kingdoms, party), settings. They take plain view-model data (`mock.ts` stands in until the Phase 1 data layer); a screen never reads the sim.
- Rules kept from the Godot menus: one job per NPC, pictures first, details on focus, few words, mouse + pad + keyboard + touch.
=======
## Data (`npm run data`)
`tools/export_data.gd` writes every `.tres` under `res://data` to `next/data/<path>.json` (2,591 files, 16 MB, not committed). Shape: a resource is `{"$class": "ActionData", "$path": "res://data/...", <every stored property as a key>}`; a resource in its own file is `{"$ref": "res://..."}`; `Vector2i` is `{"$v2i":[x,y]}`, `Vector2` `{"$v2":[x,y]}`, `Rect2i` `{"$r2i":[x,y,w,h]}`, `Color` `{"$color":"#rrggbbaa"}`; enums are integers; packed arrays are arrays. Shared integer helpers: `src/util/int.ts`.
>>>>>>> origin/main

## Menus (DOM over the canvas): `src/ui/`
All game menus are HTML and CSS over the Pixi canvas, not Pixi drawing. Dev page: `npm run dev`, then `/menus.html#armory` (also `skillBook`, `skillTree`, `castle`, `kingdoms`, `party`, `settings`, `landing`). Screenshots of all: `node tools/menu_shots.cjs <dir>` with the dev server on port 5199.
- `stack.ts`: `MenuStack` (windows, back, hint footer that switches between keyboard and pad glyphs). `nav.ts`: spatial focus for arrows, d-pad, left stick; A / B / LB / RB / Start; the pointer moving onto a `[data-f]` control focuses it. Mark every control `data-f`.
- `kit.ts`: compare card (worn → new, green up / red down, have / need chips), tabs, bars. `theme.css`: ink and gold from `art/style/kingdom.tres`.
- `screens/`: armory (gear only), skills (Skill book stand, Skill tree), kingdom (castle), lobby (Online Kingdoms, party), settings. They take plain view-model data (`mock.ts` stands in until the Phase 1 data layer); a screen never reads the sim.
- Rules kept from the Godot menus: one job per NPC, pictures first, details on focus, few words, mouse + pad + keyboard + touch.
