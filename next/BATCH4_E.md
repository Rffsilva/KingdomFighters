# Bug batch 4, bundle E: shell, sound, Online, server

1. A short teleport (a boss blink, the Wizard's or Ranger's blink) was drawn sliding for a frame. The sim's blink event now marks the fighter (`teleported`) and the blend skips it. (src/view/snapshot.ts, src/client/contract.ts, src/client/interp.ts)
2. The first frame after a restart, Try again, a new floor or a resume blended from the old run's positions. The shell drops its last picture on every scene change, and the blend refuses any tick that does not follow the last. (src/client/shell.ts, src/client/interp.ts)
3. Sign out and in as another account in the same browser: the first account's characters were merged into the second account's vault. The roster is now put away under its own account's key (never deleted, brought back on that account's next sign-in) and the new account starts from its own vault. A roster never synced still merges as a first meeting. The server's `vault_get` now names the account. (src/online/vault_sync.ts, server/src/serverState.ts)
4. A member removed from a Kingdom walked back in with the standing friend link. The Kingdom keeps a list of removed accounts, the link refuses them ("You were removed from this Kingdom. Ask an admin for an invite."), an admin's invite lets them back and takes them off the list; old saved files without the list still load. (server/src/kingdomBook.ts, netcode/src/accountClient.ts)
5. An Online run stopped for the whole party when the owner's tab went to the background. A timer now steps a hidden, live run (up to a second of steps a call, no drawing); showing the tab drops any debt, so no burst. Solo stays paused. (src/online/run_view.ts)
6. A Survivor run that ended early Online said "Nothing was paid."; it now says "Survive 5 minutes to bring loot home." as solo does. (src/online/results.ts)

Tests: test/client/batch4_e.test.ts, test/online/batch4_e.test.ts, server/test/batch4_e.test.ts.

## Not reproduced
- Bug a (only the last step's events reach the sound pass on a slow frame): `shell.ts` already merges every step's snapshot events into the frame's one list and the renderer plays them once per tick; the renderer's per-tick gate and the sound pass see all of them. No change.

## Checks run (headless Chromium, in-page bot, dev server)
- HUD against the sim every 30 ticks, a whole Crypt floor 1 (seed 12, cleared) for Barbarian, Wizard, Monk: Health, max Health, Mana, Dodge charges, Super gauge, poise, buff timer, slot cooldowns in range, XP strip 0..1: no mismatch, no page errors. The bot never filled the Super gauge or took a buff, so those two were only checked at rest. Specials without a control effect have no cooldown, so only s1 (Barbarian) and s3 (Monk) showed one.
- Survivor to a fall at 6.8 minutes (Barbarian, healed run below): result card showed; fighter views always equal snapshot fighters (no bar or ring left behind); music followed the acts (crypt, graveyard, warcamp) once each, never more than 3 looping sources (track, its fight stem, bed).
- Open World, Scrapmoor to its first field boss (Snaggle): boss track started once at the camp, went back to the land's tune when the boss fell; no view left over.
- Gear on the fighter, Barbarian, Wizard, Ranger, Cleric, 8 facings (5 drawn, 3 mirrored), level 30 look: all body, legs, chest, pants, helm, glove, weapon layers exist. Only `human/male/head_0_N` (no plain layer; its `_skin` and `_ink` exist) is absent for all four: not a gap, the back of the head has no face.

## For others
- None found outside the bundle.

## Not checked
- Super gauge and buff timers in motion, boss-end behaviour of a Survivor boss with the last-boss track (see Survivor result in the report).
