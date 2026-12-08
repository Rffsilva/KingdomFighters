# Batch 3, bundle D, round 2: shell, input, sound, saves, Online and the Node server

Housekeeping (not counted): `test/online/realm.test.ts` typing fixed; `tsc --noEmit -p .` is clean.

Fixes (tests in `test/client/batch3_d2.test.ts` or `server/test/batch3_d2.test.ts` unless marked look-only):

1. Eight server refusals (not found, Bank full, Armory full, too many, nothing to do, run could not be counted, server error, unknown request) showed "Something went wrong (code)". Each has a plain sentence. (`netcode/src/accountClient.ts`)
2. A player opening the Kingdom in two windows (a second tab, a refreshed page) had the two windows kick each other out for ever: each one entered again and hung up on the other. The window that is replaced is told so, stops and says "This account entered the Kingdom from another window". (`server/src/gateway.ts`, `netcode/src/wsHubTransport.ts`, `src/online/session.ts`, `src/ui/screens/online.ts`)
3. A member removed from the Kingdom (or whose account was disabled, or whose sign-in ended) spent a minute on "Trying again" and was then told only "Connection lost". The server's close reason and its refusal now end the tries at once with the real reason ("You are no longer in this Kingdom."). (same files)
4. A room that failed on the server (closed after an error) left its players connected to nothing: they sat in an empty room that answered nobody. They are now hung up on, so their page enters again by itself. (`server/src/gateway.ts`)
5. A page whose game data did not download (dead connection, 404) or whose graphics did not start showed a stack trace, or for a hung download "Loading the game data..." for ever. It now shows a sentence and a "Try again" button, and the data download gives up after 90 s. (`src/client/boot.ts`, `src/client/shell.ts`)
6. On a phone, a touch the page lost without its release (the window lost focus, a call, the finger capture taken away) left the stick locked: every later touch on the left half was ignored until reload. The stick and the buttons are freed on lost capture and on focus loss. (`src/client/input.ts`; no test, needs a touch DOM)
7. A name with a tab, a carriage return, a line separator or a right-to-left override (player, guest or Kingdom) was kept as typed and broke or flipped the lines it stood in. Control and direction characters are turned into spaces. (`server/src/kingdomBook.ts`)
8. A saved accounts or Kingdoms file that was cut off was read as empty and the next save wrote over it, with every account gone and no copy left. The unreadable file is first copied beside itself (`name.json.unreadable-<time>`). (`server/src/store.ts`)

## For others
- `src/modes/courtyard_room.ts` lines 98 and 121: the courtyard's room retries a refused entry for ever ("You are not in that Kingdom", "Sign in again"); the same final-refusal and close-reason rule as item 3 applies (`room.enter` rejects with the server's text; `room.transport.ws.closeReason` is "replaced" or "removed").
- `src/client/roster.ts` `readRoster`: a stored roster that cannot be parsed reads as empty, and the next `writeSave` writes over it (not read in full; check that the unreadable text is kept before it is replaced).
- `src/online/vault_sync.ts` (owned by me, left on purpose): a send that finds the server ahead replaces the whole local copy (`push`, "stale"), so a character made on this device since its last sync is lost unless the server has it too. `meet` merges and asks in that case; `push` could do the same. The test `vault_sync.test.ts` "a send that finds the server ahead takes the server's copy" asserts the current behaviour, so it needs a decision.

## Not checked
- Two real browsers on a local server (tab closed mid-run, server restart mid-session, friend link twice, guest upgrade): read and covered with in-process clients only; no Chromium run.
- A non-standard gamepad mapping: the code reads indices as the standard layout for any pad (no `mapping` check); not changed without a real pad.
- Sound after ten scene changes, hidden tab, volumes at zero: read only; callers catch the music promises, nothing found.
- A server `kingdoms` call fuzzed with missing, huge, negative and wrong-type fields on every op: no throw found.
