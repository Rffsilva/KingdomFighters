# Batch 6, bundle C: shell, input, pad, phone, Online, server

1. Every tap of Unique with a shield weapon (Hammer, Axe, Flail, Club) also played the guard-up clank before the strike. The raise sound now waits until the hold is sure (past the tap window). `src/client/sound_director.ts`
2. The Online run page (any party dungeon, Survivors or Open World) sat 24 px right and 38 px down in a scrolling page: on a phone the skill icons drew off their touch buttons. The page now fills the window like the others. `online.html`
3. In an Online run the skill slots showed keyboard letters (I, L, Q, K, E) on a phone and on a pad. They follow the device in hand as in solo play, and hints say "Press A". `src/online/run_view.ts`
4. The first sign-in or Kingdom list after the hosted server had slept said "Could not reach the game server": the wake-up retry (30 s) was switched off for every server. It is now off only for a local server. `src/online/client.ts`
5. A double click on a Kingdom entered two rooms; the server closed the first as "replaced" and the page then said the account was used from another window. A second press is ignored. `src/online/session.ts`
6. The "Your device and your account differ" card could not be used with a pad: the d-pad moved the menu behind it. The card now takes the d-pad, the stick and A. `src/online/vault_sync.ts`
7. A phone with a full cache got an unhandled error from the service worker on every new file. `public/sw.js`
8. Any player in a room could push a game-state packet to a player who was not in their run. It now goes only between players of one run. `server/src/rooms/worldHost.ts`
9. While friends were out in the Open World or on a siege, nobody could go down a dungeon ("A dungeon is live already"). Only a dungeon counts now. `server/src/rooms/worldHost.ts`

## For others
- A guest's held Block shows on the owner's screen as a Unique swing (and no Stamina is paid there): the owner's copy of a guest runs with an empty input, so `CombatSim._guard_tap` (`src/sim/combat_sim.ts` ~line 443, from scripts/sim) sees defense_held false at once and turns the replica's guard into the Unique within the tap window. Replicas (`replica` presets, `OwnerSession._apply_event`) need to skip the tap rule. Bundle A.
- A press of a Skill or Unique with too little Stamina or Mana is silent and shows nothing (no sound, no flash). A missing feature, not fixed here.

## Not checked
Pad through Survivor cards, Open World map, results and Tutorial (B and D files); the Deep with a party (the Online room offers no Deep door); two pads; touch with a second finger and the app sent to the background (read only); sound of a boss hitting a guard.
