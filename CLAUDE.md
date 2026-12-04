# Kingdom Fighters

An **online Kingdom you build with your friends** (the pitch since 2026-12-02): everybody contributes in a different way, any number of friends can always do something together, and the game is **wide** (many subgames, each with some depth but **simple to learn**, like classic WoW next to retail; **horizontal progression**). Its combat subgame is an **action RPG** in **2D isometric** (like Diablo, steeper camera): the player names a **family of fighters**, each a blank shell at level 1 that peaks at level 30, and goes out from the castle solo or in co-op. Combat follows **lag-tolerant, WoW-like rules** ([docs/design/online-combat.md](docs/design/online-combat.md): the rules and the party netcode are built, numbers Proposed: in party play the owner decides, nothing rewinds).

## Project Status
The per-system history (what is built, when, which classes, tests and tools) is in [docs/status.md](docs/status.md), 80 KB. **Never read it whole**: `grep -n -i "<system>" docs/status.md | cut -c1-200`, then read that entry. New status goes there, not here.

The game today, in short:
- **Kit**: Combo (X), Unique (Y, the shield's Block when one is held), 3 Specials (LB / RB / LT, paid with **Mana** since 2026-12-03: hits and time refill it, Intelligence makes the bar bigger; only control Specials also have a short cooldown), 1 Super (RT, 1 to 3 bars), Dodge (B, two charges, no Stamina), Interact (A); one weapon slot (the Hammer, Axe, Flail and Club come with a shield attached: Y blocks, threat x2), no off hand, no dual wield. **Hits never interrupt**: only a full poise bar stuns, or a control Skill (Stun, Root, Slow, Knockback, Interrupt). Strong Skills have **cast times** (0.4 to 1.5 s, a cast bar, half walking speed, a lever on the Skill's tree, Dodge cancels, an Interrupt stops it); strong enemy attacks are **painted on the ground** before they land. No Ultimates, no gems or sockets (gear rolls attributes by rarity), no wave Arena, no Gemsmith.
- **Characters**: 10 archetypes, level 1 to 30, 7 stats, levels give stats only, fixed starting kits, Skills earned by Skill quests (Skill book; 12 Specials and 5 Supers per class) that level by use (1 to 20) and each have a tree (about 8 nodes; hand-designed ones, the Cleric's first, are 4 plain nodes and 3 capstones, pick one) paid from one budget of the four school stats, weapon moves at the Weapon Master, gear in 4 tiers with upgrade levels +1 to +12 at the Celestial Blacksmith; class armor comes in **cuts** (one per class play style, two stat lines, a set bonus at 2 and 4 pieces) and gear rolls **twelve attributes** (2026-12-04).
- **Modes**: the Kingdom courtyard (NPC stops, quests, guidance), six dungeons of 3 floors to level 30, the Deep (10 Depths), six Open World lands with field bosses and a god each, Survivor mode, Battles (sieges with the Kingdom's army), Duel Pit (at the tiltyard; the one 1 vs 1 door, Versus was removed 2026-12-03), Training Room, Tutorial; Online Kingdoms on the hosted server with co-op where the owner decides (each machine its own fighter, the host the monsters; rollback only for duels and as the `?kf_net=rollback` fallback).
- **Kingdom**: Renown, Kingdom level, treasury, bank, the castle (one place: the courtyard in six quarters around a square, with the great hall in the keep, goods, buildings ordered through a queue, the estate, the passive tree, sworn fighters, Trades: work yards anyone works by hand from level 1; every member builds, admins cancel and refund), the realm map (land taken in attack sieges pays gold, is upgraded and governed, and is defended against raids). All progression besides a character's is the Kingdom's.
- **Standing rules**: a player can go from level 1 to 30 with zero configuration, every new system is opt-in depth; a boss is never stunned or moved and has a signature mechanic and a model of its own; Legendaries and uniques drop only from bosses; pictures over text in menus; everything view-side (art, sound, light, impact) never touches the sim.
- **Browser first** (2026-12-02): the web build is the main platform, a small core plus content packs loaded on demand; new art and music go in a pack (skill `web-build`).
- Only write code for what the user has asked for.

## Commands
- Run the game: `godot --path .`
- After adding a new `class_name` script, re-import first: `godot --headless --path . --import`
- Export the web build: `godot --headless --path . --export-release "Web" build/web/index.html`. Pushes to `main` build and test it; it deploys to GitHub Pages from the **`live` branch** (with the server) (see [docs/tech.md](docs/tech.md)).
- Run tests: `tools/run_test.sh tests/test_x.gd` for the ones `python3 tools/tests_for_changes.py` names (`pre-merge-check`); log to a file and read the tail. The whole suite (`tools/run_tests.sh`, about 20 minutes) runs only at a release.
- Every other command (generators, charts, sims, shots, audio, server, deploy): [docs/commands.md](docs/commands.md), grep it for the tool.

## Code Layout
- `scripts/sim/`: the deterministic combat simulation, including the enemy AI (`enemy_ai.gd`). Plain `RefCounted` classes, **integer math only**, no nodes, no rendering, no `Input`. Never use floats or engine time in here.
- `scripts/game/`: everything engine-facing. Reads input (`input_bindings.gd`, `touch_controls.gd`, `gamepads.gd` for PlayStation layouts and menu stick steps, `scroll_support.gd` for finger-drag and right-stick scrolling), steps the sim once per physics tick (`training_room.gd`, `duel_pit.gd`), draws the state, and the menus (`main_menu.gd`, `training_menu.gd`, `characters_screen.gd`; the Info screen's Glossary text is `glossary.gd`). The tutorial (`tutorial.gd`, `tutorial_menu.gd`) plays lessons through `tutorial_runner.gd`, which checks each step's goal from the sim's events. Never changes sim state directly.
- `scripts/net/`: the party netcode where the owner decides (`owner_session.gd`, the `owner_*` calls of the games `dungeon_game.gd`, `survivor_game.gd`, `world_game.gd`, `battle_game.gd`, the facades `online_descent.gd` and the like, `owner_room_transport.gd`, the switch `party_net.gd`); the duel netcode: the rollback session, the match it drives, input packing (`party_session.gd` is the party fallback behind `?kf_net=rollback`); and Online mode's room (`world_link.gd`, `online_world.gd`, the hub transports). `scripts/sim/` stays free of networking; a new sim state variable must be copyable by `StateUtil` (ints, bools, Vector2i, resources, arrays of those).
- `data/`: tunable numbers as `.tres` resources. `data/weapons/<weapon>/` holds a weapon (`WeaponData`) and its moves (`ActionData`). `data/armor/<set>/` holds armor pieces (`ArmorData`). `data/specials/` holds Specials (`ActionData` with `is_special`) and their projectiles (`ProjectileData`). `data/supers/` holds Supers, the Ultimate and their buff (`BuffData`). Fighters, AI profiles (`data/ai/`), the dodge and `sim_config.tres` (which sets the default weapon, Fists) live alongside. `data/tutorial/` holds the tutorial's lessons (`LessonData`), in order in `course.tres`, and its fighters.
- `audio/`: `sfx.bank` (every sound effect, 16-bit samples, read by `SoundBank`) and `music/*.ogg`, both rendered by `tools/gen_audio.py` from the recipes in `tools/audio/` (`synth.py` and `synth32.py` voices, `sfx_lib.py` and `sfx32.py` sounds, `music_lib.py` tracks). `scripts/game/sound_*.gd` and the `GameSound` autoload play them (`SoundMap` data in `data/audio/sound_map.tres`). Sound is view-side: the sim only reports events.
- `art/`: sprite art, apart from gameplay data (base human parts, armor and weapon layers, `art/human/rig.tres`). Fighter and armor art comes from low-poly models (`tools/gen_lowpoly_art.py`, models in `tools/lowpoly/`), weapons included. `tools/art_shots.gd` renders screenshots of the art. The palette, element colors and title font are an `ArtStyle` resource (`art/style/kingdom.tres`): draw code takes its colors from it, never hard-coded. Each action's effect look (element, projectile, strike or area shape) is an `EffectLooks` resource (`art/style/effects.tres`, see [docs/design/art-style.md](docs/design/art-style.md#skill-effects)).
- `scripts/server/`: the dedicated server (headless Linux export, preset "Linux Server"): `WsServer`, `Gateway` (the Online rooms; the server plays `WorldLink`'s host), the entry `server_main.gd`. Phases 0 and 1, and phase 2 (email and password accounts made with an access invite, Kingdoms with admins and players and their own invite codes, recovery by key or mailed code: `account_book.gd`, `kingdom_book.gd`, `server_state.gd`, `passwords.gd`, saved by `save_store.gd`; the pages are `kingdoms_screen.gd`) of [docs/design/server.md](docs/design/server.md); Online mode uses the hosted server (`ServerEndpoint.DEFAULT_URL`, or `?kf_server=`) (always: the serverless PeerJS rooms were deleted 2026-12-03); a room lost to the connection is entered again by itself.
- `tests/`: headless tests for the sim and the controls. Add a test for every new combat rule.

## Design Docs
The full design lives in `docs/`. Read the relevant file before working on a system.

| File | Covers |
|---|---|
| [docs/design/overview.md](docs/design/overview.md) | Concept, pillars, setting, game loop, missions, death, multiplayer |
| [docs/design/combat.md](docs/design/combat.md) | Action model, Block, stuns (poise or control only, no per-action hitstun), poise, cancels, dodge, resources, damage, scaling (the retired Stamina rule is in the archive) |
| [docs/design/survivors.md](docs/design/survivors.md) | **Survivor mode** (built 2026-11-01, numbers Proposed): the Survive door's run, auto combat, hordes, soul shards, run-level cards, rewards; the wave Arena retired |
| [docs/design/archive/](docs/design/archive/README.md) | **Archive**: retired designs kept for history (parry and dual wield, the combat rework, Ultimates, gems and sockets, the wave Arena); never build from them |
| [docs/design/the-deep.md](docs/design/the-deep.md) | **The Deep** (built 2026-11-11, numbers Proposed): ten Depths of boss floors at level 30 + Depth, the sand clock, pay, Online |
| [docs/design/battles.md](docs/design/battles.md) | **Battles, step 1** (built 2026-11-12, numbers Proposed): the Marshal, the Kingdom's army, sieges on three lanes, orders, spoils and losses; solo or Online lanes (up to 3 players) |
| [docs/design/castle.md](docs/design/castle.md) | **The castle, step 1** (built 2026-11-12, numbers Proposed): the great hall (the throne room, since 2026-11-14 part of the courtyard) and its stations, Food / Timber / Stone, eight buildings, sworn fighters; what is not built |
| [docs/design/castle-management.md](docs/design/castle-management.md) | **Castle management and the passive tree** (built 2026-11-14, numbers Proposed): timed orders and a queue, the estate (six plots, eight outbuildings, opened by Keep level), the Kingdom's passive tree (the Great Tree, 27 passives, 5 points a Kingdom level, never more power; courtyard levels and Ages removed 2026-12-03); skill `create-castle-building` |
| [docs/design/trades.md](docs/design/trades.md) | **Trades** (decided 2026-12-03, steps 1 to 3 built, numbers Proposed): hands-on non-combat jobs in the castle with a timer fallback (Field hand, Builder, Cook with feasts, Angler, Merchant, Armourer with siege kits), family trade levels, work pays goods, build time and Renown, never power; skill `create-trade` |
| [docs/design/realm.md](docs/design/realm.md) | **The realm map, steps 1 and 2** (built 2026-11-14, numbers Proposed): one map per Kingdom, 36 territories taken from the races in attack sieges, gold per hour from held land, the map table; upgrades, governors, Hold and raids by the races; what is not built |
| [docs/design/kingdom.md](docs/design/kingdom.md) | **Kingdom foundation** (built 2026-11-11, numbers Proposed): Renown, the Kingdom's level and jewel rewards, the treasury and its ledger, the Treasury page; device and Online server |
| [docs/design/guidance.md](docs/design/guidance.md) | **Guidance** (built 2026-11-02, numbers Proposed): guide arrow, one line tips, button legend, plain sentence on cards, "?" help, the run's lesson, the Hints switch |
| [docs/design/online-combat.md](docs/design/online-combat.md) | **Combat for online play** (rules built 2026-12-02, party netcode built 2026-12-03, numbers Proposed): no flinch on players, stops only from control Skills and the poise bar, cast times and painted enemy attacks, the owner decides in party play (no rollback; mode table, costs, the switch), build steps |
| [docs/design/roles-and-stats.md](docs/design/roles-and-stats.md) | **Roles, stats and Skills** (decided 2026-11-26, not built; wins over the stat, combat and Skill docs): Precision, four schools, no Stamina (Mana came back 2026-12-03), Block on the Unique button, three Skills, roles like WoW, hybrid signatures, 12 Skills per class that grow with use; wars parked |
| [docs/design/class-identity.md](docs/design/class-identity.md) | **Class identity and the Skill chart** (built 2026-10-31, numbers Proposed) |
| [docs/design/skill-rework.md](docs/design/skill-rework.md) | **Skill rework 2** (2026-11-03): Skill quests, the Skill book, controls; the Ultimate and Super-modifier parts are superseded |
| [docs/design/skill-quests.md](docs/design/skill-quests.md) | **Skill quests v3**: quests that make sense for each Skill |
| [docs/design/combat-options.md](docs/design/combat-options.md) | **Combat options** (built 2026-11-01): the account setting that automates attack kinds |
| [docs/design/boss-uniques.md](docs/design/boss-uniques.md) | **Boss Uniques** (proposal, 2026-11-05) |
| [docs/design/weapon-customization.md](docs/design/weapon-customization.md) | **Weapon customization** (built 2026-11-03, numbers Proposed) |
| [docs/design/first-hour.md](docs/design/first-hour.md) | **The first hour** (built 2026-11-02): what a new player sees and does |
| [docs/design/menu-ui.md](docs/design/menu-ui.md) | **Menu UI** (2026-11-01, Proposed) |
| [docs/design/online-slim.md](docs/design/online-slim.md) | **Slim Online** (2026-11-01, Proposed): where the cost of monsters really is |
| [docs/design/netcode-probe.md](docs/design/netcode-probe.md) | **Netcode probe**: PartySession (rollback) and OwnerSession (the owner decides) |
| [docs/design/open-world.md](docs/design/open-world.md) | **Open World** (proposal, 2026-11-05): lands, field bosses, gods |
| [goblin-lands](docs/design/goblin-lands.md), [orc-lands](docs/design/orc-lands.md), [troll-lands](docs/design/troll-lands.md), [barrowfields](docs/design/barrowfields.md), [ember-marches](docs/design/ember-marches.md), [dragonkin-lands](docs/design/dragonkin-lands.md) | **The six Open World lands**, one doc each: zone, camps, field bosses, god |
| [docs/design/controls.md](docs/design/controls.md) | Button layout, two-button input rule |
| [docs/design/skills.md](docs/design/skills.md) | Skills: Specials, Supers, mentoring, the preset classes' Skill lists (Ultimates and the offer raffle are in the archive) |
| [docs/design/quests.md](docs/design/quests.md) | **Quests** (built 2026-10-28, rewards Proposed): the ordered chain from the tutorial to level 30 and maxed out gear, side quests, progress, rewards, tracker and log |
| [docs/design/skill-upgrades.md](docs/design/skill-upgrades.md) | **Skill trees** (built 2026-12-02): Skills level by use, one tree of about 8 nodes each; the old 3-tier upgrades are in the archive |
| [docs/design/skill-purposes.md](docs/design/skill-purposes.md) | **Skill purposes** (decided 2026-10-26, tagged by `tools/skill_purposes.py`): each Skill's one primary job (combo starter / extender / finisher, reversal for Specials, mobility, control, crowd clear, ...) |
| [docs/design/skill-design-guide.md](docs/design/skill-design-guide.md) | **Skill design guide**: the Skill star chart (8 axes, plus Poise for Specials), budgets, recording each Skill's chart values |
| [docs/design/weapon-attack-design.md](docs/design/weapon-attack-design.md) | **Weapon attack design**: what light, medium and heavy are for, the weapon attack star chart (8 axes), budgets per button, one hit per target |
| [docs/design/equipment-and-loot.md](docs/design/equipment-and-loot.md) | Weapons, armor, tiers, **cuts and set bonuses**, rarities, the twelve attributes, upgrade levels (history in the archive) |
| [docs/design/progression.md](docs/design/progression.md) | Stats, leveling, family |
| [docs/design/soft-classes/](docs/design/soft-classes/README.md) | **Soft class system (partly built; roles-and-stats.md wins)**: stats, defenses from armor types, weapon types (Melee, Ranged, Magic, Holy), weapon families, archetypes, Skill stat requirements |
| [docs/design/dungeons.md](docs/design/dungeons.md) | **Dungeons**: the map generator (seeded, 4 levels per theme, rooms, chests; no doors), data format, previews |
| [docs/design/experience.md](docs/design/experience.md) | **Experience** (baselines, tweakable): dungeon level vs monster level, XP per kill, the party split, the end chest's XP, the level curve |
| [docs/design/arena.md](docs/design/arena.md) | **The Duel Pit** (now at the tiltyard); the wave Arena note is in the archive |
| [docs/design/loot-drops.md](docs/design/loot-drops.md) | **Loot drops** (baselines, tweakable): end chest rolls, tier and rarity odds, gold, potions, Survivor's and Battles' own bonus |
| [docs/design/bosses.md](docs/design/bosses.md) | **Bosses**: slow, telegraphed, heavy hitting; the boss kit (phases, summons, Ward, bombs), the Crypt's three goblin bosses |
| [docs/design/races.md](docs/design/races.md) | **Races and unit types**: the 8-stat race star chart, the flexible budget, passives, Grunts, Champions, Elites, Fighters, Bosses |
| [docs/design/tutorial.md](docs/design/tutorial.md) | The Tutorial: lessons, goals, Show me demos |
| [docs/design/online.md](docs/design/online.md) | Online play: the owner decides (parties), rollback (the Duel Pit's; Online Versus removed 2026-12-03), rooms, direct links, WebRTC |
| [docs/design/server.md](docs/design/server.md) | **Server-hosted Kingdoms** (decided 2026-10-25, phases 0, 1 and 2 built): dedicated headless Godot server running the same sim, accounts (email and password, access invites for alpha testers), Kingdoms with admins and players, phases, load results |
| [docs/design/audio.md](docs/design/audio.md) | **Audio**: 8-bit sound effects and music, which sound each action makes, the tracks, Settings, the tools |
| [docs/design/art.md](docs/design/art.md) | Camera, art style, sprite structure |
| [docs/design/item-icons.md](docs/design/item-icons.md) | **Item icons**: one icon per item rendered from the models, framed in-game (rarity, tier, +level, gems), menus as tiles; the 4 stages |
| [docs/design/art-style.md](docs/design/art-style.md) | **Art style guide** (Elden Ring x Cult of the Lamb): palette, element colors, archetype looks, UI |
| [docs/tech.md](docs/tech.md) | Engine and technical foundations |
| [docs/decisions.md](docs/decisions.md) | Open questions and ideas for later; the dated decisions log is in `docs/decisions/<year>-<month>.md` (grep, never read whole) |
| [docs/status.md](docs/status.md) | **Project status**: what is built, per system (grep, never read whole) |
| [docs/commands.md](docs/commands.md) | Every tool and generator command |
| [docs/dependency-map.md](docs/dependency-map.md) | **Dependency map** (2026-10-31): for every system, what else must change when it changes (tutorial, Glossary, AI, tests, icons, sounds, saves, Online, docs, generators); quick lookup, generator table, change-type checklists. Reviewed after every release |
| [docs/todo.md](docs/todo.md) | **To do list**: things not built yet, by system (gems, loot, ...), each with a status (ready, blocked, ask, on request) and what it is waiting for |
| [docs/content/](docs/content/) | Making content: data reference, balance guidelines, workflow |

## Claude Skills
The skills in `.claude/skills/` are listed with their descriptions in every session; use that list, do not list the folder. The rules:
- **`skill-scout` at the start and close of every thread** (Ricardo, 2026-11-07): at the start pick at most 3 related skills and follow them; at the close create or fix skills the work made stale.
- **New content** uses its `create-*` skill plus **`add-anything`** (the checklist: icon, sound, look, text, Glossary, Online and saves, tests, docs). They share [docs/content/workflow.md](docs/content/workflow.md): propose numbers first when they design new frame data, then build, open a PR and merge it.
- **Art** starts from `art-bible`, **sound** from `sound-bible`, **menus** from `create-ui` and `controller-menus`, **hits** from `impact-pass`. Reviews (`art-review`, `sound-review`, `gameplay-review`) report ranked findings and wait for the green light.
- **Token budget** (Ricardo, 2026-11-12, [docs/content/token-budget.md](docs/content/token-budget.md)): small jobs start on Sonnet with no children, Fable only leads large jobs (`fable-orchestrator`: at most 4 children, Haiku for chores, Sonnet for everything else, no Opus children since 2026-11-12); read big docs by grep and section, never whole; one contact sheet per task; targeted tests; output to a log, read the tail.
- **The skills list page** (https://claude.ai/artifact/NYpJB31iYHtriiyNtQkWVU): a thread that edits a skill runs `python3 tools/gen_skills_page.py` and commits `docs/content/skills-list.html`; the artifact is republished at a release (`deploy-new-development`), not by each thread.

## Core Rules (always apply)
- **Everything except movement is an Action** with startup, active and recovery frames; a cast time is an Action's startup. Any new mechanic must follow this.
- **Engine: Godot 4 with GDScript.** Simulation runs at a **fixed 60 ticks per second**. The **combat sim is deterministic** and separate from rendering (duels and the rollback fallback replay it; solo, tests and the sim's rules stay deterministic and integer).
- **Data-driven**: weapons, Skills, enemies, etc. are data, not code. **Every tunable number is a variable**, never hard-coded.
- **Art stays separate from gameplay code** (art styles may be switchable later).
- **Three first-class input methods: gamepad, keyboard and touch.** Every action works on all three. Docs use Xbox notation. **8 directions**, no lock-on (only a short-range proximity lock on attacks and Skills, at the light attack's range, toward the opponent nearest the held direction).
- **PvP is planned.** Combat code must stay symmetric: any fighter can fight any fighter, and same rules for every fighter, only the data differs. No player-only shortcuts in the sim.

## Conventions
- **Frame notation**: **SF** = startup, **AF** = active, **RF** = recovery frames. Written `SF / AF / RF`, e.g. `2 / 10 / 4`.
- **Contact** = hit or block. **Whiff** = connected with nothing.
- **Naming**: **Skills** = Specials and Supers (Ultimates were retired into 2-bar Supers, 2026-11-03). **Special** (3: LB / RB / LT on the gamepad; a Mana cost each), **Super** (1 slot: RT; 1 to 3 bars of the **SG**, the Super gauge). Combo is X and Unique Y, A is Interact, B Dodge.
- Numbers in the docs are examples unless stated otherwise.
- Items marked **Proposed** are Claude's suggestions, not confirmed by the user.

## Keeping the Docs Up to Date
- When the user decides something, update the relevant design doc **and** append a dated entry to this month's decisions log (`cat >> docs/decisions/$(date +%Y-%m).md`, never read the file to do it), and update the system's entry in [docs/status.md](docs/status.md).
- **Anything designed but left unbuilt goes in [docs/todo.md](docs/todo.md)** (under its system, dated, linked to its design, with its status and what it is waiting for); tick or delete the line when it is built. **Every thread runs the `todo-on-close` skill before it closes** (`.claude/skills/todo-on-close/`): it updates the list and re-checks which entries are ready now. The coordinator uses `todo-ready` to tell the user what is ready, start it and ask about the rest. When the user asks what to work on next, the coordinator uses `next-steps` (`.claude/skills/next-steps/`): it surveys the whole project, beyond the list, and suggests 3 to 5 ranked things, ending with a question.
- New open questions go in [docs/decisions.md](docs/decisions.md). Parked ideas go under "Later" there.
- If a change affects the short summary or the Core Rules above, update this file too, and keep it under 30 KB.
