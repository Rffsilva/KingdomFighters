# Tech Stack

Target: **Mac and Windows first**. Long term, also **PlayStation, Xbox, Switch, and tablets/phones with a controller**.

## Engine: Godot 4 with GDScript
- Strong 2D tools, free and open source, with no fees or revenue share.
- Exports to Mac, Windows, Linux, iOS and Android out of the box.
- **Consoles** go through **W4 Games** middleware (Switch, Xbox Series X|S, PS5), which is paid. GDScript works on all of these (C# is only in beta on Switch and Xbox).
- Godot's scenes and resources are plain text files, which Claude can read and edit directly.

## Technical Foundations
- The simulation runs at a **fixed 60 ticks per second**. All frame data is counted in ticks, independent of the screen's refresh rate.
- The **combat simulation is deterministic** and separate from rendering. This keeps frame data exact and leaves room for **rollback netcode** (duels, and the party fallback) while party play lets each machine decide its own fighter, which is how fighting games make online timing feel fair.
- **Data-driven content**: weapons, shields, armor, Specials, Supers, Ultimates and enemies are defined as data (frame data, costs, cancels, poise, scaling formulas), not code.

## How the Simulation Works
- `CombatSim.step()` advances exactly one tick. Order within a tick:
  1. Read input: every fighter's input (player or AI) is decided from the same state first, then applied. Start buffered actions if allowed (including cancels), otherwise move.
  2. Apply action movement (e.g. the dodge dash, the hook's step) and pushes from earlier hits. Both pause during hitstop, and a frozen movement frame is never applied twice. Then fire new projectiles and move the ones in flight.
  3. Resolve hits. All connections are collected first, then applied, so two attacks landing on the same tick **trade**. Contact starts the hit freeze (hitstop) on both fighters.
  4. Advance action and stun timers, regenerate Health and Stamina. Fighters in hitstop skip the timers and the buffer countdown; their presses are still buffered, and nothing starts until the freeze ends.
  5. Push overlapping fighters apart (except one passing through, like the Lightning Dash) and keep them inside the arena. Projectiles that hit, expired or left the arena are removed.
- **Randomness**: the AI rolls dice with an integer generator stored in the sim (`rng_state`), seeded when the match starts. Same seed and inputs, same match.
- **KO**: a fighter at 0 Health without `refill_on_ko` is defeated: it can't act, be hit or block movement.
- **Units**: positions are in 1/100 px. Health and Stamina are stored ×1000. Directions are integer vectors scaled by 1000. This keeps everything in integers.
- **Hitboxes**: a rectangle in front of the attacker on the ground plane (reach + half-width); bodies are circles.
- Tick 0 of an action is its first SF frame. With startup 5, the attack's first active frame is the 6th tick.

## Web Build and Deployment
- **During development, the game is deployed to GitHub Pages** as a web build, so it can be played in a browser.
- `.github/workflows/deploy-web.yml` runs only when dispatched (by `release-web.yml` when `live` moves, or by hand from the Actions tab; merges to `main` run no workflow, since 2026-10-27, to save Actions minutes). It installs Godot, runs the sim tests (4 parallel shards; the `skip_tests` input skips them) and exports the `Web` preset (`export_presets.cfg`); it publishes it only when `live` moves (the `deploy-new-development` skill moves it up to `main`; `.github/workflows/release-web.yml` then dispatches this workflow on main for that commit, because the github-pages environment only accepts deployments from main) or by hand (the `sha` input picks the commit). If a test fails, nothing is deployed. Since 2026-10-30 the release runs the full suite on Ricardo's laptop first (`deploy-new-development`) and tags the commit `local-tests/<sha>`; `release-web.yml` then dispatches with `skip_tests=true` and `deploy-server.yml` skips its test step; without the tag GitHub runs the tests as the fallback. Both deploy workflows run `tools/stamp_build.sh` before the export, which writes the commit and the build time into `data/build_info.tres` (`BuildInfo`); the Start menus and the main menu footer show it as "Release: <local time>, <commit>" ("dev build" for the committed default). It shows only after the next release.
- The web build is **single-threaded** (no thread support), so it doesn't need special server headers that GitHub Pages can't send. It uses the GL Compatibility renderer (WebGL 2).
- Gamepads work through the browser's Gamepad API. Most browsers only report a gamepad after one of its buttons is pressed while the page is open.
- `scripts/game/gamepads.gd` (the `GamepadSupport` autoload) fills the gaps:
  - **PlayStation pads** (DualShock 4, DualSense) that a browser reports without the standard mapping get a layout by OS, so Cross = A, Circle = B, Square = X, Triangle = Y. On Windows and macOS such pads report the D-pad as one hat axis, read from the browser and turned into D-pad presses.
  - **Button names follow the pad**: with a PlayStation pad, the controls, HUD and menu hints say Cross, Circle, Square, Triangle, L1, R1, L2, R2 and Options.
  - **Menus step once per stick push** (repeating while held), instead of Godot's step on every stick movement.
  - Settings (and the training menu's Controls tab) lists each connected gamepad, its id and whether its layout is standard, known, unknown or set up here.
  - **Set up gamepad** (web only, `scripts/game/gamepad_setup.gd`): for a pad whose buttons still land wrong, the game asks for each button, the D-pad and the sticks in turn, reading the browser's raw report, and saves the learned layout for that pad to `user://gamepads.cfg`. It replaces any other layout for that pad; **Forget gamepad setup** goes back to the built-in one.
- Build locally: `godot --headless --path . --export-release "Web" build/web/index.html` (needs the web export templates). Serve `build/web/` with any static server to test it.

## Content packs
The web build is a small **core** plus **content packs** fetched when needed and kept on the device (2026-12-02, spec "Browser-first: content packs", row A; sizes Proposed). Desktop, the server, the editor and headless tests are unchanged: without `data/packs/manifest.json` (only the split build has it) `ContentPacks` says every pack is present and fetches nothing.

**How it works**
- `data/packs/packs.json` (data, written by `tools/gen_content_packs.py` from the dungeon themes, world regions, gods, unit kits and archetypes) maps pack id to res:// prefixes: a directory (trailing `/`, e.g. `res://art/armor/bone_king_crown/`) or one file (`res://audio/music/crypt.ogg`); the deepest prefix wins, everything not matched is core. Its `core` list names the gear folders that must stay core (the starting kits, NPCs, tutorial), `idle` the packs fetched quietly first.
- `tools/split_web_packs.py` runs after the export: it reads `build/web/index.pck`, follows each `.import` / `.remap` to the imported file it names (they travel with their source), writes `build/web/packs/<id>-<hash>.pck` and a smaller core `index.pck` that holds `data/packs/manifest.json` (id, file, bytes, prefixes, after, music files). Deterministic; fails when a pack is over 15 MB or the core download (pck + wasm, gzip) over 60 MB. The deploy workflow runs it and prints the sizes table in the run summary.
- Autoload `ContentPacksNode` is the `ContentPacks` class (`ContentPacks.the()`; view side, `scripts/sim` never reads it): `pack_of(path)`, `has(id)`, `exists(path)` (`ResourceLoader.exists` that also asks for the path's pack), `may_exist(path)` (for music a place names), `ensure(ids)` (awaitable), `request(ids)`, `prefetch(ids)` / `prefetch_idle()`, `progress(ids)`, `bytes_left(ids)`, signals `pack_loaded(id)` / `pack_failed(id)`, helpers `packs_for_dungeon / _region / _battle / _stats`.
- Fetching (web only): a small JS shim (`SHIM` in `content_packs.gd`) does `fetch` with progress and 3 tries, keeps the bytes in **Cache Storage** (`kf-packs-v1`, key = the file name, so a file with a new hash is a new entry and old ones are pruned at start), writes them to the engine's memory file system and `ProjectSettings.load_resource_pack` mounts them. A reload reads Cache Storage: **zero pack requests** (checked in Chromium). `?kf_packs=<url>` fetches from another base URL.
- Loaders that remember a miss (`CharacterPainter._textures`, its stem, facing and body caches, `SoundPlayer`'s pending track) drop it on `pack_loaded`; they ask `ContentPacks.the().exists(path)` instead of `ResourceLoader.exists`, which also requests the pack. A thing whose pack is not there draws without that art and it pops in when the pack lands; music starts when its pack lands (never blocks).
- Known needs wait behind the shared loading bar (`PackLoadingBar.wait_for(tree, ids)`, ArtStyle colors, the bar and the size): `Courtyard` before a dungeon descent, an Open World outing and a Battle (`Battle.start_attack` / `start_defence_of`), with the packs of the place and the party's worn gear. A failed fetch shows "No connection" and Retry.
- While a menu or the courtyard is idle (`MainMenu`, `Courtyard` call `prefetch_idle()`) the `idle` list and the `after` hints of mounted packs are fetched in the background, one at a time, after a few quiet seconds.
- Probe: `?dev=1&kf_scene=res://tools/pack_probe.tscn&probe=crypt` runs a dungeon entry without the menus and writes `window.__probe`.

**Packs** (`tools/gen_content_packs.py`): `music_menus`, `music_modes`; per race `<race>_base` (bodies, unit gear, the dungeon's and the land's area tracks), `<race>_dungeon` (the three bosses, their gear and music), `<race>_land` (field bosses); `god_<god>` one each; `gear_t1` to `gear_t4` and `gear_misc` (every other piece a chest can give, in chunks under 11 MB); `kingdom_army`. Core: scripts, data, UI, fonts, icons, `sfx.bank`, theme stings, ambience, terrain, castle, familiars, the male/female/base bodies and the starting kits', NPCs', tutorial's and fighters' gear.

**How to add content to a pack**: new gear, a boss or a music track land by themselves when its data is made (its `.tres` is reached from a unit, a theme or a region): run `python3 tools/gen_content_packs.py --sizes build/sizes.json` (the sizes file from `split_web_packs.py --sizes-json`) and commit `data/packs/packs.json`. `tests/test_content_packs.gd` fails for a gear folder, a body or a track that is in no pack and not on the `core` list. Never preload art that sits in a pack; load it by path through `ContentPacks.the().exists` and cache the miss only until `pack_loaded`.

**Sizes** (the table is regenerated by every deploy; this one is after the lossless squeeze, 2026-12-02, MiB; the first split was core 56.4, packs 170.5 MB, 226.8 in all):

| pack | MiB | files |
|---|---:|---:|
| core index.pck | 54.5 | 15473 |
| index.wasm | 37.7 | |
| **core download, gzip (56.3 MB of 1,000,000 bytes)** | **53.7** | |
| gear_t4 | 8.4 | 2007 |
| dragonkin_land | 8.1 | 978 |
| gear_t3 | 7.3 | 1672 |
| god_aurelion | 6.9 | 328 |
| goblin_base | 6.8 | 750 |
| orc_base | 6.6 | 1250 |
| gear_t2 | 6.3 | 1531 |
| music_modes | 6.3 | 12 |
| demon_base | 5.8 | 781 |
| orc_land | 5.3 | 981 |
| skeleton_base | 5.3 | 591 |
| troll_land | 5.3 | 691 |
| troll_base | 5.3 | 856 |
| skeleton_land | 5.1 | 868 |
| god_ulgrim | 5.0 | 203 |
| demon_land | 4.9 | 980 |
| music_menus | 4.8 | 8 |
| goblin_land | 4.7 | 1025 |
| troll_dungeon | 4.6 | 662 |
| dragonkin_dungeon | 4.5 | 759 |
| dragonkin_base | 4.3 | 719 |
| skeleton_dungeon | 4.3 | 658 |
| goblin_dungeon | 4.0 | 790 |
| demon_dungeon | 3.9 | 762 |
| god_gorthak | 3.7 | 206 |
| orc_dungeon | 3.1 | 546 |
| gear_misc | 3.0 | 781 |
| god_skrabba | 2.5 | 308 |
| kingdom_army | 1.2 | 251 |
| god_zul_vahar | 1.1 | 317 |
| god_morwen | 1.0 | 258 |
| gear_t1 | 0.4 | 124 |
| 32 packs, 149.9 MB in all | 204.4 | |

First dungeon (Crypt): `goblin_base` + `goblin_dungeon` = 12 MB. The core download is estimated with gzip (what a web server sends for the wasm); the pck is mostly pictures and sound and gains little. `index.wasm` alone is 37.7 MiB (9.6 MB gzip), so the core's pictures and sound (`sfx.bank` 12 MB, icons 7.5, the starting kits' and NPCs' gear 13, theme stings 4) are what is left to squeeze (bundle C).

**Measured** (2026-12-02, `tools/web_measure.mjs`, headless Chromium 1280x720, a profile on disk, the server like GitHub Pages: gzip for wasm and js, the pck raw, max-age 600; **before** = the commit before the packs, `abb5c53b`, plus the measurement scene; **after** = the split build with the service worker). **Headless Chromium draws with software GL (SwiftShader), so frame times compare builds with each other; they are not what a player sees** (4 to 7 frames a second here). Memory is the sum over all Chromium processes, so it carries SwiftShader's own buffers.

| | before | after |
|---|---:|---:|
| First load to the main menu, bytes fetched | 238.4 MB | 64.3 MB (68.0 before the lossless squeeze) |
| Same, seconds, unthrottled | 7.1 s | 6.0 s |
| Same, seconds, 20 Mbit/s | 106.0 s | 33.7 s |
| Fetched in all after 15 s idle at the menu | 238.4 MB | 85.5 MB (the idle packs and the worker's install) |
| Warm reload: bytes, seconds | 228.6 MB (Chromium's HTTP cache does not keep a 228 MB pck), 5.1 s | 0 MB (service worker), 4.3 s |
| Menu memory: JS heap, wasm, all processes (RSS) | 9.5, 199, 1249 MB | 10.1, 199, 1168 MB |
| Menu texture / video memory (`RENDER_TEXTURE_MEM_USED`) | 10.6 / 29 MB | 10.6 / 29 MB |
| Courtyard frame, average / 95th percentile | 249 / 450 ms | 211 / 267 ms |
| Crypt fight frame | 150 / 200 ms | 142 / 183 ms |
| Open World walk frame | 254 / 333 ms | 242 / 333 ms |
| Texture memory in the courtyard / Crypt / land | 296 / 141 / 212 MB | 213 / 145 / 211 MB |

What it shows: the first load is 3.5 times smaller and 3 times faster on a 20 Mbit line, a reload fetches nothing, the tab at the menu is no bigger (the wasm heap is the same 199 MB in both: the pck sits in the engine's memory file system, outside it). Frame times are the same within the noise: the packs change what is loaded, not what is drawn. Not built, bigger: the menu's quiet prefetch pulls about 17 MB (the Crypt's packs) in the first 15 seconds, which competes with the player's own first click on a slow line (hold it until the first scene change or a quiet 10 seconds); a mounted pack stays in the memory file system for good (a pack that was fetched cannot be unmounted by the engine); the 1.2 GB the tab holds at the menu in this container is mostly the software renderer, a real GPU tab needs a measurement on Ricardo's Mac and phone.

**Real play check** (`node tools/web_check.mjs --mode play`, 2026-12-02): through `tools/web_scene.tscn` (a level 10 Barbarian with a war hammer, the courtyard's own `_on_descend` and `_go_out`) the split build enters the Crypt (8 packs, the gear packs among them) and the Scrapmoor: the loading bar shows with its size, fighters, enemies, ground and the area track (set, its stream loaded; headless Chromium has no audio output, the unsplit build reads the same) match the unsplit build's screenshot. A pack the server refuses once is carried by the fetch's three tries; refused every time, the bar says "No connection" and Retry (Enter) fetches again. `tools/check_web_export.gd` passes on the split core.

### Squeezing the packs
Measured 2026-12-02 on the first split (core 56.4 MiB, packs 167.8 MiB: textures 25.3 + 91.9, music 4.5 + 73.4, `sfx.bank` 11.7). `split_web_packs.py` now squeezes the textures **without loss** (skip with `--no-squeeze`; needs Pillow):
- **WebP re-encode**: every `.ctex` that holds a lossless WebP (Godot writes it at a low effort) is encoded again at `--webp-method 5` with `exact=True` (the colour hidden under alpha 0 is kept: the importer bleeds colours into the border) and decoded back; any pixel difference fails the build. Saved 7.2 MiB. Method 6 saves about 1 percent more and costs about 4 times the time. With `exact=False` the saving is about 3 times larger (14 against 4 percent on a sample) but it changes the border colours: not applied.
- **Identical textures stored once**: 4,971 sources shared 1,530 `.ctex` (the same legs, bodies and frames drawn again); inside one pack (or the core) the others are dropped and their `.import` / `.remap` name the kept file. Saved 14.9 MiB (not across packs: a pack must stand alone). Proof in the exported build: both paths of all 4,971 sources answer `ResourceLoader.exists`, `load` and give the same pixels as the unsplit pck.
- Time: the split takes 4 minutes on 4 cores (15.5 CPU minutes), most of it the re-encode, deterministic (same export, same pack hashes). Result: core 54.5 MiB (was 56.4), packs 149.9 MB (was 170.5), first load to the menu 64.3 MB (was 68.0).

**Measured and not applied** (sizes on a 300 sprite sample, music of every fourth track):
- Lossy WebP through the import (`compress/mode=1`) at quality 0.95 / 0.9 / 0.8: 39 / 49 / 57 percent smaller than today (core 9.9 / 12.4 / 14.5 MiB, packs 35.8 / 45 / 52 MiB). Worst error on flat colour about 77 of 255, on outline edges up to 255 (mean 8 to 9.5); 15 to 22 percent of opaque pixels differ by more than 8. Contact sheet: `lossy_sheet.png` (browser-first folder).
- Cropping transparent margins: about 1 percent of the file size (lossless WebP already codes them cheaply), the gain is memory; the loaders would need the offsets.
- Music at Vorbis quality 0: 12 percent smaller (packs 8.8 MiB, core 0.5); mono at quality 0: 29 percent (21 MiB); ambience to mono: 2.0 to 1.4 MB.
- `sfx.bank` as Ogg per sound: 11.7 to about 2.1 MiB (`SoundBank` would build the streams from Ogg bytes); as IMA ADPCM about 3.1 MiB (needs Godot's layout; not tested).
- Transfer: gzip 9 / brotli of the whole core pck 81 / 79 percent, of a pack 89 to 96 percent (music pack brotli 75 percent). A `.pck.gz` for the packs would need a DecompressionStream in `ContentPacks`' fetch; the core would need the service worker. The wasm is 37.7 MiB, 9.6 gzip, 7.6 brotli; a build with modules off was not measured.

## Installable and offline
The web build is a PWA (2026-12-02, spec "Browser-first: content packs", row B). Godot's own `progressive_web_app/*` option stays **off**: its worker is named by the export's time, not by our build id, caches the pck the first time it is asked for and serves an offline page of its own, and its files do not know the `kf-build` stale check; ours is a small worker in the repository.
- `tools/web/sw.js` is the template; `python3 tools/web/make_pwa.py --dir build/web --build-id <id>` (the deploy workflow runs it after the split and the stamp) writes `sw.js` with the build id and the core file list (index.html, index.js, index.wasm, the core index.pck, the two worklets, the icons, the manifest), `manifest.webmanifest` (relative `start_url` and `scope`, so it works under `/KingdomFighters/`) and `icon-192.png` / `icon-512.png`.
- One Cache Storage cache per build, `kf-core-<id>`. The worker installs by fetching every core file with `cache: "no-cache"` (the browser revalidates, a 304 costs nothing; a first visit pays no second download), then takes over at once and deletes the older `kf-core-*` caches, so **the files of one build are never mixed with another's** (a core pck names the packs of its own manifest). A request for a fresh copy (`cache: reload / no-store`) goes to the network. It never touches `kf-packs-v1`: the packs stay in ContentPacks' own cache, which the fetch shim reads before the network, so a pack fetched once opens offline.
- The page registers it (`tools/web/head_include.html`, and the Web preset's copy: edit both, `tests/test_input_bindings.gd` checks they match) once the engine has started and 3 seconds more, so the first load is not slowed. When the stale check (`version.txt` against the `kf-build` meta) finds a new build and a worker controls the page, it asks the worker to update and reloads once it has taken over.
- Offline: the page, the engine and the menu open from the worker's cache, a dungeon whose packs were fetched opens, a pack never fetched shows the loading bar's "No connection" with Retry. Checked by `node tools/web_check.mjs --mode offline` (Chromium: load once, stop the server, reload; the rotate card still turns a phone held upright). Not checked: Safari and Firefox, the install prompt on a phone, an update across two real deploys (hand-check).

## Desktop builds and Steam (removed 2026-12-03)

Ricardo, 2026-12-03, after the coherence review: the game is browser first, so the Steam layer (`SteamService`, `SteamConfig`, `tools/steam/`, `release-steam.yml`, the `steam-release` skill) and the three desktop export presets with `build-desktop.yml` were **deleted**. The export presets are "Web" and "Linux Server" only. Kept: `DesktopShell` (window mode and size, Quit, the version line) and `addons/webrtc/`, because the game is still run from the editor or with `godot --path .` on a PC or Mac for testing. The work is in git history before PR "Delete the Steam layer" if Steam ever returns; the store art is in project files `steam/store/`.

## Performance
Performance pass 2026-11-13 (Ricardo: "the game is heating my Mac"). The view draws the whole scene again on every frame, in GDScript, so the cost of a frame is paid 60 times a second and decides how hot a machine runs. What keeps it down (rules and how to measure: the `performance-pass` skill):
- **Frame cap** (`FramePace` autoload, `scripts/game/frame_pace.gd`): the sim steps 60 times a second, so a frame between two ticks shows nothing new. On a screen faster than 70 Hz (a MacBook Pro or iPad Pro at 120 Hz, a gaming monitor) drawing is capped at `MAX_FPS` (the sim's tick rate); a 60 Hz screen is left to vsync (capping it to its own rate stutters). The desktop builds read the screen's rate; the browser does not tell it, so the frames that pass are counted and the cap set when they run fast. Off in headless runs (tests, the server) and while a movie is recorded.
- **A screen at rest is not drawn** (the engine's low processor mode, turned on by `FramePace`): a menu standing still, or a scene paused under a card, draws no frame until something changes.
- **Soft shadows are one draw call** (`Depth.cast`): the eight layers of a cast shadow go to the renderer as one triangle list built from unit shapes, in place of eight polygons cut into triangles again on every frame. Every fighter, NPC, tree and tuft has one.
- **Figures** (`CharacterPainter`): the layers a part has (outline, six tint layers, the art) are looked up once per part, not on every frame; the rim no longer asks the file system which file to draw (and since 2026-11-14 it is not a pass of its own: see the second pass below).
- **Courtyard**: blocks and beams off screen are skipped (`CourtyardPainter._in_view`: the castle has some 200 fence posts, walls and counters, the screen shows a handful); the quest guide's stop is read from the quest chain twice a second, not twice a frame.
- **Open World**: a ground cell's kind, texture, colors and clutter are worked out the first time it is seen and kept.
- **Measured** in the cloud container (a CPU two to three times slower than a Mac, no GPU; `perf` step of `tools/play_script.gd`, scripts in `tools/play/perf/`), CPU per frame with no renderer and draw calls per frame with one:

| Scene (`tools/play/perf/`) | CPU a frame, before | after | Draw calls a frame, before | after |
|---|---|---|---|---|
| Main menu, standing still | 0 ms | 0 ms | 35, drawn every frame | 35, not drawn again |
| Training Room, nobody moving | 6.6 ms | 3.3 ms | 357 | 287 |
| Courtyard | 24.5 ms (41 fps reached) | 13.3 ms (60) | 4,224 | 2,506 |
| Throne room (scene removed 2026-11-14) | 3.3 ms | 3.3 ms | 225 | 169 |
| Open World, the outpost | 33.3 ms (30 fps) | 16.8 ms (60) | 5,806 | 2,600 |
| Survivor run, 15 fighters | 18.6 ms (54 fps) | 13.5 ms (59) | 1,178 | 1,071 |
| Crypt fight | 18.0 ms (56 fps) | 13.8 ms (58) | 1,124 | 1,084 |

  The pictures match: with `--fixed-fps 60` the Open World's shots (`world_shots.gd camp0` and open ground, seed 7), the Crypt fight, the Training Room and the main menu are pixel for pixel the same before and after; in the courtyard only the NPCs' idle poses differ (the shot lands on another tick).

- **Open World clutter, sweep 4 (2026-11-13)**: each tuft, weed and stone keeps its soft shadow (`Depth.cast_kept` / `draw_kept`: built once around the origin, laid at the feet with one native transform), its texture, anchor and tint, so a frame pays no script loop per piece. Ground drawing (`WorldPainter.draw_floor`, script ms a frame, headless, three runs each, a busy container): 5.6 before, 4.0 after. The shots (outpost seeds 7 and 11, camp 0, night, a god's arena, zoom 0.7) are pixel for pixel the same except one HUD pixel off by 4/255 (`/mnt/project-files/todo-sweep/perf/before` and `after`). No texture is cached (nothing new in memory). A rendered-ground cache like the plain arena's was not built: the camera moves in fractions of a pixel (a cached sprite would be resampled while walking, which changes the picture), and the ground holds animated water, mud bubbles and camp rings.
- **A figure and the Open World ground, second pass (2026-11-14, Ricardo: "Do all the things that are ready to be fixed")**: a figure cost 0.54 ms of script a frame (posing 0.15, the rim pass 0.18, the body 0.15, the rest 0.06) and most of the two passes was not the walk but each part: paths built with `%`, then looked up by their whole length, several times per layer.
  - **One walk** (`CharacterPainter.draw`): the figure is walked once. Each part's rim shape goes on the canvas at once (`_rim_too`, under `_rim_ko`) and the body's own draws are kept as a flat list (`_ops`, `OP_*`) and played after the rim and the glows (`_play_ops`), so the order on the canvas is the old one: rim, glows, body. A figure without a rim (down, faded, reduced effects), the glow pass and a dodge's afterimages draw at once as before.
  - **A part's art is one record** (`_art`, `_stem_art`): its layers with their textures and where each sits on its canvas, its plain texture, its dye layer and, once a rim asks, its two rim shapes. Callers keep the record by folder and file (`_art_in`), by gear piece (`_gear_dir`), a head's parts by look, facing and hidden hair (`_head_parts`), a held weapon's facing art by weapon and facing (`_facing_art`), so a frame builds no path for them.
  - **Tints are kept** (`_keep_tints`): by race and Race Fighter (they never change), and by look with its colors compared first (the character editor changes a look under the painter).
  - **Open World ground** (`WorldPainter`): a border's ragged tongue is worked out once per cell pair (`_edges_kept`: points with the camera at zero, uvs, triangles, color, texture) and laid by one transform as two triangle lists; a road keeps its pieces and widths (`_paths_kept`) and one wholly off screen is skipped. `TerrainArt` keeps the cap and face textures. Courtyard fence pieces no longer sort with a new lambda each.
  - **Not cut, measured**: posing itself (`_animate`, about 0.09 ms a figure, and the arms' geometry: plain arithmetic the picture depends on tick by tick); the courtyard's stations without their figures (each under 0.2 ms); the courtyard's blocks (`_block`, about 2.4 ms in all, native draw calls); a road's per-piece circle and line.
  - **Measured** (cloud container, headless, script ms a frame, the median of three runs; timers round `ArenaView._draw` and `CharacterPainter.draw`):

| Scene | Figures, before | after | The view's whole draw, before | after |
|---|---|---|---|---|
| Courtyard (11 figures) | 6.1 | 4.8 | 13.2 | 12.2 |
| Open World, the outpost (5) | 3.2 | 2.2 | 12.4 | 10.6 |
| Crypt fight (6) | 3.5 | 2.5 | 10.4 | 9.1 |
| Survivor run (15) | 7.0 | 5.2 | 12.3 | 10.9 |
| Training Room (2) | 1.4 | 0.75 | 3.6 | 2.5 |

    Open World ground alone: edges 1.5 to 0.65, paths 1.35 to 0.6, `draw_floor` 6.4 to 4.9. Draw calls are unchanged (the same draws are made). The `cpu` number of the `perf` step did not show these cuts (it moves in steps of about 3 ms in a headless run): use section timers.
  - **The pictures match**: 193 frames of seven clips (`tools/play/look/`: hammer closeup, Skill effects, ground effects, the impact ladder, the monsters and the skeletons' lineups, the Crypt fight; a shot after every step, `--fixed-fps 60`, a fixed `seed()` and a fresh `XDG_DATA_HOME`) are pixel for pixel the same before and after, and the Open World walks (three scripts) byte for byte. One thing was held still for the comparison: a hit's twist side and the sparks' spread are picked from the fighter's object id (`get_instance_id() % 2`), which changes with the order objects are made in, so it differs between two builds.
- Not done yet (in [todo.md](todo.md), Performance): numbers from Ricardo's Mac; the web build's first numbers are in Content packs.

## Memory

- **A scene's objects must be freed with it** (2026-11-13, Ricardo's browser crashed after 15 minutes and again at the Crypt's mouth). A counted object (`RefCounted`) is freed when nothing holds it, so two that hold each other are never freed. It is easy to write: a painter keeps props whose `draw` is a lambda that uses the painter (a lambda holds the object it is written in and everything it captures), or a helper is handed its owner (`OrcYards.new(self)`). Every Open World outing left its map, sim, painter, life layer and the art they cached in memory this way: in a test browser the picture memory went from 90 MB to 425 MB over six outings, about 55 MB each, with no end.
- **The rule**: a scene calls `SceneRelease.drop(obj)` in `_exit_tree` for each view object it made (`world.gd` does for its painter and `WorldAlive`); a helper that must know its owner holds it with `weakref` (`OrcYards`). `tests/test_scene_release.gd` opens ten scenes, leaves each and fails when a counted object one of its nodes held is still alive: add a new scene to its `SCENES`.
- **How to look**: after the game quits with `--verbose`, Godot lists every resource still in use and the textures still allocated; a scene's objects that should be gone show there. Texture memory while playing is `Performance.RENDER_TEXTURE_MEM_USED` (it works in a release web build; `MEMORY_STATIC` does not).
- **The web build's floor**: before the content packs (2026-12-02) the whole `.pck` (236 MB, of it 69 MB music) was held in the page's memory from the first screen; now it is the core plus the packs the tab has mounted (a mounted pack stays in memory, a returning tab holds only the packs it uses), about 660 MB for the tab at the main menu in Chromium. All the art decoded at once would be 2.6 GB, so nothing may cache art across scenes without a cap.

## Prototype-Only Choices
These exist to make the prototype playable. They are not design decisions yet (see Open Questions in [decisions.md](decisions.md)).
- **The main menu** (`scenes/main_menu.tscn`, `scripts/game/main_menu.gd`) is the scene the game starts in: **Battle**, **Kingdom**, **Online**, **Settings** and **Info**. **Battle** opens a second page with **Tutorial**, **Training Room**, **Versus** and **Online Versus** (B / Esc goes back); leaving one of those modes comes back to Battle. **Kingdom** opens the character slots (`scenes/characters.tscn`, `scripts/game/characters_screen.gd`): a filled slot's banner enters **Kingdom mode** for that character: the castle courtyard (`scenes/courtyard.tscn`, `scripts/game/courtyard.gd`). The courtyard runs on the combat sim, with the courtyard's walls, the pen's fence, the well and the chest as `SimConfig.walls` (solid rectangles fighters can't cross, projectiles fly over) laid out in a `CourtyardLayout` (`data/kingdom/courtyard.tres`); out of the pen the scene passes only walking to the sim (`Courtyard.filter_input`). `ArenaView` draws it with a `floor_drawer`, depth sorted `props` and `show_hud` off outside the pen; the art is `scripts/game/courtyard_painter.gd`, colors from the ArtStyle's Castle courtyard group. The chest opens the slots screen on that character's gear (`characters_screen.gd` statics `courtyard_slot`, `courtyard_spawn`, `gear_from_courtyard`) and comes back by the chest. Info has two tabs (LB / RB or the arrow keys switch them): **What is Kingdom Fighters?** and the **Glossary** (`scripts/game/glossary.gd`), which explains the mechanics and builds its numbers from `SimConfig`, `StatRules` and the weapon data, so retuning a number updates the text (`tests/test_glossary.gd` checks it).
- **The Tutorial** (`scenes/tutorial.tscn`, `scripts/game/tutorial.gd`): the lessons of `data/tutorial/course.tres`, played by `TutorialRunner` (`scripts/game/tutorial_runner.gd`), which builds the sim for a lesson, presses the opponent's buttons on its timer and checks the step's goal from the sim's events. Demos are input tracks fed to the same sim. Its menu is `scripts/game/tutorial_menu.gd`; finished lessons are saved in `user://tutorial.cfg`. See [design/tutorial.md](design/tutorial.md). Settings holds the controls (the same page as the training menu's Controls tab, `scripts/game/controls_page.gd`) and a Back button.
- **Versus** (`scenes/versus.tscn`, `scripts/game/versus.gd`): a 1 vs 1 match.
  - **Side select**: every controller (the keyboard with touch, and each gamepad) moves left to **P1** or right to **P2**. Sides nobody takes are played by the AI (`data/ai/versus.tres`: the Brigand's habits, an aggro range wider than the arena, and it parries or dodges projectiles it sees coming). The controller that picked Versus in the main menu is the **main controller** and starts on P1. The main controller also sets the **match length** (up / down, or click it): first to **1, 2, 3 or 5** round wins, **2** by default (a best of 3).
  - **Character select**: each side picks one of the presets (the training catalog's presets). Each player picks with their own controller; the main controller then also picks for the AI sides. **Left / right picks the weapon set the side starts every round with** (set 1 or set 2); a gamepad player switches their gamepad controls with LB / RB. Back takes back a pick; the main controller backs out to side select.
  - **The fight**: played in **rounds**. Both sides start from the base player (`data/fighters/player.tres`) dressed in their preset, and stay down on KO. A KO wins the round (a double KO is a draw, won by nobody); the next round starts with full health and positions reset, but **each side's Super gauge carries over** (it starts empty in round 1). The HUD shows the round number and a pip per round win needed. The first side to the round wins takes the match, then the end-of-match menu: Rematch, Character select, Main menu. Esc, the gamepad's Menu button or the touch Menu button pauses.
  - Each side reads only its own controller (`controller` in `input_bindings.gd`); touch plays with the keyboard. The pure select logic is `scripts/game/versus_setup.gd` (tested in `tests/test_input_bindings.gd`); the screens are `scripts/game/versus_select.gd`. Menus steer with the arrows or move keys, the D-pad or the stick, Enter / A to confirm and Esc / B to go back; mouse and touch can click everything.
- **Sound and music** (`scripts/game/sound_*.gd`, `GameSound` autoload, `audio/`): effects from `audio/sfx.bank`, music from `audio/music/*.ogg`, both synthesized by `tools/gen_audio.py`. The sim never plays anything; `ArenaView.on_step` gives each step to a `SoundDirector`. See [design/audio.md](design/audio.md).
- **Online mode** (`scenes/online.tscn', `scripts/game/online_mode.gd` lobby, `scripts/game/online_courtyard.gd`: the courtyard with the others in it): the landing menu's **Online**, the castle courtyard shared by up to 8 players in a room the host's browser runs, web build only. `scripts/net/`: `HubTransport` / `PeerJsHubTransport` (a host and many guests), `WorldLink` (the room's protocol), `OnlineWorld` (the others as `FighterStats.replica` fighters in the sim), `Duel` (a rollback `OnlineMatch` between two players on the dueling ground, packets relayed by the host) and `DuelWatcher` (what a spectator in the stands replays of it). The castle scrolls: `ArenaView.camera` and `center_on`. See [design/online.md](design/online.md#online-mode).
- **Online Versus** (`scenes/online_versus.tscn`, `scripts/game/online_versus.gd`): a 1 vs 1 match against a friend in an invite-based room, with rollback netcode (`scripts/net/`), web build only. See [design/online.md](design/online.md).
- **The Training Room** (`scenes/training_room.tscn`, `scripts/game/training_room.gd`): the player against a dummy. **Esc or the gamepad's Menu button opens the training menu** (`scripts/game/training_menu.gd`) and pauses the game; its **Main menu** button goes back to the main menu. On a gamepad, LB / RB switch tabs and B closes it. Four tabs:
  - **Training tab**: dummy type (**Standing**, **Attacks every 2 s** for defense practice, **Full AI** = the Brigand), dummy rank (Normal, Champion, Elite, Boss), Stamina and Mana (**Normal** or **Infinite**), Super gauge (**Full at start**, the default, **Empty at start**, or **Infinite**: full or empty applies to both fighters at every reset, infinite only to the player), show hitboxes, frame by frame (the game only advances on "Step one frame"), reset positions.
  - **Presets tab**: ready-made characters (`presets` in `data/training_catalog.tres`, files in `data/presets/`: 20 level 30 characters, one for each main hand weapon family, Barbarian Hammer first (`tools/gen_presets.py`, listed in [content/presets.md](content/presets.md)). Each shows its level, stats, totals (Health, Mana, Stamina, defense or Barrier), armor, weight / capacity and the Skills it learned but doesn't equip ("Also learned"). Loading one puts its level, stats, weapons, armor and Skills of both weapon sets on the player and resets. The Training Room starts as the first preset, the Barbarian.
  - **Character tab**: the player's level (1, 5, 10, ... 60) and 7 stats (in steps of 5), the player's main-hand and off-hand weapons (empty main and off hand = Fists) for weapon set 1 and set 2 (switched with RT + LT), armor (helm, gloves, chest, pants), Specials (X, B, Y), Supers (1, 2) and Ultimate for each weapon set (a set 2 slot left on "Same as set 1" keeps set 1's Skill), chosen from everything in `data/training_catalog.tres`. Weapons show their types, Skills their type and stat requirements, armor its type and requirement; the Skills bar marks Skills the weapons in hand can't use. Starts from the Barbarian preset; any change resets the round. New content is added to the catalog by the content skills.
  - **Controls tab**: rebind every action for keyboard and gamepad (see [controls.md](design/controls.md)).
- **Controls** (`scripts/game/input_bindings.gd`): rebindable bindings of one or two inputs per action, for keyboard and gamepad, saved to `user://bindings.cfg`. The gamepad uses a preset (Arcade, Soulslike or Custom, see [controls.md](design/controls.md)); only Custom is rebound. In Versus each side's gamepad preset is picked on the character select (`controls` in `versus_setup.gd`). Touch reports straight to it. Training actions are bindable too: Reset positions (Backspace / View) and Step one frame (period).
- **Supers and the Ultimate**: Super Fireball, Barrage and Rage Grab (see [skills.md](design/skills.md)). The HUD shows the Super gauge (3 segments), the Supers and Ultimate with their inputs and bar cost, and a timer and red aura while Enraged.
- **Brigand**: a Normal-rank enemy (the Full AI dummy) with a Club (light 7/3/12, medium 12/5/16, heavy 22/6/28, parry) and the dodge, driven by the AI (see Enemy AI in [combat.md](design/combat.md)). It stays defeated on KO; Reset brings it back.
- **Touch controls** (`scripts/game/touch_controls.gd`): shown on touch screens. See [controls.md](design/controls.md).
- **Training dummy**: stands still, or (Attacks every 2 s) attacks toward the nearest fighter every 120 ticks with a slow, telegraphed strike, and refills its health on KO.
- **Placeholder visuals**: paper-doll sprites with placeholder art (see [art.md](design/art.md)), drawn by `scripts/game/character_painter.gd`. A colored ring under each fighter shows its team. Tints: orange = SF, dark = RF, red = hitstun, blue = blockstun, see-through = invulnerable, grey = defeated; yellow outline = attack in SF, red box = attack in AF, white = dodge i-frames, blue ring = parry AF.
- **Skills bar** (2026-10-14): along the bottom edge of the 1280×720 view, a slot per Special, Super and the Ultimate of the weapon set in hand (`scripts/game/skill_slots.gd`, drawn by `arena_view.gd`), each with its keyboard / gamepad input and cost. Lit when usable now, dimmed with the cost in red when Mana, Stamina or the Super gauge is short (the strip under it shows how much of the cost is held), struck out ("needs Magic") when the weapons in hand can't use it. Centered in the Training Room (clear of the touch stick and buttons), at each side's edge in Versus. In portrait the view sits above the touch panel, so it never overlaps.
