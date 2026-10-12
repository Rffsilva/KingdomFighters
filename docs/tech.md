# Tech Stack

Target: **Mac and Windows first**. Long term, also **PlayStation, Xbox, Switch, and tablets/phones with a controller**.

## Engine: Godot 4 with GDScript
- Strong 2D tools, free and open source, with no fees or revenue share.
- Exports to Mac, Windows, Linux, iOS and Android out of the box.
- **Consoles** go through **W4 Games** middleware (Switch, Xbox Series X|S, PS5), which is paid. GDScript works on all of these (C# is only in beta on Switch and Xbox).
- Godot's scenes and resources are plain text files, which Claude can read and edit directly.

## Technical Foundations
- The simulation runs at a **fixed 60 ticks per second**. All frame data is counted in ticks, independent of the screen's refresh rate.
- The **combat simulation is deterministic** and separate from rendering. This keeps frame data exact and leaves room for **rollback netcode** in online co-op, which is how fighting games make online timing feel fair.
- **Data-driven content**: weapons, shields, armor, Skills, Supers, Ultimates and enemies are defined as data (frame data, costs, cancels, poise, scaling formulas), not code.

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
- `.github/workflows/deploy-web.yml` runs on every push to `main` (or by hand from the Actions tab). It installs Godot, runs the sim tests, exports the `Web` preset (`export_presets.cfg`) and publishes it. If a test fails, nothing is deployed.
- The web build is **single-threaded** (no thread support), so it doesn't need special server headers that GitHub Pages can't send. It uses the GL Compatibility renderer (WebGL 2).
- Gamepads work through the browser's Gamepad API. Most browsers only report a gamepad after one of its buttons is pressed while the page is open.
- Build locally: `godot --headless --path . --export-release "Web" build/web/index.html` (needs the web export templates). Serve `build/web/` with any static server to test it.

## Prototype-Only Choices
These exist to make the prototype playable. They are not design decisions yet (see Open Questions in [decisions.md](decisions.md)).
- **Keyboard bindings** for development: WASD move, J light, L medium, I heavy, K parry, Space dodge, 1 / 2 / 3 Skills (X / B / Y). Debug keys: F1 hitboxes, F2 cycle the dummy's rank (Normal, Champion, Elite, Boss), F3 pause, F4 step one frame, F5 reset, F6 switch opponent (training dummy, the default, or Brigand), F7 put the leather armor on the player. On a Mac keyboard, hold **fn** with the F keys.
- **Brigand**: a Normal-rank enemy (F6) with a Club (light 7/3/12, medium 12/5/16, heavy 22/6/28, parry) and the dodge, driven by the AI (see Enemy AI in [combat.md](design/combat.md)). It stays defeated on KO; F5 brings it back.
- **Touch controls (development tool)**: on touch screens, an on-screen stick (centered where the thumb lands, left side) and the gamepad buttons (right side), plus Reset and Foe (switch opponent). They press the same input actions as the gamepad, so the game doesn't know the difference. For testing on a phone through the web build, best in landscape. Not a design change: the game is still designed for a gamepad. Code: `scripts/game/touch_controls.gd`.
- **Training dummy**: attacks toward the nearest fighter every 120 ticks with a slow, telegraphed strike, and refills its health on KO.
- **Placeholder visuals**: paper-doll sprites with placeholder art (see [art.md](design/art.md)), drawn by `scripts/game/character_painter.gd`. A colored ring under each fighter shows its team. Tints: orange = SF, dark = RF, red = hitstun, blue = blockstun, see-through = invulnerable, grey = defeated; yellow outline = attack in SF, red box = attack in AF, white = dodge i-frames, blue ring = parry AF.
