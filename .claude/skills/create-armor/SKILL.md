---
name: create-armor
description: Create new armor for Kingdom Fighters, a single piece (helm, gloves, chest or pants, e.g. a boss helmet) or a whole set, from a plain description or an archetype (Barbarian Plate, Wizard Arcane, ...), with armor type, requirement, defense or Barrier, weight, rarity, low-poly art layered on the paper-doll sprite, Training Room Character tab entries, tests and docs. Use this whenever the user wants to add, design or make armor, a helmet, gloves, a chestpiece, pants, an armor set, or any wearable gear, even if they just describe a look or a material ("chainmail", "a knight's helm from the first boss", "a heavier Wizard robe with more Barrier").
---

# New Armor

An armor piece is an `ArmorData` with a slot, a rarity, defense and weight, plus art drawn over the matching body part. You'll turn a description into pieces that fit next to the leather set, and build them so the user can wear them in the Training Room.

Follow the shared workflow in `docs/content/workflow.md`. Read it first, along with `docs/content/balance.md`, `docs/content/data-reference.md`, the Armor and Loot Rarities sections of `docs/design/equipment-and-loot.md`, and `docs/design/art.md`. This file covers what is specific to armor.

**Before you call it done, run the `add-anything` skill** ([checklist](../add-anything/SKILL.md)): the icon, sound, text and other systems a new armor piece must be hooked into.

## Armor rules
- **4 slots**: helm → head, gloves → arms, chest → body, pants → legs.
- **Pieces don't have to come in sets.** A request can be one piece (a boss's helmet), a few pieces, or a full set of 4. Build only what was asked for.
  - Pieces in a set go in `data/armor/<set>/<slot>.tres` (like `data/armor/leather/`).
  - Single pieces go in `data/armor/standalone/<armor id>.tres`.
- **Rarity sets how many attributes the piece rolls**: Normal 0, Uncommon 1, Rare 2 (twelve attributes, `tools/gen_attributes.py`). It never changes defense or weight. A data piece is Normal; drops roll the rarity. Boss uniques are their own rarity.
- **Class armor carries a cut** (`ArmorData.cut`, one of the class's three play styles; skill `create-gear-cut`): a new class set gets its class's default cut from `tools/gen_gear_tiers.py`; a boss unique armor piece gets its cut in `tools/gen_boss_uniques.py`. A piece outside a class (soldier gear, standalone) has none.
  - A **Legendary** needs unique enchants, which don't exist yet. Build the piece with its rarity and stats, list the intended enchants in the docs as **Proposed**, and say they need the enchant system before they do anything.
- **Defense and weight come from the material**, not the rarity. Use the tiers in `balance.md` (light: cloth, leather ≈ 1×; medium: chain, scale, brigandine ≈ 2× defense for 2.5× weight; heavy: plate, solid iron or steel ≈ 3× for 4×). If a material could fit two tiers, pick one and say why in the proposal, keeping the slot weighting chest > pants > helm > gloves. Show the damage reduction a full set (or the piece with leather) gives: `100 / (100 + defense)`.
- **Armor type** (`armor_type`): Plate (needs Strength, gives `defense`), Arcane (needs Intelligence, gives `barrier`), Duelist (needs Dexterity, gives `glancing_percent`), Vestments (needs Spirit, gives `health`; Health regeneration is a flat 1% of max Health for everyone, not armor's), one of the 6 hybrids (needs its `requirement` in **both** stats, gives both defenses), or NONE for untyped pieces like the leather set. A typed piece needs a `requirement` that grows with its weight (see the Warlord, Arcane and Duelist sets in `balance.md`); below it, the piece gives nothing.
- **Archetype → armor type** (see `docs/design/soft-classes/defenses.md`): each stat has one armor type, and each hybrid one that gives both defenses.

| Archetype | Armor type | Requires | Gives | Built? |
|---|---|---|---|---|
| Barbarian | Plate | Strength | Armor (`defense`) | Yes (`ArmorType.PLATE`, Warlord set) |
| Wizard | Arcane | Intelligence | Barrier (`barrier`) | Yes (`ArmorType.ARCANE`, Arcane set) |
| Ranger | Duelist | Dexterity | Glancing Blows | Yes (`ArmorType.DUELIST`, Duelist set) |
| Cleric | Vestments | Spirit | Health | Yes (`ArmorType.VESTMENTS`, Dawn Vestments) |
| Gladiator | Brigandine | Str / Prec | Armor + Glancing Blows | Yes (`ArmorType.BRIGANDINE`, Gladiator set) |
| Crusader | Templar Mail | Str / Spirit | Armor + Health | Yes (`ArmorType.TEMPLAR_MAIL`, Templar set) |
| Druid | Barkhide | Str / Int | Armor + Barrier | Yes (`ArmorType.BARKHIDE`, Barkhide set) |
| Assassin | Shadowweave | Int / Prec | Barrier + Glancing Blows | Yes (`ArmorType.SHADOWWEAVE`, Shadowweave set) |
| Scholar | Runecloth | Int / Spirit | Barrier + Health | Yes (`ArmorType.RUNECLOTH`, Runescribe set) |
| Monk | Pilgrim Wraps | Prec / Spirit | Glancing Blows + Health | Yes (`ArmorType.PILGRIM_WRAPS`, Pilgrim set) |

  - Use the archetype or armor type the user names, or infer it from the look (plate and iron: Plate; robes and runes: Arcane) and say which.
  - **Every armor type is buildable** (since 2026-10-16). A hybrid gives both defenses at about half strength each (half of each parent's set at the same weight tier); when its two defenses don't help each other (Shadowweave: Glancing Blows never count what the Barrier soaks), give it more, as the user asked for Shadowweave (about 40% more than half of each).
- **Reading the user's words** for changes from the closest built piece of the same slot and type: "slightly" 10%, no qualifier ("more Barrier", "heavier") 20%, "much" 40%, an exact number as given (Claude's default, the same reading as weapons in `docs/content/weapon-classes.md`). The requirement follows the weight: a heavier piece needs more of its stat. Say each change in the proposal.
- **Id = art folder**: `art/armor/<armor id>/`. Ids are unique across all armor (`chain_coif`, `bandit_king_crown`).

## Art
Armor is low poly (see `docs/design/art-style.md#low-poly-2026-10-21`). Add a builder to `tools/lowpoly/armor.py` and an entry in its `SETS` (slot → art folder, builder), following the sets there:
- **Helm** → a mesh around the skull (`helm_shell()`, `on_skull()`, `hz()` for heights on the head). If it covers the hair, add its folder to `HIDE_HAIR` and to `hair_hidden_by` in `art/human/rig.tres`.
- **Chest** → a mesh around the torso (`torso()` with a pad, `torso_band()`, `pauldron()`, `cape()`, `skirt()`, `front()` for things on the chest). **Give the back something too** (gear pass 2026-11-11: players see their fighter from behind most of the time): `back()` places a thing on the back, `quiver()`, `back_sheaths()` and `scroll_case()` are ready pieces, `emblem_cross(back(...))` and `sun(back(...))` put a mark there. Pick colors that stand out from the set's cape, and check the N and NE facings with `art_shots.gd -- tiers only=<preset>`.
- **Gloves** → the arm hanging from the shoulder at the origin (`arm_sleeve()`, `forearm()`, `cuff()`, `fist()` with a grow).
- **Pants** → `legs_piece(frame, per_leg, hips)`: `per_leg(side)` gives the thigh, shin and foot at rest (`thigh_tube()`, `shin_tube()`, `boot_mesh()`), posed for each walk frame.

**Class signatures** (gear look pass, 2026-11-14, table in `docs/design/equipment-and-loot.md`): each archetype owns one head shape and one body motif (the pointed cowl and mask are the Assassin's alone; feathers the Ranger's; the pointed hat the Wizard's; antlers the Druid's...). A new piece uses its own class's signature and never borrows another's, and a new tier changes the outline, not only the colors: a `swap()` recolor of a lower tier's helm is how four tiers ended up looking alike. Inside a class, each tier needs its own head shape **and** its own main colors (Ricardo, 2026-11-14: antlers on tiers 2 and 4, pointed hats on tiers 2 and 3 still read "very alike"): compare the new tier with every other tier of its class in one shot before calling it done. When you replace a model that boss uniques are built on (`grep '_base("<folder>")' tools/lowpoly/unique_armor.py`), keep the old builder as `<name>_legacy` in `tier_armor.py` and point the unique at it, so the unique keeps its look.

`tools/gear_shot.sh <preset> <out.png> <set or weapon ids>` does the three steps at once: re-renders those sets, re-imports and shoots the preset in tiers 1 to 4, all 5 facings. Check the helm and chest PNGs' bounding boxes do not touch the top or sides of the canvas (head 252 x 216 px, body 348 x 252): a tall crown, hat or antlers gets cut silently; shrink it (`ANTLER_FIT`), `WIDE` is for gods. A set's key in `SETS` must be unique across every armor module: a later `SETS.update` with the same key replaces the set and its art is then never re-rendered by name (the NPC "acolyte" did that to the Cleric's tier 1 until 2026-11-14). After changing a base builder, a full `python3 tools/gen_lowpoly_art.py` (about 25 minutes on 4 cores, run it in the background) shows which boss uniques and NPC pieces derive from it; `python3 tools/gen_item_icons.py armor weapons` then redoes the icons (commit only the ones whose art changed).

Run `python3 tools/gen_lowpoly_art.py <set>` (only that set) and `godot --headless --path . --import`. The base body hides the armor where it is in front, so leave nothing to cut by hand. Look at it with `tools/art_shots.gd` (under `xvfb-run`, see its header) and check the other generated files didn't change (`git status art/`). Give each material its own color at the top of `armor.py`.

## Tests to add
- The pieces' stats (like `test_leather_set_stats`): slot, rarity, defense, weight. For a set: its total defense.
- The damage reduction when worn (based on `test_armor_defense_reduces_damage`).

## Finish
Follow workflow steps 6–10:
- Add every piece to the Training Room catalog's armor list.
- Add the pieces to the Armor section of `equipment-and-loot.md` with a table like the leather one (piece, slot, rarity, defense, weight).
- Add a decisions-log entry, and update `balance.md` if a new material tier was set.
- Open the PR and merge it once checks pass (project instructions).
- Offer to dress the Brigand or another enemy in it.
