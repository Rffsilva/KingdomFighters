# Batch 3, bundle D: shell, input, sound, saves, Online and the Node server

Fixes (each has a test in `test/client/batch3_d.test.ts` or `server/test/batch3_d.test.ts` unless marked look-only):

1. After an Online run ended, the old run's keyboard reader stayed alive and ate the keys of the Online menu (letters, Space, Enter in forms). It is taken away when the run view stops. (`src/client/input.ts`: `Input.dispose`; `src/online/run_view.ts`)
2. Typing a name, email or code in any text box also walked the fighter and had its keys swallowed. Keys typed in a text box are no longer play input. (`src/client/input.ts`: `typesText`)
3. On a Mac a key pressed with Cmd never sends its release, so the fighter kept walking. Keys pressed with Cmd are not taken. (`src/client/input.ts`)
4. A late first press after a run ended woke the closed sound and opened one more audio context (the browser allows only a few). A closed sound stays closed. (`src/client/audio.ts`)
5. A sound bank that failed to download threw an unhandled error in the background, and a cut-off one threw out of the first key press that woke the sound. Both are caught: the game plays on without effects. (`src/client/audio.ts`)
6. On iPhone and iPad, a call or alarm left the sound "interrupted" and it never came back. It is resumed like a suspended one, also when the tab is shown again. (`src/client/audio.ts`)
7. One dropped connection while an art pack downloaded left that pack failed for the whole session and gave up on every name in it (fighters and floors stayed empty until reload). The pack is asked for again after four seconds, and its names are not marked missing. (`src/client/assets.ts`)
8. A character was saved into whichever slot was active at that moment, not the slot it was read from: with another tab or the launcher on another character, the save overwrote that other character. A save now goes back to its own slot. (`src/client/local_save.ts`)
9. A player whose sign-in had ended could not sign in again with the right password ("Your sign-in ended") until the page was reloaded: the dead token travelled with the login. Login and register send no token, and a refused resume forgets it. (`src/online/client.ts`, `src/online/session.ts`)
10. The room page showed an old refusal ("Stand in the gate hall to go down.") after a good start, because it read the latest refusal ever. It shows only a refusal that came after the ask. (`src/online/session.ts`)
11. "Setting off..." stayed on the room page after the run was over (look-only). (`src/ui/screens/online.ts`)
12. One bad or late message, or one broken room tick, threw out of the socket or the 60-a-second timer and took the whole server (every Kingdom's room) down. Messages and room ticks are guarded (a failing room is closed, the others go on), and the process logs uncaught errors and goes on. (`server/src/gateway.ts`, `server/src/main.ts`)
13. A request that was not a JSON object got no answer at all, so the client waited ten seconds for "could not reach the server". It is answered "invalid". (`server/src/gateway.ts`)
14. A character update that was not a character was still passed to every other player in the room. Only a readable one is passed on. (`server/src/rooms/worldHost.ts`)
15. Stopping the server (a deploy, Fly's stop) waited for every client to finish the closing handshake; a client that never answered held it up past the kill time, and the last saves were lost. Clients are cut after 1.5 s. (`server/src/gateway.ts`)
16. A saved vault missing its chest or roster made every later ask of it throw (bank, vault save). It is read with an empty one. (`server/src/serverState.ts`)

## For others
- `test/online/realm.test.ts` line 21: `tsc --noEmit -p .` reports `'gold.realm' is of type 'unknown'` (already on main before this batch; not in my files).
- `netcode/src/accountClient.ts` `errorText`: server errors `not_found`, `bank_full`, `armory_full`, `too_many`, `empty`, `invalid_run`, `server_error`, `unknown_op` show as "Something went wrong (code)". Needs plain sentences.
- `server/src/serverState.ts` `kingdoms` op never sends an `online` count, so the Kingdoms page never shows "N online" (it shows "Enter"). A feature gap, not fixed.

## Not checked
- Pad and touch behaviour of the room page in a real phone browser (read only). Reading found no defect in `touch_layout.ts` at 844x390.
- The Online focus-after-redraw of the room page was probed in Chromium and holds (focus stays on the door button), so it is not a fix.
- Cloud-save "stale" push replaces the local copy by design (the vault test asserts it); not changed.
