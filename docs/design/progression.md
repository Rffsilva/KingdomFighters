# Progression: Stats, Leveling and Family

## Stats

> The [Soft Class System](soft-classes/README.md) replaced the old stat list. Its stats and levels are **built** (2026-10-14); see [stats.md](soft-classes/stats.md) for what each stat does.

| Stat | Kind | Governs |
|---|---|---|
| **Strength** | Combat | Flat bonus to melee damage |
| **Intelligence** | Combat | Max Mana, Mana regeneration |
| **Precision** | Combat | Dodge i-frames (capped), Stamina cost reduction |
| **Spirit** | Combat | Super gauge gain and capacity |
| **Dexterity** | Secondary | Speed of attacks and Specials, movement speed |
| **Endurance** | Secondary | Max Stamina, Stamina regeneration |
| **Carry Weight** | Secondary | Carry capacity (equip weight) |

- Stats drive weapon and Skill scaling (see [weapons.md](soft-classes/weapons.md)) and the odds of each option appearing in offers (see [skills.md](skills.md)). Every stat has diminishing returns.
- **Weapon types** scale with stats per type: each weapon has its own Melee, Ranged, Magic and/or Holy scaling. See [equipment-and-loot.md](equipment-and-loot.md).
- **In the prototype**, fighters have a level (1 to 30) and the 7 stats (0 by default). The Training Room's Character tab sets the level and the stats (in steps of 5). The ten archetype presets (one per archetype) are level 30, the max.

## Leveling
- **Max level is 30** (decided 2026-10-16, was 60; `StatRules.max_level`). A higher `level` counts as 30.
- Each level gives **stat points (5 to start)** plus base **Health, Mana, Stamina and carry capacity**. **Proposed** (built): per level past 1, +22 Health (raised from 2 in the 2026-10-14 balancing pass, then from 16 on 2026-10-24), +1 Mana, +1 Stamina, +1 carry capacity and 5 stat points (see [stats.md](soft-classes/stats.md#levels-and-stat-points)).
- Specials, Supers and Ultimates unlock on a level schedule (see [skills.md](skills.md)); the cadence is in `StatRules` (`special_every_levels`, `super_every_levels`, `ultimate_every_levels`).

## Characters screen (built 2026-10-16)
The main menu's **Kingdom** entry opens the **3 character slots**: an empty slot has **Create**, a filled one **Rename**, **Appearance** and **Delete** (asks first): a character's name and look can always change, nothing else (2026-10-24), and its **banner** (the character's summary) enters **Kingdom mode** with that character: the **castle courtyard** (2026-10-24), where the character walks around with their fight kit put away. Standing at a door or the chest shows what it does; Use (the light attack, Enter or A) picks it: the **Arena** and **Dungeon** doors in the keep's wall (both coming soon) and the **gear chest**, whose menu (over the courtyard, which waits) has two tabs: **Equipment** (the 4 hands of both weapon sets and the 4 armor slots; picking one lists every weapon or armor piece in the game, with no stat requirements; armor that would weigh more than the carry capacity is shown but can't be put on, weapons don't count) and **Skills** (each weapon set's 3 Special, 2 Super and Ultimate slots; picking one lists every learned Skill of its kind, those the set's weapons can't use or whose requirements aren't met yet shown locked with why). Every change is saved at once and the character comes back out by the chest wearing it; borrowed gear (before any pick) sheds its heaviest armor to fit the carry capacity; a Skill learned after the Skills were picked fills the first empty slot of its kind. Inside the fence of the **training pen** the whole fight kit works, with the fight HUD, against a standing training dummy. Esc or Start goes back to the slots. Creating a character names it, then picks its **appearance** (the character creator, 2026-10-24): **male or female**, **5 faces** (shapes: male Stern, Heavy, Sharp, Young, Weathered; female Fierce, Gentle, Sharp, Soft, Bold) and **10 hair styles** for each (male Spiky, Cropped, Long, Mohawk, Shaved, Topknot, Dreadlocks, Wild mane, Balding, Warrior braid; female Long, Ponytail, Bob, Bun, Braids, Pixie, Twin buns, Curls, Side swept, Crown braid; 5 more each since 2026-10-24), **facial hair** for men (none, stubble, full beard, moustache, goatee), **10 eye colors**, **markings** (none, scar, freckles, war paint, tattoo) with **10 marking colors** (war paint and tattoos), **10 clothes colors** (the plain shirt under no chest armor), an **armor dye** (Original or 10 dyes: recolors each armor set's cloth, cape or paint; the preview can show the character in their armor), **10 hair colors** (hair, brows and beards: black, dark brown, brown, chestnut, auburn, copper, golden blonde, ash blonde, grey, white) and **10 skin colors**, with a preview that turns (Turn < >); **Appearance** on a filled slot changes it later. Then it starts at level 1 with no stat points. **Since 2026-10-24 the Kingdom screen doesn't level characters up** (the user: "The character creator should start at level 1 and not let you evolve. We are making this as our official rpg game."): levels will be earned in the Arena and the Dungeon. The level-up pages are kept for then; they level a character **one level at a time**: each level spends its 5 stat points (taken back with − until the level is confirmed), then makes the level's Skill offers (3 Skills, pick 1, drawn as in [skills.md](skills.md#the-offer-raffle-decided-2026-10-16-reworked-2026-10-18-built-on-the-characters-screen)). A level is saved once it is done, so the player can stop at any level and come back; leaving halfway drops that level. Characters are saved in `user://characters.json` (the browser's storage on the web build). Each Skill offer has a **Reroll** button while the character has rerolls left (5 for Specials, 2 for Supers, 1 for Ultimates, see [skills.md](skills.md)).

**Your Skills side panel** (the user asked, 2026-10-16): while spending stat points, choosing an offer and picking gear, a side panel lists the Skills learned so far, what each does and its requirements, gold when the current stats meet them and red when they don't, to guide where the points go.

**Gear** (the user asked, 2026-10-16): reaching level 30 ends on three gear pages, saved together at the end, each row stepped with < and >:
1. **Weapons**: both hands of both weapon sets (main hand: any but a shield; off hand: one-handed or a shield, locked next to a two-handed weapon). **Only weapons whose requirements the character meets are listed** (see [weapons.md](soft-classes/weapons.md)).
2. **Armor**: helm, gloves, chest and pants, each any piece whose requirements the character meets, including the 4 [armor tiers](equipment-and-loot.md#armor-tiers). Shows the total defense, Barrier, Glancing Blows, Health and regeneration, and weight against carry capacity: **Proposed** (built) gear over carry capacity can't be saved.
3. **Skills**: each weapon set's 3 Specials, 2 Supers and Ultimate, picked from the learned Skills its weapons can use (Neutral ones always). A Skill can be in both sets, not twice in one set. An empty set 2 slot uses set 1's Skill (as in every fighter).

Each page starts from the character's picks, or the closest archetype's gear (what the character meets) and the automatic loadout. A level 30 slot has **Edit gear** to go through them again.

**Playing a character** (built 2026-10-16): saved characters appear in the Training Room's **Presets** tab (above the archetype presets), in **Versus** character select and in **Online Versus** (after the presets). Online, picking a character sends the whole character to the other player as one line of text (`CharacterSheet.to_code`: name, level, stats, learned Skills, weapons, armor and each set's Skills as resource paths) on the reliable lobby channel, before the pick; both players build the same fighter from it. Received characters are checked: level and stats clamped to what a character can have, only game data (`res://data/`) loaded. **Proposed** (built): until their gear is picked, characters borrow the weapons and armor of the archetype preset whose Strength / Intelligence / Precision / Spirit mix overlaps theirs the most, and each weapon set equips, in the order learned, the learned Skills its weapons can use (Neutral ones always): 3 Specials, 2 Supers and an Ultimate; set 2 takes the ones set 1 left first. Picked Skills a set's weapons can't use, and picked weapons whose requirements aren't met, are left out. In the Training Room the Character tab can change any of it. Code: `CharacterSheet.to_preset`, `CharacterRoster.playable`. Code: `scripts/game/characters_screen.gd`, `character_sheet.gd`, `character_roster.gd`, `skill_offers.gd`; tests: `tests/test_characters.gd`.
- **Age is not a factor.**

## Family
- The player **names their family**.
- The family has **multiple characters**, each with their own stats and Skills.
- **New family members start at level 1.**
- Family members can **mentor** each other (see [skills.md](skills.md)).
