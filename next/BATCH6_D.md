# Bug batch 6, bundle D: menus, castle, quests, title and creator (branch batch6-d)

Checked at 1280x720 (keyboard), 844x390 and 390x844 (touch), in Chromium against the dev server (atlas packs served at /packs/), plus a mocked pad walk (`tools/ui_review/pad_walk.cjs`), the phone fit probe and a faked notch. Tests: `test/ui/batch6_d.test.ts`.

## Fixed

1. On the first-fighter screen the "Customize look and weapons" button text ran into its icon (Ricardo's phone). The icon chip was drawn 60 px wide instead of its 40 px (the shared `.chip` padding leaked in), so the centred text started 2 px from it; the chip is a 40 px box again, the side padding is 62 px, and long labels wrap evenly (and break a word rather than run under the icon). Same flaw on the empty slot rows of the Characters page, whose own padding had pushed their text onto the icon. `src/launcher.ts`. Before and after pictures: `/mnt/project-files/bug-batches/batch-6/creator_button_before.png` and `creator_button_after.png`.
2. On the Characters page a long family name (24 wide letters) pushed that row's Delete button off the right edge of a phone (the page scrolled sideways). `src/launcher.ts`.
3. On the Characters page the class picture in each row was drawn at its full size (about 110 px) over the family name, not as the 40 px badge. `src/ui/badge.ts`.
4. With five fighters the "Version / Arrows Move" footer lay on top of the Back button on a phone held upright. `src/launcher.ts`.
5. The creator always opened on Barbarian, whatever class was current, and pressing Back (or the "1 Class" tab) from a later step threw the chosen class away and chose Barbarian again: the first control of the page took the focus and focusing a class picks it. `src/ui/screens/creator.ts`.
6. "Customize look and weapons" ignored the class and name typed on the first-fighter screen (a Wizard named Wren opened as a cleric-less Barbarian named Ashgrove). It opens on them now. `src/ui/index.ts`, `src/ui/screens/creator.ts`.
7. "Begin" at the end of the creator went back to the title instead of into the game. It goes to the Kingdom like the title's own Begin. `src/ui/index.ts`.
8. In the wardrobe (Appearance), picking a new hair or colour and then leaving with Back or Escape still changed the fighter (the page edited the fighter's own look and the next autosave kept it). It edits a copy; only Save keeps it. `src/ui/views/creator.ts`.
9. The Helper's first lesson row said "In a party, everyone plays one of three roles." and then listed lesson names: a promise of a list that is not there. The sentence is dropped and the line ends with a full stop. `src/ui/screens/helper.ts`.
10. The Glossary's Block entry still described the old tap Block ("a short, timed window: 2 / 14 / 6, a missed Block costs only its recovery, nobody else defends") although another entry says hold Y raises the shield for Stamina; the Dodge said "spends one of your Stamina" and the Cancel entry "it costs its charge". They say hold-to-block, 25 Stamina and "its Stamina" now. `src/ui/data/glossary.json`.
11. The Buffs part of the Glossary still called a buff "Dodge refill: 33% / 66% / 100% of the charges" (twice: the table and the sentence below it). It is "Stamina refill ... of your Stamina". `src/ui/data/glossary.json`.
12. A piece of gear that asks for Agility showed its requirement chip with no stat picture (the mark was looked up by the old words "precision" and "dexterity"). `src/ui/kit.ts`.
13. The Weapon Master never said that a shield weapon's Y taps to strike and holds to block; the Unique row of a Hammer, Axe, Flail or Club now has that line. `src/ui/screens/npcs.ts`, `src/ui/views/npcs.ts`.
14. The creator's class cards for Ranger, Gladiator, Assassin and Monk began "Dexterity." (and three Assassin Skill cards say "(Dexterity)"): the stat is Agility everywhere else. Shown as Agility. `src/ui/views/game.ts`, `src/ui/views/creator.ts`, `src/ui/views/skills.ts`.
15. At a work yard a press after the bright band had closed said "too early". It says "too late" now; a batch of siege kits no longer reads "+3 siege kit". `src/modes/work.ts`.
16. The Combat options page said nothing about Stamina: with Unique on, a Unique fired for you pays its Stamina and can leave the Dodge short. A one line note shows under the presets while Unique is on. `src/ui/screens/settings.ts`.

## For others

- Generated or not mine, the cause of 10, 11 and 14 is upstream and will come back at the next glossary dump: `scripts/game/glossary.gd` lines 394 (Cancel: "costs its charge"), 406 (Block text: tap Block, "Nobody else defends") and 407 (Dodge: "spends one of your Stamina"), 446 (`BUFF_FORMATS` "%d%% of the charges") and 460 ("dodge refill"); `scripts/game/buff_icons.gd` line 18 and `next/src/client/buff_icons.ts` line 14 name the buff "Dodge refill" (the HUD and the Glossary table now disagree). `data/archetypes/{ranger,gladiator,monk,assassin}.tres` descriptions and `data/specials/{knifepoint_rush,death_lotus,viper_knife}.tres` descriptions say "Dexterity" (the UI now rewrites it).
- On a phone held sideways in the first fight (`kingdom.html`, 844x390) the tracked quest note at the top left and the coach line "Left thumb moves. The big button attacks" at the top middle overlap by about 15 px (`src/client/hud.ts` or `world.ts`, both bundle B or C).
- The creator has no choice of body (sex): `Appearance.SEX_NAMES` and `CreatorData.sexes` exist and the Hair step already has a Jewelry row for sex 1, but no row sets it. The old Godot creator has it (missing old-game feature).
- Keys page (`src/client/keymap.ts`) still lists "Orders" and "Map", the Battles keys (parked).
- The Roll tab of the castle still says sworn fighters "lead the side lanes in a siege" (Battles are parked).

## Not checked

- The 21 story quests played to the end on a shield class and a staff class (the measures were read and each goal key traced to the code that writes it; no run was played).
- The Trainer does not tell what Agility gives (max Stamina); the Glossary does.
- "Customize look and weapons" fills the first empty slot, not the slot picked on the Characters page.
- Landscape first-fighter page (844x390) needs a scroll to reach Customize and Back.
- The Bank Gear tab and Armory with a full bank only by their focus and scroll boxes, not by pad presses.
- Online page (no server in the sandbox).
