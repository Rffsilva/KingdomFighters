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

## Menus (DOM over the canvas): `src/ui/`
All game menus are HTML and CSS over the Pixi canvas, not Pixi drawing. Dev page (needs `npm run data && node tools/bundle_data.mjs`; `?class=barbarian` picks the class): `npm run dev`, then `/menus.html#armory` (also `skillBook`, `skillTree`, `castle`, `kingdoms`, `party`, `settings`, `landing`, `trainer`, `weaponMaster`, `blacksmith`, `gambler`, `bank`, `info`, `creator`). Screenshots of all: `node tools/menu_shots.cjs <dir>` with the dev server on port 5199.
- `stack.ts`: `MenuStack` (windows, back, hint footer that switches between keyboard and pad glyphs). `nav.ts`: spatial focus for arrows, d-pad, left stick; A / B / LB / RB / Start; the pointer moving onto a `[data-f]` control focuses it. Mark every control `data-f`.
- `kit.ts`: compare card (worn → new, green up / red down, have / need chips), tabs, bars. `theme.css`: ink and gold from `art/style/kingdom.tres`.
- `screens/`: armory (gear only), skills (Skill book stand, Skill tree), kingdom (castle), npcs (Trainer, Weapon Master, Celestial Blacksmith, Kingdom Bank, Gambler, Info), creator, lobby (Online Kingdoms, party), settings. They take plain view-model data; a screen never reads the sim.
- `views/` (since the menus were wired to real data): one `Game` (`game.ts`: a real `CharacterSheet`, the `AccountChest` with the Kingdom's `KingdomState` in `chest.realm`, the rules) and a view-model builder per screen (`armory.ts`, `skills.ts`, `castle.ts`, `npcs.ts`, `creator.ts`), each reading the generated game logic (CharacterStats, GearBest, SkillUpgrades, SkillQuests, WeaponChoice, GearUpgrade, KingdomState) and calling the same methods the Godot menus call; every change ends in `game.save()` (browser storage, key `kf.menus.save.v1`). `screensFor(game, stack)` in `index.ts` builds every menu from a Game. `demo.ts`: a lived-in save for the dev page and the tests. Icons: names like `armor/acolyte_chest` are the game's art (`art/icons/armor/acolyte_chest.png`, `setArtBase`), flat names are the old placeholders.
- Not wired yet: Gambler (its roll logic is not ported), Online Kingdoms and the party room (need the server link), Settings (no saved settings yet). Skill icons use a glyph chosen from the Skill's id and shape, not the effect looks (EffectLooks is not ported). `CharacterSheet.grant_free_skills` / `kind_of` fail in the generated code (`Kind.$size`): `views/game.ts` has `freeSkills`, and `views/skills.ts` avoids `kind_of`.
- Test: `test/ui/menus_views.test.ts` (needs `npm run data`) drives every NPC job on a real saved character.
- Rules kept from the Godot menus: one job per NPC, pictures first, details on focus, few words, mouse + pad + keyboard + touch.

## The client (`src/client/`, Phase 4)

The PixiJS game client. It draws a `Snapshot` (`contract.ts`) and returns a `ClientInput`; it never calls into the sim.

- `contract.ts`: the view-model the sim and runners fill each tick (fighters with their paper-doll parts, projectiles, ground telegraphs, props, events, the HUD numbers).
- `assets.ts`: textures by name (`human/male/body_E`), loose files from `art/` in dev, atlas packs (`packs/manifest.json`, Pixi spritesheet JSON, `names` per pack) loaded on demand or prefetched when idle.
- `renderer.ts` (layers, camera, depth sort), `character.ts` (layers by the rig numbers, arms and weapon turned by code from an action's phase), `world.ts` (floor, walls, one light with cast shadows, the light overlay), `effects.ts` (hits, projectiles, telegraphs, numbers, shake), `hud.ts`.
- `input.ts` (keyboard defaults and Xbox pad as in `input_bindings.gd`, touch controls as DOM), `audio.ts` (`sfx.bank` reader, takes, positional, music).
- `demo.ts`, `sheet.ts`: `client.html` (scripted scene; `?n=40&dark=0.5&shot=1&touch=1`) and `client.html?sheet=1` (every facing and pose on one sheet).

```
npm run dev      # http://localhost:5173/client.html  (dev serves ../art and ../audio)
```

## Atlases (`npm run atlas`)
`tools/pack_atlas.py` packs `art/**/*.png` into lossless WebP spritesheets per content pack (the same `data/packs/packs.json` grouping the Godot web build uses; unlisted pictures and the `core` folders are the pack `core`). Output in `next/build/packs/`: `manifest.json` (`{packs: {id: {sheets, names, prefetch}}, idle}`) and, per pack, `packs/<id>-<n>.webp` + Pixi spritesheet `packs/<id>-<n>.json`. Frame names are the path under `art/` without extension. Transparent margins are trimmed, identical pictures stored once. Today: 31 packs, 81 MB, core 21 MB, 2.5 minutes; 124 random pictures rebuilt from the sheets match the originals pixel for pixel.

## Game logic (`src/game/`)
The plain-data parts of `scripts/game` (CharacterSheet, AccountStore, Appearance, FamilyColor, SkillUpgrades, SkillSwaps, SkillPurposes, WeaponChoice, DeepRules, VaultMerge, SavePaths, ArchetypeData, TrainingCatalog) are generated like the sim: `npm run game:gen` (from `next/`, or `next/tools/gen_game.sh`; the list is in that script). `gd2ts.py --extra a.gd,b.gd` writes them to `src/game/` and `_registry.ts` (`GAME_CLASSES`, add it to the sim's `CLASSES` for the data loader). File and engine IO is left out (`SKIP_FUNCS` in gd2ts.py: AccountStore load and save); `src/game/externals.ts` supplies what the logic reaches for (`installGameExternals(readText)`: data files, Color, roster slot count, rig skin count; icon helpers throw).
Parity: `tools/golden/trace_sheet.gd` (`tools/golden/record.sh sheet`) records 10 sheet scenarios (90 random ops each: XP, Skill XP, tree picks, equip, quests, clears, stats), account dictionaries and codes; `test/game/sheet_golden.test.ts` replays them and compares every checkpoint (saved dictionary, code text, derived numbers, baked fighter).
`src/game/vaultCodec.ts`: `createGameVaultCodec()` gives the Node server (next/server `VaultCodec`) the game's own cleaning of rosters, chests, pieces and spares (AccountVault, AccountStore), checked against `tools/golden/trace_vault.gd`.
Gear, loadout, build, quest, stats and reward helpers (GearBest, LoadoutCheck, RecommendedBuild, PartyRole, CharacterStats, CutView, StatMarks (logic only), SkillQuests, DungeonRewards, DefenseReadout, WeaponReadout, DungeonRun, ArchetypeList, ...) are checked by `tools/golden/trace_gear.gd` (700 calls on 14 characters and 3 vaults) in `test/game/gear_golden.test.ts`.
QuestBook (with its inner classes Quest and Context, which gd2ts splits into their own files) is checked by `tools/golden/trace_quests.gd` (900 calls) in `test/game/quest_golden.test.ts`. `QuestBook.Context.live` (device progress files) is not ported: build a `Context` by hand. A script used as a resource (`res://scripts/sim/x.gd`) resolves to its generated class.
SurvivorCards (the run-level cards) is checked by `tools/golden/trace_survivor.gd` and CourtyardLayout (the castle's places, quarters, walls and fences, from `data/kingdom/courtyard.tres`) by `tools/golden/trace_courtyard.gd`. `src/game/rng.ts` is Godot's `RandomNumberGenerator` (PCG32: seed, state as BigInt, randi, randi_range match Godot; randf is not ported). The data export now writes `Vector3i` as `$v3i` and `PackedVector2Array` as a list of `$v2`. LessonData, LessonStep, TutorialCourse, TourStop and KingdomTour load as resources (their progress files are not ported).

## Golden traces of the combat sim
`tools/sim_trace.gd` records Godot (a hash of the whole saved state and events per tick), `test/golden/sim_golden.test.ts` replays the scenarios of `test/scenarios` (classes, bosses, duels, every Special and Super, every armor set) in the generated `src/sim` and compares every tick. Skill `sim-to-ts`.

`play.html` (`?class=wizard_staff&foes=6&level=12&race=troll`): a solo wave fight on the real TypeScript sim through the SnapshotBuilder. Needs `npm run data && node tools/bundle_data.mjs` and `npm run atlas` first; `src/client/look.ts` chooses a fighter's parts from its stats, `play.ts` turns the client's input into SimInput.

`training.html` (`?class=<preset id>`, `?mode=duel`): the Training Room and the Duel Pit against an AI rival in the new client. `src/client/shell.ts` is the game shell every mode plugs into (the `Mode` interface: restart, step, snapshot, pause entries; boot of the data bundle, the pack loading bar `loading.ts`, pause menu on the MenuStack, a menu button for touch, `public/sw.js` for offline play in a production build). Modes: `src/modes/training_room.ts` (logic port of training_room.gd, options and loadouts from a preset or a saved CharacterSheet), `training_mode.ts`, `duel_pit.ts`. Option pages: `src/ui/screens/training.ts`, `duel.ts`.

## Courtyard and dungeons (`kingdom.html`, `src/modes/kingdom_mode.ts`)
The Kingdom as one client Mode on the Shell: `Courtyard` (`src/modes/courtyard.ts`: the real sim with `CourtyardLayout.walls()` as SimConfig.walls, walk speed +25 %, NPCs from `data/kingdom/npc_cast.json`, the spot under the feet becomes the hint) and `DungeonScene` (`dungeon.ts`: `DungeonRun` makes the map, `DungeonRunner` wakes the packs, `runner.step()` then `sim.step()` like dungeon.gd). Pages: `kingdom.html` (courtyard), `?at=gatekeeper` (start at a spot), `?class=wizard&level=12&fresh=1` (new character), `?theme=0&floor=1&seed=7` (a floor), `?deep=1` (a Depth of the Deep). Interact (P / A) at the Gatekeeper opens the Descent chooser (locks follow the sheet's cleared floors); the other spots open the menu screens of `src/ui/screens` (mock data until the data layer). A cleared floor's chest pays XP, gold and loot into the browser save (`src/client/local_save.ts`, localStorage `kf.next.save.v1`: one CharacterSheet plus the account chest).
Area painters: `src/client/courtyard_view.ts` (outline, quarter grounds, streets, buildings as lit blocks, NPC figures) and `dungeon_view.ts` (tile map from the DungeonMap, theme colors from `dungeon_looks.json`, written by `tools/gen_dungeon_looks.py`). `AreaView` gained optional `outline`, `patches`, `labels`, `tileMap` and wall colors (contract.ts, additive). Not yet: roofs, trees, moat and per-building art (the Godot painter is 2,800 lines of procedural drawing), torches and dressing in dungeons, race looks for monsters (look.ts), the pen's dummy fight, work yards, the Open World gate, Online, quests and the minimap.

## Open World, Survivor, Battles (`src/modes/`, pages `world.html`, `survivor.html`, `battles.html`)
Each is a client `Mode` (Shell API) on the real TypeScript runners: `WorldMode` (WorldGenerator map, same land every outing; WorldRunner; Interact at chest, castle gate, Quartermaster, flames, the god's gate; fall wakes at the outpost; minimap and full map `N`; god arenas seen from further back), `SurvivorMode` (SurvivorRun, auto combat, DOM card picker, shards, act floors), `BattleMode` (BattleRunner siege, `R` cycles orders, the gate as the top bar). `?land=deepmoss|hoard_arena|...`, `?threat=1..5&race=orc`, `?class=<preset>&level=<n>&seed=<n>`.
- `world_paint.ts` paints a WorldMap from baked pictures (cell floor with ground kinds, wobble, clutter; props tinted from the land's palette); `theme_floor.ts` floors by dungeon theme; `monster_look.ts` + `race_data.ts` give races, Race Fighters, bosses and gods their own bodies (`art/human/<unit>/`).
- Additive client contract fields: `AreaView.key/ground/groundTextures`, `PropView.tint`, `Snapshot.cameraFocus/zoom`, `Mode.onInput`.
- Not yet: the Godot painter's hand-drawn shapes (tents, carts, yard air, patrols, WorldAlive civilians and NPC figures for the Quartermaster and board), rewards and saves, Online, boss_builds.json bodies (fused/ground-drop gods), the gatehouse and battle camps. Tests: `test/modes/`.
## Looks and sound of the client (icons, effects, SoundDirector)
- `npm run data` now also exports `art/style` (effects.tres, kingdom.tres) and `art/human` (rig.tres); `src/client/view_data.ts` installs the looks, the rig and `data/audio/sound_map.tres` as raw JSON at boot (`boot.ts`).
- Icons: `icons.ts` (texture names by id: `icons/weapons/<id>`, `icons/armor/<folder>`, Skill glyph by effect shape, element), `recolor.ts` (the grey glyph recolored with the element's [glow, core] and corner marks, cached), `palette.ts` (ArtStyle colors). `SlotView.skill` carries a Skill's icon spec; the HUD draws Combo and Unique with the weapon icon, Supers framed pale, big Supers red.
- Sound: `sound_director.ts` is `SoundMap` + `ImpactWeight.rung` + `SoundDirector` ported by hand; the SnapshotBuilder runs it after each step and puts `{type:"cue"}` events in the snapshot (every mode gets them; the shell plays them with `GameAudio.playCue`: volume, pitch, delay, start offset, the dip under a big blow, the fight stem of the music). `audio.ts` has the loudness curve (slider squared), music trim -10 dB, defaults Master 50% and music 45%, ambience beds. `test/sound_cues.test.ts` fails if a cue names a sound the bank lacks.
- Effects: `effect_shapes.ts` draws projectile shapes (orb, fireball, beam, bolt, arrow, knife, axe, ...) and Skill looks (areas, strikes, melee flashes) from vectors in element colors, sized by the impact rung; the SnapshotBuilder emits `skillfx` events at a Skill's first active frame. `Effects.punch` and `Effects.dim` carry the rung 4 and 5 zoom and dim for the renderer.
