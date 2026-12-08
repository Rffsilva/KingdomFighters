# The first hour (built 2026-11-02, numbers Proposed)

Streamlining round 3, group A ([the proposal](../../docs/decisions.md)): keep every system, but show a new player only the next one and make the first decision of each system already made. Veterans see everything and lose no choice.

## 1. Closed stops (`StopReveal`)
A new character meets the Helper, the Armory, the Trainer, the Wardrobe, the pen, the Gatekeeper and the Survive door. The other stops show a **CLOSED** board on the courtyard and Use only says why. Nothing is saved: whether a stop is open is read from the character (`quests_done`, `level`), so an older save opens everything.

| Stop | Opens at | Or |
|---|---|---|
| Gemsmith | `first_loot` | level 3 |
| Celestial Blacksmith | `first_gem` | level 4 |
| Kingdom Bank | `level_3` | level 3 |
| Herald (Online) | level 5 | |
| Pit Marshal (Duel Pit) | level 5 | |

From **level 5** (`StopReveal.OPEN_ALL_LEVEL`) every stop is open. The quest chain never needs a stop before it opens. The Kingdom tour passes the closed stops. In the Online courtyard the Herald and the tiltyard's duel marks are never closed (the Herald is how you leave the room); the shops follow the same rule. The server does not enforce it: it is a view rule, like the tour.

## 2. Quick-start creator
The first character a roster ever holds goes through **two steps**, Archetype (with sex) and Name. The look is random (`CharacterCreator.randomize_look`, re-rolled when the sex changes) and the weapons are the archetype's own pair. **Customize look and weapons** (a button in the footer) opens the full six steps on the same step. Later characters keep the six steps, and the Wardrobe changes the look any time.

## 6. Gatekeeper quick play
The Descend button is **Go**. The menu opens on the dungeon and floor you went down last (`DungeonGate.last_theme`, saved on the device as `gate.cfg`), and the Difficulty, Today's seed and Monster level controls are folded under **Advanced**.

## 7. Combat options asked once
After the first run (the loot summary closes) or once the Crypt's first floor is done (or the character is level 2), a card offers **Manual**, **Survivor** and **Fully**, one line each (`CombatAskCard`). A pick sets the account's Combat options; closing the card keeps Manual; either way it is marked asked (`AutoSettings.asked`, in `combat.cfg`) and never comes back. The Trainer (his Combat options page) and Settings change it any time.

## 12. Starter loadout check (`LoadoutCheck`)
One line each on Weapon, Armor, Skills and Level, shown in the Gatekeeper's menu and, when something is wrong, as a card before a Survive run. **Fix it for me** puts a usable learned Skill into every empty (or unusable) Skill slot of a character that picked its Skills. A missing weapon or armor is only reported (the Armory fixes it; an Equip best button is group C), and waiting level points are reported (the Trainer). Since 2026-11-11 it also counts the slots a better wearable piece from the Armory would fill (`GearChest.better_waiting`, the rule of Equip best): a **Gear** line says so and the fix wears them (`equip_best_for`).

## 13. Level up chip
While stat points or Skill picks wait (`CharacterSheet.has_pending`) and the character is out in the courtyard, a pulsing **LEVEL UP!** shows under the place's name with an arrow toward the Trainer, and a **Take me to the Trainer** button (mouse and touch) puts the character at his rack. The loot summary already ends on "visit the Trainer".

Tests: `tests/test_first_hour.gd`. Code: `stop_reveal.gd`, `loadout_check.gd`, `combat_ask_card.gd`, `courtyard.gd`, `dungeon_gate.gd`, `character_creator.gd`.

## 14. First fight (built 2026-12-03, wording Proposed)
After the quick-start creator, the first character's walk into the courtyard plays the **First fight** (five short lessons and a roles card, [tutorial.md](tutorial.md#first-fight-built-2026-12-03-wording-proposed)): skippable on every card, once per device, solo path only. The Helper keeps all three levels.

## The first minutes in the new client (built 2026-12-07, choices Proposed)
In the PixiJS client the order is **fight first, castle after**: Play, a name and a class, Begin, and the first character stands on the Crypt's first floor (always the same short map) with one line of controls. The chest at the end gives the first level up and the first drops, and its card has two doors: Back to the castle (first on a first clear) and Go deeper. From then on the game opens in the courtyard. XP from kills is paid during the run, so the XP bar moves with every kill and a fall keeps it. Measure it with `node next/tools/first_minutes.mjs` ([commands](../commands.md)).

Since 2026-12-08 (Proposed): a chest's piece that beats what is worn goes on by itself, in every mode, and the card says so; the first floor's chest always holds such a piece for every class. The First fight lessons are not played before the Crypt: they stay at the Helper and the Tutorial door.
