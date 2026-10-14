---
name: new-armor
description: Create new armor for Kingdom Fighters: a single piece (helm, gloves, chest or pants, e.g. a boss helmet) or a whole set, with stats, rarity, placeholder art layered on the paper-doll sprite, Training Room Character tab entries, tests and docs. Use this whenever the user wants to add, design or make armor, a helmet, gloves, a chestpiece, pants, an armor set, or any wearable gear, even if they just describe a look or a material ("chainmail", "a knight's helm from the first boss").
---

# New Armor

An armor piece is an `ArmorData` with a slot, a rarity, defense and weight, plus art drawn over the matching body part. You'll turn a description into pieces that fit next to the leather set, and build them so the user can wear them in the Training Room.

Follow the shared workflow in `docs/content/workflow.md`. Read it first, along with `docs/content/balance.md`, `docs/content/data-reference.md`, the Armor and Loot Rarities sections of `docs/design/equipment-and-loot.md`, and `docs/design/art.md`. This file covers what is specific to armor.

## Armor rules
- **4 slots**: helm → head, gloves → arms, chest → body, pants → legs.
- **Pieces don't have to come in sets.** A request can be one piece (a boss's helmet), a few pieces, or a full set of 4. Build only what was asked for.
  - Pieces in a set go in `data/armor/<set>/<slot>.tres` (like `data/armor/leather/`).
  - Single pieces go in `data/armor/standalone/<armor id>.tres`.
- **Rarity only sets the number of gem slots**: Normal 0, Uncommon 1, Rare 3, Legendary 1 open slot plus up to 3 unique enchants. It never changes defense or weight. Use the rarity the user gave. If they didn't, default to Normal, but ask for boss or special items, which suggest a higher rarity.
  - Gems and enchants aren't in the game yet. Set the `rarity` field and mention that its gem slots will matter once gems exist.
  - A **Legendary** needs unique enchants, which don't exist yet. Build the piece with its rarity and stats, list the intended enchants in the docs as **Proposed**, and say they need the enchant system before they do anything.
- **Defense and weight come from the material**, not the rarity. Use the tiers in `balance.md` (light: cloth, leather ≈ 1×; medium: chain, scale, brigandine ≈ 2× defense for 2.5× weight; heavy: plate, solid iron or steel ≈ 3× for 4×). If a material could fit two tiers, pick one and say why in the proposal, keeping the slot weighting chest > pants > helm > gloves. Show the damage reduction a full set (or the piece with leather) gives: `100 / (100 + defense)`.
- **Armor type** (`armor_type`): Plate (needs Strength, gives `defense`) or Arcane (needs Intelligence, gives `barrier`), or NONE for untyped pieces like the leather set. A typed piece needs a `requirement` in its stat that grows with its weight (see the Warlord and Arcane sets in `balance.md`); below it, the piece gives nothing. Duelist and Vestments aren't built yet.
- **Id = art folder**: `art/armor/<armor id>/`. Ids are unique across all armor (`chain_coif`, `bandit_king_crown`).

## Art
Add drawing functions to `tools/gen_placeholder_art.py`, following `draw_cap`, `draw_jerkin`, `draw_gloves` and `draw_trousers`:
- **Helm** → `head_<dir>.png` for S, SE, E, NE, N (68×56; wider or taller gear like horns or a tall hat uses a bigger canvas with the same bottom and center, see `draw_horned_helm`). An open helm leaves the face visible; a full helm covers it.
- **Chest** → `body_<dir>.png` for the 5 directions (76×42; use `torso_shapes()` so it follows the wide body).
- **Gloves** → one `arm.png` (18×23, shoulder at the top). Usually only the hand and forearm.
- **Pants** → `legs_<dir>_<frame>.png` for the 5 directions × 5 frames (0 standing, 1 to 4 walking; 56×24). Reuse `legs_of()` and `foot_y()` so they move with the legs.

Armor is a transparent layer drawn over the base part. Leave the rest of the canvas empty so the base shows through, and don't extend outside the part. Give each material its own colors (define them at the top of the file next to `LEATHER`).

## Tests to add
- The pieces' stats (like `test_leather_set_stats`): slot, rarity, defense, weight. For a set: its total defense.
- The damage reduction when worn (based on `test_armor_defense_reduces_damage`).

## Finish
Follow workflow steps 6–10:
- Add every piece to the Training Room catalog's armor list.
- Add the pieces to the Armor section of `equipment-and-loot.md` with a table like the leather one (piece, slot, rarity, defense, weight).
- Add a decisions-log entry, and update `balance.md` if a new material tier was set.
- Open a draft PR.
- Offer to dress the Brigand or another enemy in it.
