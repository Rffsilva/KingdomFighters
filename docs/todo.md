# To do

Things that can be done later, so they are tracked in one place. Started 2026-10-25 (the user: "add all your not build yet to a To do list ... I want to start tracking things that can be done later"). Tick an item when it is built and say where, or move it to [decisions.md](decisions.md) "Later" if it is only an idea. New items go under the system they belong to, with a date.

## Gems and the Gemsmith (built 2026-10-25, see [design/equipment-and-loot.md](design/equipment-and-loot.md#gems-and-crafting))
- [ ] **Gear levels and jewels**: +1 to +12 (Jewel of Power, Chance, and Chaos at an NPC), the +10 lock on gems, the color and glow looks. Until then a piece is always +0, so the "item of great value" warning on Salvage can't show.
- [ ] **Jewels at the Gemsmith (or another NPC)**: where the jewels in the pouch are used (they are only counted today).
- [ ] **The gem numbers and gold prices**: every value and price is a first baseline in `data/gems/gem_table.tres` (`tools/gen_gems.py`). Needs play time, then a tweak pass (asked for by the user first, see the balance review policy).
- [ ] **Gem art**: gems have no icon or color yet (the menus use text; the counter shows five colored stones). A color per gem family, an icon in the menus, a mark on gear that holds gems.
- [ ] **Gem sound effects** for Enchant, Prime, Salvage and combining.
- [ ] **Gems on the HUD / Training Room**: see what the gems add (a total per effect) in the Training Room's Character tab and the gear chest's info line.
- [ ] **Legendaries**: their own design and a single gem slot.
- [ ] **The Gemsmith in Online mode**: today the NPC sends you to your own castle (the account is local).
- [ ] **Gemsmith polish**: a character who is wearing a piece can't Store it (take it off first); a "Gems" summary on the Gear tab; sorting and filtering long lists.
- [ ] **More gems** (ideas not taken yet): Add Super gauge gained when hit, Increase thorns or reflect, Add Barrier, Increase Barrier refill, a gem per damage type.
- [ ] **Weapon gem scopes**: a gem that works on both attacks and Skills was ruled out by the user; revisit only if the pool feels thin.

## Loot and chests (see [design/loot-drops.md](design/loot-drops.md))
- [ ] **The end chest in a playable dungeon**: spawning the chest, the boss room flag, the chest-breaking reveal and the full-chest warning. The Gemsmith's free **test chest** stands in for it and should be removed then.
- [ ] **The kingdom chest** (shared between characters and friends).
- [ ] **Gear tiers for the other 9 archetypes** (only the Barbarian has its 4 tiers; the rest use stand-ins).
- [ ] **What gold buys** beyond Prime, Enchant and Salvage: crafting, upgrading gear, a blacksmith that crafts gear already seen.
- [ ] **Chests in the Online courtyard** and co-op dungeons.
