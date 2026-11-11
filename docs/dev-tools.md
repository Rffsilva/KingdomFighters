# Dev playtest tools (2026-11-01)

A small panel for playtests that need to sample the game at any level without
playing there (`DevTools` rules, `DevPanel` autoload, `tests/test_dev_tools.gd`).

**It is off.** The panel is built only when the web page is opened with
`?dev=1` (for example `https://rffsilva.github.io/KingdomFighters/?dev=1`) or the
game runs with `godot --path . -- --dev`. Without the flag the autoload frees
itself at start, so players on `live` never see it and nothing in it can be
reached.

**Using it.** A `DEV` button shows in the top left; F10 does the same. It acts
on the character and the fight of the scene on screen (the courtyard or a
dungeon), offline only. Saved characters and the account chest are changed on
disk like play would change them.

| Row | What it does |
|---|---|
| Level 1 to 30 | Sets the level, XP 0. Going up leaves the new levels' stat points and Skill picks waiting at the **Trainer**, as a real level-up does; going down drops pending ones. |
| XP | Adds XP as a dungeon would (levels rise with the curve). |
| Gold, Jewels each | Into the account chest. |
| Gear tier | Every tier N weapon and armor piece of the character's archetype goes to the Armory as a Rare piece (3 gem slots). |
| Open dungeon 1 to 6 | Clears the dungeons before it and its floors 1 and 2, so its floor 3 is open at the Gatekeeper. |
| Open the Deep 1 to 10 | Level 30, every dungeon cleared, and Depth N open: the Gatekeeper offers the Deep and Go enters that Depth (2026-11-11). |
| God, Heal | Keeps Health and Stamina full / fills them once. |
| Kill all | Defeats every fighter not on your team (a boss with a Ward may take a second press). |

The courtyard is rebuilt after a character change (the character stands at
the spawn again); a dungeon run goes on.

Not included: Mana and gem codes, Online play (the server decides there).

## Battles (2026-11-11)

The Marshal, his page and the siege are hidden from players: the courtyard has no Marshal stop unless the dev flag is on (`Marshal.available()`; flip `Marshal.ENABLED_FOR_ALL` to open it to everyone). The dev panel's **Treasury** row gives the Kingdom 1000, 10000 or 100000 gold (`DevTools.grant_treasury`, a ledger line "Dev gift") so the army can be hired. The Marshal opens at level 10.
