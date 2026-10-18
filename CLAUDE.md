# Kingdom Fighters

An **action RPG** with a **roguelike** layer. The player names a **family of fighters** (like the Belmonts); each starts as a blank shell at level 1 and grows to their peak at level 30. **Souls-like combat with fighting-game frame data**, in **2D isometric** (like Diablo, steeper camera). Missions start from the player's castle, solo or in co-op.

## Project Status
- The core design is done. The game opens on a **main menu**: **Tutorial** (30 interactive lessons covering every combat mechanic: each step names the player's own buttons, moves on once done, and **Show me** plays a demo; see [docs/design/tutorial.md](docs/design/tutorial.md)), **Training Room**, **Versus** (1 vs 1 in rounds, first to 2 round wins by default, Super gauge carried between rounds: each controller picks a side, then a preset and its gamepad controls; empty sides are played by the AI) and **Online Versus** (web build only: an invite-based room, host is P1 and guest P2, peer to peer over WebRTC with rollback netcode, see [docs/design/online.md](docs/design/online.md)), **Characters** (3 slots; a new character levels from 1 to 30 one level at a time, spending stat points and picking 1 of 3 Skills at each unlock, offers drawn as a raffle: a ticket per point in each Skill's required stats, minus 2 per point short, up to 9 points short, `skill_offers.gd`; a Skill learned early stays locked until its requirements are met; with rerolls, each shown with a description and star chart; weapons (requirements enforced), armor (4 tiers, Light to Fortified) and each weapon set's Skills picked at level 30 and with Edit gear; each archetype's pool holds 40 Specials, 24 Supers and 12 Ultimates counting the Neutral body Skills, with early Skills and capstones at 90 points, see [docs/design/skills.md](docs/design/skills.md#skill-pools-decided-2026-10-18); saved characters are playable in the Training Room's Presets tab, Versus and Online Versus (sent as text, `CharacterSheet.to_code`), see [docs/design/progression.md](docs/design/progression.md#characters-screen-built-2026-10-16)), **Settings** (controls: keyboard, and the Arcade (default), Soulslike or Custom gamepad preset) and **Info** (two tabs: **What is Kingdom Fighters?**, a pitch and a description of the game, and the **Glossary**, the mechanics in plain words, with numbers read from the game data: `scripts/game/glossary.gd`). A first **combat prototype** exists in the **Training Room** (with a training menu on Esc, including a Presets tab with a ready-made level 30 preset for **each of the 10 archetypes** (the **Barbarian** is the starting loadout), each with its weapon families, armor set, both weapon sets and every Skill learned on the way, and a Character tab to change the player's level, stats, weapons, armor, Specials, Supers and Ultimate; each weapon set carries its own Skills): one fighter (Fists: light, medium, heavy, parry, dodge; Specials: Fireball, Lightning Dash, Dragon Punch; Supers: Super Fireball, Barrage; Ultimate: Rage Grab; more content to pick in the Character tab: Club, Spear and Round Shield (dual wielding and shield block), the Iron Helm, Ground Slam, Whirlwind, Thunder God, and the presets' War Hammer, Greatmaul, Wand, Catalyst and their Skills) against an AI-controlled Brigand or a training dummy.
- **Weapon types** (part of the soft class system, partly built): a weapon has one or more types (Melee, Ranged, Magic, Holy), one stat scaling (whatever its types) and a weight. Specials, Supers and Ultimates are Melee, Magic, Holy, Ranged or Neutral; weapons have a base damage that attacks and Melee or Ranged Skills deal a percent of, spells have their own; attacks and typed Skills scale with the character's **Power** (both hands' scalings, stat-weighted, whatever their types), a typed Skill needs a weapon of its type in hand, two-handed weapons get +20% scaling, a Neutral Skill has its own scaling (two type Specials each, e.g. Lunge, Arcane Orb, Heal, Pinning Shot). Skills have stat requirements (shown, not enforced yet).
- **Status effects** (crowd control, built): an action's `hit_status` puts Slow, Root or damage over time (Burning, Poisoned, Bleeding) on whoever it hits, data in `data/statuses/`; root immunity after a root, shorter on higher ranks. Stun is still to come. **Neutral body Skills** (12 Specials, 9 Supers, 6 Ultimates: punches, kicks, shouts, ki) need no weapon and no stats and always weigh 1 in level-up offers (`StatRules.free_skill_weight`), so early offers are never empty; they bring Winded and Dazed, and kicking-leg, hop and crouch animations.
- **Stats and levels**: fighters have a level (1 to 30, `StatRules.max_level`) and 7 stats (Strength, Intelligence, Precision, Spirit, Dexterity, Endurance, Carry Weight; 0 by default), with diminishing returns; every number is in `StatRules`. Armor has types: Plate (needs Strength, gives defense), Arcane (needs Intelligence, gives a Barrier), Duelist (needs Precision, gives Glancing Blows: a share of hit damage becomes Staggered damage, taken 10% a second, at least 10, and reduced by dealing damage), Vestments (needs Spirit, gives Health and Health regeneration) and 6 hybrids that need both stats and give both defenses; the leather set is untyped. Fighters are drawn as paper-doll sprites (4 parts with armor layered on top) using placeholder art.
- Only write code for what the user has asked for.

## Commands
- Run the game: `godot --path .`
- Run the tests: every `tests/test_*.gd`, e.g. `for t in tests/test_*.gd; do godot --headless --path . --script res://$t; done` (test_combat_sim, test_skill_pools, test_input_bindings, test_rollback, test_tutorial, test_glossary, test_effect_looks, test_characters, plus one per archetype preset: test_fencer, test_cleric, ...)
- Regenerate the archetypes' Skill pools from `tools/skill_pools/<archetype>.py` (then rerun the chart script): `python3 tools/gen_skill_pools.py`. Every pool Skill is listed in [docs/content/skill-pools.md](docs/content/skill-pools.md).
- Check fight length and Super gauge balance (AI vs AI Versus rounds with the presets): `godot --headless --path . --script res://tools/balance_sim.gd -- 40`. Targets and knobs: [docs/content/balance.md](docs/content/balance.md#fight-length-and-the-super-gauge).
- Score every Skill on the star chart and rewrite [docs/content/skill-charts.md](docs/content/skill-charts.md): `python3 tools/skill_chart.py`.
- After adding a new `class_name` script, re-import first: `godot --headless --path . --import`
- Export the web build: `godot --headless --path . --export-release "Web" build/web/index.html`. Pushes to `main` deploy it to GitHub Pages (see [docs/tech.md](docs/tech.md)).

## Code Layout
- `scripts/sim/`: the deterministic combat simulation, including the enemy AI (`enemy_ai.gd`). Plain `RefCounted` classes, **integer math only**, no nodes, no rendering, no `Input`. Never use floats or engine time in here.
- `scripts/game/`: everything engine-facing. Reads input (`input_bindings.gd`, `touch_controls.gd`, `gamepads.gd` for PlayStation layouts and menu stick steps, `scroll_support.gd` for finger-drag and right-stick scrolling), steps the sim once per physics tick (`training_room.gd`, `versus.gd`), draws the state, and the menus (`main_menu.gd`, `training_menu.gd`, `versus_select.gd`, `characters_screen.gd`; the Info screen's Glossary text is `glossary.gd`). The tutorial (`tutorial.gd`, `tutorial_menu.gd`) plays lessons through `tutorial_runner.gd`, which checks each step's goal from the sim's events. Never changes sim state directly.
- `scripts/net/`: online Versus netcode: the rollback session, the match it drives, input packing and the PeerJS transport. `scripts/sim/` stays free of networking; a new sim state variable must be copyable by `StateUtil` (ints, bools, Vector2i, resources, arrays of those).
- `data/`: tunable numbers as `.tres` resources. `data/weapons/<weapon>/` holds a weapon (`WeaponData`) and its moves (`ActionData`). `data/armor/<set>/` holds armor pieces (`ArmorData`). `data/specials/` holds Specials (`ActionData` with `is_special`) and their projectiles (`ProjectileData`). `data/supers/` holds Supers, the Ultimate and their buff (`BuffData`). Fighters, AI profiles (`data/ai/`), the dodge and `sim_config.tres` (which sets the default weapon, Fists) live alongside. `data/tutorial/` holds the tutorial's lessons (`LessonData`), in order in `course.tres`, and its fighters.
- `art/`: sprite art, apart from gameplay data (base human parts, armor and weapon layers, `art/human/rig.tres`). Placeholder art comes from `tools/gen_placeholder_art.py`. The palette, damage type colors and title font are an `ArtStyle` resource (`art/style/kingdom.tres`): draw code takes its colors from it, never hard-coded. Each action's effect look (damage type, projectile, strike or area shape) is an `EffectLooks` resource (`art/style/effects.tres`, see [docs/design/art-style.md](docs/design/art-style.md#skill-effects)).
- `tests/`: headless tests for the sim and the controls. Add a test for every new combat rule.

## Design Docs
The full design lives in `docs/`. Read the relevant file before working on a system.

| File | Covers |
|---|---|
| [docs/design/overview.md](docs/design/overview.md) | Concept, pillars, setting, game loop, missions, death and difficulty, multiplayer |
| [docs/design/combat.md](docs/design/combat.md) | Action model, parry/block, hitstun, poise, cancels, dodge, resources, damage, scaling |
| [docs/design/controls.md](docs/design/controls.md) | Button layout, two-button input rule |
| [docs/design/skills.md](docs/design/skills.md) | Skills: Specials, Supers, Ultimates, roguelike offers, mentoring |
| [docs/design/skill-design-guide.md](docs/design/skill-design-guide.md) | **Skill design guide**: the Skill star chart (8 axes, plus Poise for Specials), budgets, recording each Skill's chart values |
| [docs/design/equipment-and-loot.md](docs/design/equipment-and-loot.md) | Weapons, armor, items, rarities, gems and crafting |
| [docs/design/progression.md](docs/design/progression.md) | Stats, leveling, family |
| [docs/design/soft-classes/](docs/design/soft-classes/README.md) | **Soft class system (partly built)**: 4 combat stats + secondary stats, diminishing returns, defenses from armor types, weapon types (Melee, Ranged, Magic, Holy), one scaling per weapon feeding Power, weapon families, archetypes, Skill stat requirements |
| [docs/design/tutorial.md](docs/design/tutorial.md) | The Tutorial: lessons, goals, Show me demos |
| [docs/design/online.md](docs/design/online.md) | Online Versus: rooms, WebRTC and PeerJS, rollback netcode, desync check |
| [docs/design/art.md](docs/design/art.md) | Camera, art style, sprite structure |
| [docs/design/art-style.md](docs/design/art-style.md) | **Art style guide** (Elden Ring x Cult of the Lamb): palette, damage type colors, archetype looks, UI |
| [docs/tech.md](docs/tech.md) | Engine and technical foundations |
| [docs/decisions.md](docs/decisions.md) | Open questions, ideas for later, dated decisions log |
| [docs/content/](docs/content/) | Making content: data reference, balance guidelines, workflow |

## Claude Skills for Content
To add game content, use the project's Claude skills in `.claude/skills/`: one per weapon family (**create-bow**, **create-axe**, **create-staff**, ... 24 in all, sharing [docs/content/weapon-classes.md](docs/content/weapon-classes.md)), **create-skill** (charts any new Skill on the star chart of the [Skill design guide](docs/design/skill-design-guide.md), records it in [docs/content/skill-charts.md](docs/content/skill-charts.md), then builds it with) **create-special**, **create-super** and **create-ultimate** (built from an archetype, sharing [docs/content/skill-archetypes.md](docs/content/skill-archetypes.md)) and **create-armor**. They share [docs/content/workflow.md](docs/content/workflow.md): propose the numbers first (and wait for the user's OK when they design new frame data), then build the data, art, Training Room loadout entry, tests and docs, open a PR and merge it once checks pass (the user asked for continuous development; merging deploys).

## Core Rules (always apply)
- **Everything except movement is an Action** with startup, active and recovery frames. Any new mechanic must follow this.
- **Engine: Godot 4 with GDScript.** Simulation runs at a **fixed 60 ticks per second**. The **combat sim is deterministic** and separate from rendering (rollback-ready).
- **Data-driven**: weapons, Skills, enemies, etc. are data, not code. **Every tunable number is a variable**, never hard-coded.
- **Art stays separate from gameplay code** (art styles may be switchable later).
- **Three first-class input methods: gamepad, keyboard and touch.** Every action works on all three. Docs use Xbox notation. **8 directions**, no lock-on (only a short-range proximity lock on attacks and Skills, at the light attack's range, toward the opponent nearest the held direction).
- **PvP is planned.** Combat code must stay symmetric: any fighter can fight any fighter, and players count as Normal-rank enemies. No player-only shortcuts in the sim.

## Conventions
- **Frame notation**: **SF** = startup, **AF** = active, **RF** = recovery frames. Written `SF / AF / RF`, e.g. `2 / 10 / 4`.
- **Contact** = hit or block. **Whiff** = connected with nothing.
- **Naming**: **Skills** = Specials, Supers and Ultimates. **Special** (3 per weapon set: RB / RT / LB on the Arcade gamepad preset, X / B / Y on Soulslike; Mana), **Super** (1 bar), **Ultimate** (3 bars), both on the **Super gauge**.
- Numbers in the docs are examples unless stated otherwise.
- Items marked **Proposed** are Claude's suggestions, not confirmed by the user.

## Keeping the Docs Up to Date
- When the user decides something, update the relevant design doc **and** add a dated entry to the Decisions Log in [docs/decisions.md](docs/decisions.md).
- New open questions go in [docs/decisions.md](docs/decisions.md). Parked ideas go under "Later" there.
- If a change affects the summary or the Core Rules above, update this file too.
