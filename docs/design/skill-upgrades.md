# Skill upgrades, tags and the starting kit

Decided with Ricardo, 2026-10-27 (thread "Review Skill system for unique builds"). Numbers are **Proposed**. Status: see the build stages at the end.

## Why

A review of the offer system found that characters of one archetype differ in *which Skills they know*, but not in *how they play*: learning a Skill costs nothing, nothing connects Skills to each other, and a Skill is the same at level 3 and at level 30. Ricardo's goal is a roguelike build: every character feels unique and tailored, and **playing with attacks only sucks**, so a character has its four Skills from level 1.

## The rules, in plain words

1. **You start with a kit.** When you make a character you pick **2 Specials, 1 Super and 1 Ultimate** from your archetype's *starter shelf* (4 Specials, 3 Supers and 3 Ultimates to choose from). Starter Skills need no stat points. Every character still knows the Neutral body Skills too, as before.
2. **Every Skill pick is a choice: learn or upgrade.** The level-up pages keep their rhythm (a Special pick every 3 levels, a Super pick every 5, an Ultimate pick every 10: 19 picks by level 30). At each pick you choose **one** of:
   - **Learn** a new Skill of that kind (3 offered, the raffle and rerolls work as before), or
   - **Upgrade** a Skill of that kind you already know (a Special pick upgrades a Special).
   So 19 picks are split between going *wide* (more Skills to swap in) and going *deep* (making your four Skills yours).
3. **Every Skill has an upgrade tree of 3 tiers.** Tier I: choose one of two. Tier II: choose one of the two that branch from it. Tier III: **one of the two Mutations** that follow it. Three picks take one Skill to the end, along one of 8 paths. You can start a second Skill's tree without finishing the first.
4. **Upgrades stay with the Skill.** Swap a Skill out and its upgrades wait for you. A pick can't be undone while you level, but at the Trainer **a tree can be taken back for free** (one Skill's, or all): each upgrade in it becomes a pick of that kind that you spend again in any tree of the kind, the way stat points reset.
5. **Tags and Resonance.** Every Skill has **tags** (its element or damage type, its status, how it travels: Fire, Ice, Lightning, Nature, Holy, Arcane, Ki, Blunt, Blade, Projectile, Area, Dash...). When two or more of your four equipped Skills share a tag, they **resonate**: each tag has a bonus that grows with how many Skills share it (for example *Fire x2: Burning lasts 25% longer; x3: 50%*). Upgrades can **add a tag** to a Skill, so a build can be steered toward a resonance. The kit panel lists the active resonances.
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
| **Mutations after A1** | **Overreach**: +50% area and reach; adds the Skill's *element* tag. **Shockwave**: +30% area, +6 hitstun, +15% damage | **Wellspring**: +40% healing and buff. **Sanctuary**: +80% buff, +6 guard frames |
| **Mutations after A2** | **Affliction**: adds the status of the Skill's element if it has none (Burning, Poisoned, Bleeding, Chilled...); +25% damage. **Festering**: the same, +100% status time, +15% damage | **Lingering**: +60% buff, +6 guard frames. **Warding**: +1 poise, +12 guard frames, +20% healing |
| **Mutations after B1** | **Relentless**: 3 and 4 frames faster, 25% cheaper, +15% damage. **Thrift**: 40% cheaper, 3 frames faster recovery, +10% damage | **Overflow**: 25% cheaper, +30% healing and buff. **Frugal**: 40% cheaper, +20% healing |
| **Mutations after B2** | **Bulwark**: +10 guard frames, +1 poise, +20% damage. **Unyielding**: +14 guard frames, +10% damage | **Fortress**: +1 poise, +10 guard frames, 4 frames faster recovery. **Swift Hands**: 3 faster startup, 6 faster recovery |

The exact numbers live in `data/skill_upgrades.json`, written by `tools/gen_skill_upgrades.py`. A Skill may later get a **signature override** (its own hand-made tree) listed in the same file; the templates are what every Skill uses until then.

## Resonance table (Proposed, no balance pass)

| Tag | Two Skills | Three or more |
|---|---|---|
| Fire | +5% damage, Burning lasts +25% | +10%, +50% |
| Ice | +5% damage, Chilled lasts +25% | +10%, +50% |
| Nature | +5% damage, Poison lasts +25% | +10%, +50% |
| Blade | +5% damage, Bleeding lasts +25% | +10%, +50% |
| Blunt | +5% damage, +2 hitstun frames | +10% damage, +4 frames |
| Lightning | 1 frame faster startup | 2 frames |
| Holy | Heal and buff +20% | +40% |
| Arcane | Costs 10% less | 20% less |
| Ki | Recovers 1 frame faster | 2 frames |
| Projectile | Shots fly, reach and grow +15% | +30% |
| Area | Area and reach +10% | +20% |
| Dash | Moves +15% farther | +30% |

## How it works in the game

- **Baked, not patched.** When a character goes to a fight, each equipped Skill is copied with its upgrades and resonance applied to the numbers (`SkillUpgrades.bake`). The combat sim is not changed: it just reads a Skill with different numbers. A baked Skill carries `baked_from` (its data file) and `baked_nodes`, so the netcode and saves can rebuild it.
- **Saved** on the character as `upgrades`: Skill file -> the node ids picked, in order. Sent as text with `CharacterSheet.to_code` like the rest of a character.
- **Offers** show an *Upgrade* card next to the three Skills; the *Upgrade tree* screen is a left-to-right tree (root Skill, tier I, tier II, Mutation), each node a tile with its icon and a one-line effect. The tile shows the **before and after** of the Skill's own numbers.

## Build stages

1. **Rules and data** (built 2026-10-27): `SkillTags`, `SkillUpgrades`, `data/skill_upgrades.json`, saves (`CharacterSheet.upgrades`), the baked copy and its netcode form (`StateCodec`), `tests/test_skill_upgrades.gd`.
2. **Learn or upgrade** at level-up (built 2026-10-27): an *Upgrade one of your Specials instead* button on every offer, the tree screen `SkillTreeView` (`scripts/game/skill_tree_view.gd`), and read-only trees at the Trainer (*Skill trees*).
3. **Starting kit** (built 2026-10-27): `ArchetypeData.starter_*` (written by `tools/gen_starter_kits.py`: each archetype's own lowest-requirement Skills, 4 Specials, 3 Supers, 3 Ultimates), four "Your first Skills" pages after the creator, `CharacterSheet.start_kit` / `starter` (requirements waived).
4. **Resonance** (built 2026-10-27): applied in every fight a character sheet builds, listed on the Armory's Skills tab.
5. **Respec and the Mutation choice** (built 2026-10-27, Ricardo: "the trees always have 2 choices; you can redo a tree at any point in the trainer"): 8 Mutations a tree, free reset of a tree or every tree at the Trainer (`CharacterSheet.reset_tree`, `credit_pick`, `upgrade_credits`).
6. Later: signature trees for the best-loved Skills; Skill-specific mutations that need new sim rules (a second hit, an explosion on hit). **Banish** (remove a Skill from your own offers) is parked and **skip** dropped: upgrading is already the way to pass on new Skills.
