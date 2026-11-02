# Combat options (decided and built 2026-11-01, numbers Proposed)

Ricardo: "a new functionality that lets you automate part of your gameplay ... a checkbox for each attack and skill type ... automated in every game mode, this way there is no more need for survivor or normal mode."

## What it is

One **account setting** (every character, every mode) names which kinds of attack the game fires for you. There are five kinds, one checkbox each (`AutoFlags`): **Combo, Unique, Specials, Supers, Ultimates**. **Defend (parry and block) and the dash have no checkbox: they can never be automated**, nor can the stick.

Presets:

| Preset | Automated | Notes |
|---|---|---|
| **Manual** | nothing | the old normal mode, and the default |
| **Survivor** | Combo, Unique, Specials | what Survivor mode did on its own: only Super and Ultimate stay manual |
| **Fully** | all five | you move, defend and dash |
| **Custom** | any other mix | not a button: it lights up when the boxes match no preset |

## Rules

- An automated kind goes off **only while an enemy is in range** (`SimConfig.auto_combat_range`, the move's own reach): the nearest hostile is aimed at, like Survivor mode did. A **heal Skill** is the one exception: it goes off with nobody near when it would heal (the user, or for a party heal or a healing zone an ally in its radius, is under `SimConfig.auto_heal_below_percent` of max Health).
- Priority each tick: Ultimate, Super, Specials (in slot order, a Special beyond the two buttons too), Unique, Combo. Each needs its Mana, Super gauge and class like a pressed button.
- **A press of an automated kind does nothing**; a kind not automated answers its button as always.
- The stick walks during an automatic attack at `auto_walk_percent`, and the manual dash, parry, block and the kinds left manual cancel an automatic attack, as in Survivor mode.
- The Skill bar shows AUTO on an automated kind's slot, and every carried Special while Specials are automated.
- The Tutorial's lessons are always played by hand.

## Where it lives

- Sim: `AutoFlags` (the bits and presets), `SimInput.auto_flags` (the mask travels in **every tick's input**, five bits after the card pick in `NetInput`, kept by a prediction), `FighterState.auto_flags`, `AutoCombat.fill` (generalised from Survivor mode; `SimConfig.auto_combat` is gone). Because it is in the input, Online descents, Survivors parties and rollback duels all agree, and **a change mid run takes effect the next tick**.
- Game: `AutoSettings` (the account's mask, saved as `combat.cfg` in the account's save folder, read by `InputBindings.sim_input`), `CombatOptionsPage` (presets and checkboxes), the **Settings tabs** (`SettingsPage` is a tab container: Audio, Display, Controls, Combat options; LB / RB switch tabs) and the **Combat Master**.
- **The Trainer's Combat options page** (2026-11-02, Ricardo's streamlining round 3: the Combat Master NPC, his stop and sign went; `combat_master.gd` is deleted): the Trainer's page has a **Combat options** button next to his level buttons, opening the same `CombatOptionsPage` as the Settings tab (`CharactersScreen.Page.COMBAT`, `_show_combat_options`). Saved at once; Esc or Back returns to the Trainer. The Esc menu and the Settings tab stay.

## Survivor mode

Survivors stays a run type (cards, soul shards, exit gate, loot). It no longer has a control scheme of its own: it plays by the account's Combat options. With the default Manual a run is fully manual; pick the **Survivor** preset for what it used to be.

## Not built (see docs/todo.md)

A Kingdom tour mention of the Trainer's Combat options (the Combat Master stop is gone); syncing the setting to the server vault (it is per account on the device, not yet per signed-in account on other devices); a Tutorial lesson.
