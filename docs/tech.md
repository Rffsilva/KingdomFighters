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
- `.github/workflows/deploy-web.yml` runs on every push to `main` (or by hand from the Actions tab). It installs Godot, runs the sim tests, exports the `Web` preset (`export_presets.cfg`) and publishes it. If a test fails, nothing is deployed.
- The web build is **single-threaded** (no thread support), so it doesn't need special server headers that GitHub Pages can't send. It uses the GL Compatibility renderer (WebGL 2).
- Gamepads work through the browser's Gamepad API. Most browsers only report a gamepad after one of its buttons is pressed while the page is open.
- `scripts/game/gamepads.gd` (the `GamepadSupport` autoload) fills the gaps:
  - **PlayStation pads** (DualShock 4, DualSense) that a browser reports without the standard mapping get a layout by OS, so Cross = A, Circle = B, Square = X, Triangle = Y. On Windows and macOS such pads report the D-pad as one hat axis, read from the browser and turned into D-pad presses.
  - **Button names follow the pad**: with a PlayStation pad, the controls, HUD and menu hints say Cross, Circle, Square, Triangle, L1, R1, L2, R2 and Options.
  - **Menus step once per stick push** (repeating while held), instead of Godot's step on every stick movement.
  - Settings (and the training menu's Controls tab) lists each connected gamepad, its id and whether its layout is standard, known, unknown or set up here.
  - **Set up gamepad** (web only, `scripts/game/gamepad_setup.gd`): for a pad whose buttons still land wrong, the game asks for each button, the D-pad and the sticks in turn, reading the browser's raw report, and saves the learned layout for that pad to `user://gamepads.cfg`. It replaces any other layout for that pad; **Forget gamepad setup** goes back to the built-in one.
- Build locally: `godot --headless --path . --export-release "Web" build/web/index.html` (needs the web export templates). Serve `build/web/` with any static server to test it.

## Prototype-Only Choices
These exist to make the prototype playable. They are not design decisions yet (see Open Questions in [decisions.md](decisions.md)).
- **The main menu** (`scenes/main_menu.tscn`, `scripts/game/main_menu.gd`) is the scene the game starts in: **Training Room**, **Versus** and **Settings**. Settings holds the controls (the same page as the training menu's Controls tab, `scripts/game/controls_page.gd`) and a Back button.
- **Versus** (`scenes/versus.tscn`, `scripts/game/versus.gd`): a 1 vs 1 match.
  - **Side select**: every controller (the keyboard with touch, and each gamepad) moves left to **P1** or right to **P2**. Sides nobody takes are played by the AI (`data/ai/versus.tres`: the Brigand's habits, an aggro range wider than the arena, and it parries or dodges projectiles it sees coming). The controller that picked Versus in the main menu is the **main controller** and starts on P1. The main controller also sets the **match length** (up / down, or click it): first to **1, 2, 3 or 5** round wins, **2** by default (a best of 3).
  - **Character select**: each side picks one of the presets (the training catalog's presets). Each player picks with their own controller; the main controller then also picks for the AI sides. **Left / right picks the weapon set the side starts every round with** (set 1 or set 2); a gamepad player switches their gamepad controls with LB / RB. Back takes back a pick; the main controller backs out to side select.
  - **The fight**: played in **rounds**. Both sides start from the base player (`data/fighters/player.tres`) dressed in their preset, and stay down on KO. A KO wins the round (a double KO is a draw, won by nobody); the next round starts with full health and positions reset, but **each side's Super gauge carries over** (it starts empty in round 1). The HUD shows the round number and a pip per round win needed. The first side to the round wins takes the match, then the end-of-match menu: Rematch, Character select, Main menu. Esc, the gamepad's Menu button or the touch Menu button pauses.
  - Each side reads only its own controller (`controller` in `input_bindings.gd`); touch plays with the keyboard. The pure select logic is `scripts/game/versus_setup.gd` (tested in `tests/test_input_bindings.gd`); the screens are `scripts/game/versus_select.gd`. Menus steer with the arrows or move keys, the D-pad or the stick, Enter / A to confirm and Esc / B to go back; mouse and touch can click everything.
- **Online Versus** (`scenes/online_versus.tscn`, `scripts/game/online_versus.gd`): a 1 vs 1 match against a friend in an invite-based room, with rollback netcode (`scripts/net/`), web build only. See [design/online.md](design/online.md).
- **The Training Room** (`scenes/training_room.tscn`, `scripts/game/training_room.gd`): the player against a dummy. **Esc or the gamepad's Menu button opens the training menu** (`scripts/game/training_menu.gd`) and pauses the game; its **Main menu** button goes back to the main menu. On a gamepad, LB / RB switch tabs and B closes it. Four tabs:
  - **Training tab**: dummy type (**Standing**, **Attacks every 2 s** for defense practice, **Full AI** = the Brigand), dummy rank (Normal, Champion, Elite, Boss), Stamina and Mana (**Normal** or **Infinite**), Super gauge (**Full at start**, the default, **Empty at start**, or **Infinite**: full or empty applies to both fighters at every reset, infinite only to the player), show hitboxes, frame by frame (the game only advances on "Step one frame"), reset positions.
  - **Presets tab**: ready-made characters (`presets` in `data/training_catalog.tres`, files in `data/presets/`: one level 30 character per archetype, Barbarian first, then Wizard, Fencer, Cleric, Gladiator, Crusader, Druid, Assassin, Scholar and Monk; Versus lists them in five columns (without the "Also learned" line) and Online Versus in two). Each shows its level, stats, totals (Health, Mana, Stamina, defense or Barrier), armor, weight / capacity and the Skills it learned but doesn't equip ("Also learned"). Loading one puts its level, stats, weapons, armor and Skills of both weapon sets on the player and resets. The Training Room starts as the first preset, the Barbarian.
  - **Character tab**: the player's level (1, 5, 10, ... 60) and 7 stats (in steps of 5), the player's main-hand and off-hand weapons (empty main and off hand = Fists) for weapon set 1 and set 2 (switched with RT + LT), armor (helm, gloves, chest, pants), Specials (X, B, Y), Supers (1, 2) and Ultimate for each weapon set (a set 2 slot left on "Same as set 1" keeps set 1's Skill), chosen from everything in `data/training_catalog.tres`. Weapons show their types, Skills their type and stat requirements, armor its type and requirement; the Skills bar marks Skills the weapons in hand can't use. Starts from the Barbarian preset; any change resets the round. New content is added to the catalog by the content skills.
  - **Controls tab**: rebind every action for keyboard and gamepad (see [controls.md](design/controls.md)).
- **Controls** (`scripts/game/input_bindings.gd`): rebindable bindings of one or two inputs per action, for keyboard and gamepad, saved to `user://bindings.cfg`. The gamepad uses a preset (Arcade, Soulslike or Custom, see [controls.md](design/controls.md)); only Custom is rebound. In Versus each side's gamepad preset is picked on the character select (`controls` in `versus_setup.gd`). Touch reports straight to it. Training actions are bindable too: Reset positions (Backspace / View) and Step one frame (period).
- **Supers and the Ultimate**: Super Fireball, Barrage and Rage Grab (see [skills.md](design/skills.md)). The HUD shows the Super gauge (3 segments), the Supers and Ultimate with their inputs and bar cost, and a timer and red aura while Enraged.
- **Brigand**: a Normal-rank enemy (the Full AI dummy) with a Club (light 7/3/12, medium 12/5/16, heavy 22/6/28, parry) and the dodge, driven by the AI (see Enemy AI in [combat.md](design/combat.md)). It stays defeated on KO; Reset brings it back.
- **Touch controls** (`scripts/game/touch_controls.gd`): shown on touch screens. See [controls.md](design/controls.md).
- **Training dummy**: stands still, or (Attacks every 2 s) attacks toward the nearest fighter every 120 ticks with a slow, telegraphed strike, and refills its health on KO.
- **Placeholder visuals**: paper-doll sprites with placeholder art (see [art.md](design/art.md)), drawn by `scripts/game/character_painter.gd`. A colored ring under each fighter shows its team. Tints: orange = SF, dark = RF, red = hitstun, blue = blockstun, see-through = invulnerable, grey = defeated; yellow outline = attack in SF, red box = attack in AF, white = dodge i-frames, blue ring = parry AF.
- **Skills bar** (2026-10-14): along the bottom edge of the 1280×720 view, a slot per Special, Super and the Ultimate of the weapon set in hand (`scripts/game/skill_slots.gd`, drawn by `arena_view.gd`), each with its keyboard / gamepad input and cost. Lit when usable now, dimmed with the cost in red when Mana, Stamina or the Super gauge is short (the strip under it shows how much of the cost is held), struck out ("needs Magic") when the weapons in hand can't use it. Centered in the Training Room (clear of the touch stick and buttons), at each side's edge in Versus. In portrait the view sits above the touch panel, so it never overlaps.
