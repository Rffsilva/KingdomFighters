# Bug batch 4, bundle D: Online, shell, sound (played in two real Chromium pages against a local Node server)

1. Hidden forms showed for everybody: the sign-up fields and recovery box on the sign-in page, and the "Keep this account" card for players who already have an email (`.col` set `display:flex`, which beat `hidden`). `src/ui/screens/online.ts`
2. "Connection won back." stayed on the room page for the rest of the visit. It now leaves after four seconds. `src/online/session.ts`, `src/ui/screens/online.ts`
3. A non-number in a gift or a Renown ask ("abc", an object) turned the Kingdom's treasury and the player's saved gold into NaN (gone for good). The same for every whole-number field of the realm asks (hire, build, work strokes, ...). Now refused as invalid. `server/src/game/gameRealm.ts`
4. On a phone an Online run had no Menu button, so a player could not leave it (nor the "Connection lost" card). A round menu button was added; tap it twice to leave. `src/online/run_view.ts`, `src/client/input.ts`
5. The loading bar flashed for a pack that arrived at once (the bar showed on the first pack, before the quarter second). `src/client/loading.ts`
6. "1 members" on the Kingdoms page. `src/ui/screens/online.ts`
7. Online runs played the title's tune and no place sound; they now play the floor's track and bed, the Survivors act's, the siege's, the land's. `src/online/run_view.ts`
8. An Open World outing's XP and coins were lost when the tab was closed or sent to the background; they are banked then (once, never twice). `src/online/run_view.ts`
9. online.html showed an empty page while loading and a raw "Online needs the data bundle: Error..." when the data failed; it now says "Loading the game data..." or a sentence with Try again. `src/online/page.ts`
10. After every run the room listened to the link twice (refusals, said lines, duel results and started runs were heard and kept twice, growing each run). `src/online/client.ts`
11. The members list in the room was drawn once: a friend who joined never showed (so no Kick button for them), and a left friend stayed. It is asked for again when someone walks in or out. `src/ui/screens/online.ts`
12. If the art manifest download dropped once, the whole session drew no art (every name was looked for as a loose file). It is asked for again, twice. `src/client/assets.ts`
13. The door buttons and "Go together" were rebuilt every half second, so the pad and keyboard focus jumped to another button (Go together to Survivors). They are only redrawn when the gate changes; the count text updates in place. `src/ui/screens/online.ts`
14. On a friend link, a second press of Join after the room could not be entered made one more guest account each time. It goes on with the guest already made. `src/online/menu.ts`

Tests: `test/online/batch4_d.test.ts` (items 10, 12), `server/test/batch4_d.test.ts` (item 3). The rest was checked in Chromium (two and three pages).

## For others
- A kicked member can walk straight back in with the Kingdom's standing friend link (the link stays valid). Needs a design answer: a ban list, or a new link on kick. `server/src/kingdomBook.ts` (friendLink / redeem).
- Signing out and in as another account in the same browser keeps the first account's characters in local storage; the next vault sync merges them into the second account's vault ("first meeting"). `src/online/vault_sync.ts`, `src/online/session.ts` signOut (a design choice: ask or clear on sign-out).
- An Online run is stepped from `requestAnimationFrame`: a hidden tab (owner on a phone in the background) stops stepping the party's game. Needs a timer fallback in `run_view.ts` (not tried: it changes the pace of the owner session).
- A Survivors run that ended early online says "Nothing was paid." (solo says "Survive 5 minutes to bring loot home."). `src/online/results.ts`.

## Not checked
- Browser Back and Forward across a slow network with a page half loaded; a real pad (mocked pads only in batch 3); Safari.
- Deeds board with two members' deeds from a real boss kill (a deed was written by the ask only).
