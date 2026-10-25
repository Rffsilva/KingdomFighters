# To do

Everything that is designed or wanted but **not built yet**, in one place, so it can be tracked and picked up later. Started 2026-10-25 (the user: "add all your not build yet to a To do list ... I want to start tracking things that can be done later"). The design docs say how each thing should work; this list says what is still missing.

**How to keep it**: when a thread leaves something unbuilt, add a line under the system it belongs to, with the date and a link to its design. When it is built, tick it and say where (or delete it). Ideas with no decision behind them belong in [decisions.md](decisions.md) under "Later", not here. Balance passes are done only when the user asks.

## Dungeons and missions (see [design/dungeons.md](design/dungeons.md))
- [ ] **Playing a dungeon**: the Arena and the Dungeon doors in the courtyard say "coming soon". Levels are meant to be earned there (the level-up pages are kept for it, see [design/progression.md](design/progression.md)).
- [ ] **The other themes** (caves, flooded ruins, frozen keep): each needs its own race.
- [ ] **The goblin bosses** (placeholders now) and the **boss room's reward**.
- [ ] **Picking up and showing coins**, **floor traps' damage**, **minimap drawing**, a **daily seed**.
- [ ] **Co-op** dungeons, which need a shared deterministic sim (the Online courtyard's replicas only cover the courtyard, see [design/online.md](design/online.md)).

## Loot and chests (see [design/loot-drops.md](design/loot-drops.md))
- [ ] **The end chest in a playable dungeon**: spawning it, the boss room flag, the chest-breaking reveal and the full-chest warning. The Gemsmith's free **test chest** stands in for it and should be removed then.
- [ ] **The kingdom chest** (shared between characters and friends).
- [ ] **Chests in the Online courtyard** and in co-op.
- [ ] **What gold buys** beyond Prime, Enchant and Salvage: crafting, upgrading gear, a blacksmith that crafts gear already seen.
- [ ] **Unique items** from Champions and Elites (see "Later" in [decisions.md](decisions.md)).

## Itemization (see [design/equipment-and-loot.md](design/equipment-and-loot.md))
- [ ] **Gear levels and jewels**: +1 to +12 (Jewel of Power, Chance, and Chaos at an NPC), the +10 lock on gems, the color, shine and glow looks, the Jewels' use at an NPC (they are only counted in the pouch today). Until then a piece is always +0, so the "item of great value" warning on Salvage can't show.
- [ ] **Gear tiers for the other 9 archetypes**: only the Barbarian has its 4 named tiers with art; the rest use stand-ins (the preset's weapons and the Light armor of their type), and their chests draw anyone's gear.
- [ ] **Legendaries**: their own design and a single gem slot.
- [ ] **Enforcing gear and Skill requirements in the sim**: today the gear chest and the level-up offers check them, the sim lets any fighter use anything (open question in [decisions.md](decisions.md)).

## Gems and the Gemsmith (built 2026-10-25, see [design/equipment-and-loot.md](design/equipment-and-loot.md#gems-and-crafting))
- [ ] **The gem numbers and gold prices**: every value and price is a first baseline in `data/gems/gem_table.tres` (`tools/gen_gems.py`). Needs play time, then a tweak pass.
- [ ] **Gem art**: no icon or color per gem yet (the menus use text; the counter shows five colored stones). A color per gem, an icon in the menus, a mark on gear that holds gems.
- [ ] **Gem sound effects** for Enchant, Prime, Salvage and combining.
- [ ] **What the gems add, shown**: a total per effect in the Training Room's Character tab and the gear chest's info line.
- [ ] **The Gemsmith in Online mode**: today the NPC sends you to your own castle (the account is local).
- [ ] **Gemsmith polish**: Store a worn piece (today: take it off first), sorting and filtering long lists.
- [ ] **More gems** (ideas not taken): Add Super gauge gained when hit, thorns, Add Barrier, Increase Barrier refill, a gem per damage type.

## Races and enemies (see [design/races.md](design/races.md))
- [ ] **Fighters and Bosses** of a race (data hooks only), **Civilians** (blacksmiths, farmers, medics), **more races**, soldier weapons for the humans, playable races later.
- [ ] **Stun**, the last crowd control status (see the status effects in [design/combat.md](design/combat.md)).

## Soft classes (see [design/soft-classes/README.md](design/soft-classes/README.md))
- [ ] **Damage types** as mechanics, the **hybrid weapon families**, and a **carry capacity penalty** (equip weight is only counted and shown).

## Art (see [design/art-style.md](design/art-style.md))
- [ ] Family color swaps, archetype gear for the other 8 archetypes, environment art, the other defenses on the HUD (only the Barrier is shown), ink splashes, blinking.

## Balance (only when the user asks)
- [ ] A balance pass after the gear tiers, the requirements ladder, the archetype starts and the gems (none was done; the diminishing-returns thresholds are unchanged). See [content/balance.md](content/balance.md).
