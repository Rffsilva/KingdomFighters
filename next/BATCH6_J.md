# Batch 6, round 3, bundle J: Online, continued

Played with two and three Chromium pages (one at 844x390 touch, one with a mocked pad, one at 390x844) on a local Node game server and the dev server: Survivors level-up cards, a three-player dungeon, an Open World outing, the friend link, the room's menus, a server restart, a paused page (laptop asleep). Tests: `test/online/batch6_j.test.ts`, `server/test/batch6_j.test.ts`.

## Fixed

1. A friend link (or an invite) could make a member with the same name as another member ("Ann" twice, one of them a stranger from a link): two plates, two rows in the member list, and the party's seat by name could be taken by the wrong one. A new member whose name is taken gets "Name 2", "Name 3". `server/src/serverState.ts`, `server/src/accountBook.ts`
2. The gold of a Survive run or an Open World outing was split by everyone standing in the courtyard room, not by the players of the run (a friend idling at the gate cost the party a share), and a friend who fell or left handed the rest a bigger share. The split is by the most players seated in the run; the Friends quest "party floors" counts the same way. `src/online/run_view.ts`
3. While one player chose a Survivors level-up card the whole party stood still with no word: the others saw a frozen game. A line now says "Waiting for Bob and Cy to pick a card". `src/online/run_view.ts`
4. Leaving a Survivors run before its end (Menu twice, or closing the tab) paid nothing in a party, while the solo run pays what it earned. It pays XP and coins (and the chest after the chest time) as solo does. `src/online/results.ts`, `src/online/run_view.ts`
5. A friend who was down a dungeon (or out in the world) still stood, with a name plate, at the gate in everybody else's courtyard. Friends out on a run are no longer drawn there. `src/modes/courtyard_room.ts`
6. A friend who came late (or lost the connection) had no way into a party that was already down a dungeon: the Gatekeeper said "A dungeon is live already. Enter it..." and the courtyard has no such button. The Gatekeeper now sends the player after the party when a place is free. `src/modes/courtyard_room.ts`
7. In an Open World outing with friends a camp's chest could never be opened (Interact did nothing). Each player now opens their own chest and is paid its loot, the deed is written, the chest quest counts. `src/online/results.ts`, `src/online/run_view.ts`
8. In a party's Open World outing no prompt said what Interact does, and the gate home did nothing (the only way out was Menu twice). "Press Interact to open the chest" / "to return to the castle" show, and Interact at the gate leaves and banks the outing. `src/online/run_view.ts`
9. A party's Open World outing was never counted for the quest "The road out" (and the outing list). It counts once per outing. `src/online/results.ts`, `src/online/run_view.ts`
10. A party's Open World outing played the battle tune and no land bed (the run looked for the region on the wrong object). The land's tune and bed play. `src/online/run_view.ts`
11. After a minute and a quarter without the server (a phone in a tunnel, a server being replaced) the Online courtyard stopped trying and stayed solo until the page was reloaded. It keeps trying at the longest wait. `src/modes/courtyard_room.ts`

## For others

- `src/ui/screens/online.ts` ~line 221 (bundle I): "Kick" in the room's member list removes a member with one press, no "Are you sure" (the friend link then refuses them: "removed"), right beside "Make admin" on a phone.
- `src/game/world_game.ts` / `src/modes/world_mode.ts`: a party's outing has no Quartermaster restock, flame ride, Beacon Mast, god's gate or "try the god again" (the solo outing's Interact list; the runner has the calls, the Online view has no use for them). Only chests and the gate home were added here.
- `src/game/owner_session.ts` (generated): the owner's copy of a guest never spends the guest's Stamina and Mana (c1 play: guest Bob 84 Mana on his page, 106 on the owner's). Harmless today (the owner never refuses a guest's cast); a rule that reads a guest's resources on the owner would see them full.
- `server/src/rooms/worldHost.ts` `refusalFor`: "Enter it, or close it at the Gatekeeper" is still said when the party is full (all four seats).

## Not checked

Two real pads at once; the hosted server and Postgres; a real laptop sleep (a paused page was used: the guest came back to the courtyard, no error); Survivors card hand with the owner picking while a guest's hand is open on a pad (guests and owner each picked by key, pad and touch in turn: fine); a party that really falls (a forced KO did not stick: `_take_damage` alone does not end a fighter); the deeds board and the yards' work seen by friends (shared castle code is not in this bundle); chat or emotes (there are none); the Deep with a party.
