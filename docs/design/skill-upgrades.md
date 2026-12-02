# Skill upgrades and the starting kit

> **Replaced by the Skill trees (trinity step 6b, built 2026-12-02, numbers Proposed).** The 3-tier upgrade trees, the learn-or-upgrade pick and the Super modifiers below are history: a Skill now **levels by use** and has **one tree of about 8 nodes** (see "Skill trees" next). The starting kit and the Skill quests still work as described. The old tier upgrades and the Super modifiers of a save convert once into Skill levels and tree points.

## Skill trees (built 2026-12-02, numbers Proposed)

Decided: [roles-and-stats.md](roles-and-stats.md) (Ricardo 2026-11-27, #1054; no diminishing returns 2026-12-02, #1059). Rules, as built:

1. **Skill experience.** A Skill earns experience equal to the damage it deals and the healing it does (a hit or a heal event whose action is the Skill's, `SuperTally._count_xp`), saved at a run's end like the Skill quests (`SuperTally.save_into` into `CharacterSheet.skill_xp`). **Levels 1 to 20**; the cost from level n to n + 1 is `1000 * n` (`xp_per_level` in `data/skill_trees.json`), 190,000 in all. A Survivor run counts a quarter (`SuperTally.SURVIVOR_SHARE`). Calibration: the player's dungeons and lands to level 30 deal about a million points of damage and healing, a main Skill a quarter of them. A Skill gets one **point** a level (19 in all).
2. **One tree per Skill** (`data/skill_trees.json`, written by `tools/gen_skill_trees.py` for the 170 Specials and Supers of the ten classes): 7 or 8 nodes, each with 1 to 3 **ranks** (a rank is a point), a parent node it needs, and effects that are baked into the Skill's numbers once a rank (`SkillUpgrades.apply_fx`, the effects the sim already has: damage, startup and recovery, cooldown or bars, area and reach, range, status time, hitstun, knockback, guard frames, longer active frames, a status added, homing shots, a second cast, an aftershock, a mark, a heal rider, hyperarmor, a pull; for support Skills potency, buff time, healing, guard). The picks per Skill follow its purpose (`skill_purposes.json`) and its parts; `SIGNATURES` in the tool hand-tunes the class signatures. **A Super's tree holds its six old modifiers** as nodes (the three that came with the Super and the three its quests unlocked, now all open) beside a Power and a Cooldown root; no bars are added and no quest unlocks them any more.
3. **Zero configuration.** `CharacterSheet.upgrades` holds only the points the player spent (Skill file to node ids, one per point); the points not spent follow the Skill's **default path** by themselves (`SkillUpgrades.effective`), so the player never has to open a tree. **Reset is free** (`reset_tree`). A fighter with no sheet (a Race Fighter, a sworn fighter) has the default path at Skill level 1 + (level - 1) * 19 / 29 (`level_for_character`).
4. **The budget.** Every Skill opens at **a quarter of today's stat requirement, at least 3** (`ActionData.base_requirement`; a class's transformation keeps its whole requirement, the Ascension is the stats). Each **active node** costs **8** stat points (`node_cost`, the same for every node, linear), from **one budget shared by every equipped Skill**: the four school stats (Strength, Precision, Intelligence, Spirit) added up, raw points (`SkillUpgrades.budget_of`). The budget is a threshold: nothing is spent, damage is never lowered. Nodes are paid in the order they were taken (the player's own first, by `CharacterSheet.tree_log`, then the default path's, Skill by Skill in slot order); the nodes past the budget are **inactive, the last taken first**, and the tree screen shows them in red. Target: a level 30 character (180 stat points) with every point in school stats pays 22 of the 32 nodes of 3 Specials and a Super (about two thirds); a character that puts half in Health and Carry Weight pays about 11. (The spec's 4 a node would pay all 32 with 128 points, so the number is 8.)
5. **Baked, not patched, as before.** `SkillUpgrades.bake_kit(stats, upgrades, levels, log)` copies each equipped Skill with its active nodes baked in (`baked_nodes`, `baked_fx`), so the sim, the rollback copy and Online (`StateCodec` sends a baked Skill by its file and effects) are unchanged. `FighterStats.skill_levels`, `tree_log` and `skill_plan` carry the levels, the order and the plan for the menus and the HUD.
6. **Saves.** `skills_v` 3. A save of skills_v 2 converts once on load: each old tier picked is 3 Skill levels (a full old tree is level 10), a carried Super modifier is a point in the node of the same id (with its parent) and a level; the old nodes and `super_mods` are dropped.
7. **Screens.** `SkillTreeScreen` (`scripts/game/skill_tree_screen.gd`): the Skill, its level, experience bar and points, the budget meter (a cell for each node the budget pays: gold used, red taken past it, hollow free), the nodes as tiles in rows by depth with their rank pips (gold-pale for the player's points, paler for the default path's, red with "off" for inactive), the focused node's words and its before and after numbers, Reset tree (free), Close. A or a click puts a point in the node (and in the nodes above it that hold none); pad, keys, touch and mouse. It opens from the Armory's Skills tab (a "Skill tree" button on the Skill list) and from the Skill book's last page, **Skill trees** (the equipped Skills as tiles). The Skill's level shows on its card, on the Armory's trees page and on the HUD's Skill slot (a small number on the icon); the level-up sound is `skill_level_up`, the node points' icon `skill_point` (a card glyph). Survivor runs still offer upgrade cards (two open nodes a Skill), for the run only.

Decided with Ricardo, 2026-10-27 (thread "Review Skill system for unique builds"). Numbers are **Proposed**. Status: see the build stages at the end.

## Why

A review of the offer system found that characters of one archetype differ in *which Skills they know*, but not in *how they play*: learning a Skill costs nothing, nothing connects Skills to each other, and a Skill is the same at level 3 and at level 30. Ricardo's goal is a roguelike build: every character feels unique and tailored, and **playing with attacks only sucks**, so a character has its four Skills from level 1.

## The rules, in plain words

1. **You start with a kit.** When you make a character you pick **2 Specials, 1 Super and 1 Ultimate** from your archetype's *starter shelf* (4 Specials, 3 Supers and 3 Ultimates to choose from). Starter Skills need no stat points. **The Supers and Ultimates on the shelf are Neutral body Skills** (2026-11-01, Ricardo, after play feedback that the level 1 Super and Ultimate had more stats than allowed: the archetypes' own need 24 to 108 points, capstones included, against level 1's 6), a different three for each archetype in turn; the archetype's own Supers and Ultimates come from the level-up offers under their real requirements. The Neutral body Skills are no longer granted at the start (2026-10-28, Ricardo): they come only from the level-up offers, where each weighs 1.
2. **Every Skill pick is a choice: learn or upgrade.** The level-up pages keep their rhythm (a Special pick every 3 levels, a Super pick every 5, an Ultimate pick every 10: 19 picks by level 30). At each pick you choose **one** of:
   - **Learn** a new Skill of that kind (3 offered, the raffle and rerolls work as before), or
   - **Upgrade** a Skill of that kind you already know (a Special pick upgrades a Special).
   So 19 picks are split between going *wide* (more Skills to swap in) and going *deep* (making your four Skills yours).
3. **Every Skill has an upgrade tree of 3 tiers.** Tier I: choose one of two. Tier II: choose one of the two that branch from it. Tier III: **one of the two Mutations** that follow it. Three picks take one Skill to the end, along one of 8 paths. You can start a second Skill's tree without finishing the first.
4. **Upgrades stay with the Skill.** Swap a Skill out and its upgrades wait for you. A pick can't be undone while you level, but at the Trainer **a tree can be taken back for free** (one Skill's, or all): each upgrade in it becomes a pick of that kind that you spend again in any tree of the kind, the way stat points reset.
5. **No tags, no Resonance** (removed 2026-10-28, Ricardo: it put builds on a treadmill and we want diverse builds). Any Skills can sit together in a kit without a bonus for matching. Affliction picks its status by the Skill's purpose; damage types stay as flavor (art and sound), never rules.
6. **Nothing here changes the raffle.** Offers are still stat-weighted tickets, minus 2 per missing point; Skills still lock until their requirements are met; stats still reset free at the Trainer.

## The tree

Two templates keep it readable (a Skill is *Attack* if it deals damage, *Support* if it only buffs, heals or shields). Each effect reads the Skill's own numbers, so the card says "+25% damage (120 → 150)" for that Skill.

| | Attack Skills | Support Skills |
|---|---|---|
| **Tier I A** | **Power**: +20% damage | **Potency**: +30% heal and buff strength / duration |
| **Tier I B** | **Technique**: 2 frames faster startup and 3 faster recovery | **Efficiency**: costs 30% less |
| **Tier II A1** | **Reach**: +25% area, reach and projectile speed | **Reserve**: +40% duration |
| **Tier II A2** | **Ruin**: +50% status duration, +1 hitstun level of push | **Aegis**: +6 invulnerable frames and +1 poise |
| **Tier II B1** | **Tempo**: costs 25% less | **Echo**: costs 25% less again and +20% Potency |
| **Tier II B2** | **Resolve**: +6 invulnerable frames and +1 poise | **Surge**: 2 frames faster startup and recovery |
| **Mutations after A1** | **Overreach**: +50% area and reach; just a wider area. **Shockwave**: +30% area, +6 hitstun, +15% damage | **Wellspring**: +40% healing and buff. **Sanctuary**: +80% buff, +6 guard frames |
| **Mutations after A2** | **Affliction**: adds a status chosen by the Skill's purpose if it has none (Control roots, movement and combo Skills slow, Crowd clear burns, Burst and Finisher stagger, Poke bleeds); +25% damage. **Festering**: the same, +100% status time, +15% damage | **Lingering**: +60% buff, +6 guard frames. **Warding**: +1 poise, +12 guard frames, +20% healing |
| **Mutations after B1** | **Relentless**: 3 and 4 frames faster, 25% cheaper, +15% damage. **Thrift**: 40% cheaper, 3 frames faster recovery, +10% damage | **Overflow**: 25% cheaper, +30% healing and buff. **Frugal**: 40% cheaper, +20% healing |
| **Mutations after B2** | **Bulwark**: +10 guard frames, +1 poise, +20% damage. **Unyielding**: +14 guard frames, +10% damage | **Fortress**: +1 poise, +10 guard frames, 4 frames faster recovery. **Swift Hands**: 3 faster startup, 6 faster recovery |

The exact numbers live in `data/skill_upgrades.json`, written by `tools/gen_skill_upgrades.py`. A Skill may later get a **signature override** (its own hand-made tree) listed in the same file; the templates are what every Skill uses until then.

## How it works in the game

- **Baked, not patched.** When a character goes to a fight, each equipped Skill is copied with its upgrades applied to the numbers (`SkillUpgrades.bake`). The combat sim is not changed: it just reads a Skill with different numbers. A baked Skill carries `baked_from` (its data file) and `baked_nodes`, so the netcode and saves can rebuild it.
- **Saved** on the character as `upgrades`: Skill file -> the node ids picked, in order. Sent as text with `CharacterSheet.to_code` like the rest of a character.
- **Offers** show an *Upgrade* card next to the three Skills; the *Upgrade tree* screen is a left-to-right tree (root Skill, tier I, tier II, Mutation), each node a tile with its icon and a one-line effect. The tile shows the **before and after** of the Skill's own numbers.

## Build stages

1. **Rules and data** (built 2026-10-27): `SkillUpgrades`, `data/skill_upgrades.json`, saves (`CharacterSheet.upgrades`), the baked copy and its netcode form (`StateCodec`), `tests/test_skill_upgrades.gd`.
2. **Learn or upgrade** at level-up (built 2026-10-27): an *Upgrade one of your Specials instead* button on every offer, the tree screen `SkillTreeView` (`scripts/game/skill_tree_view.gd`), and read-only trees at the Trainer (*Skill trees*).
3. **Starting kit** (built 2026-10-27): `ArchetypeData.starter_*` (written by `tools/gen_starter_kits.py`: each archetype's own 4 lowest-requirement Specials, and 3 Neutral body Supers and 3 Neutral body Ultimates, since 2026-11-01), four "Your first Skills" pages after the creator, `CharacterSheet.start_kit` / `starter` (requirements waived).
4. ~~Resonance~~ (built 2026-10-27, removed 2026-10-28 with the tags).
5. **Respec and the Mutation choice** (built 2026-10-27, Ricardo: "the trees always have 2 choices; you can redo a tree at any point in the trainer"): 8 Mutations a tree, free reset of a tree or every tree at the Trainer (`CharacterSheet.reset_tree`, `credit_pick`, `upgrade_credits`).
6. Later: signature trees for the best-loved Skills; Skill-specific mutations that need new sim rules (a second hit, an explosion on hit). **Banish** (remove a Skill from your own offers) is parked and **skip** dropped: upgrading is already the way to pass on new Skills.
