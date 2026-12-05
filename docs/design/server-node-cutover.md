# Node server: cutover and rollback runbook

Status 2026-12-05: built and tested, NOT deployed. Nothing here runs until Ricardo says "release the server". `live` is not touched by the migration threads.

## What is the same
Same Fly app (`kingdom-fighters-server`), region `ams`, volume `kf_data` at `/data`, port 8080, TCP check, SIGINT stop, `idle_exit=10` (the server stops itself after 10 idle minutes, Fly starts it on the next connection), the `~` keep-alive and the ping every 20 s. Same wire messages and the same JSON files (`accounts`, `kingdoms`, `vault_N`, `runs_N`, `bank_CODE`, `realm_CODE`, `dungeon_saves_*`), written by temp file and rename. Passwords made by the Godot server log in (tested with a Godot-made fixture).

## What differs
- 256 MB machine instead of 512 MB (`next/server/fly.toml`), grace period 10 s instead of 40 s (boots in under a second).
- Two bundles: `dist/server.cjs` (117 KB, rooms, accounts, vault, cloud save; realm ops answer "unavailable") and `dist/server.game.cjs` (`npm run build:game`, 1.1 MB: adds the ported Kingdom rules for every `realm_*` op, the siege/attack/defence kits and the exact game vault codec). The game bundle needs the exported game data (`npm run data` in next/, `gamedata=DIR`), so shipping it means putting that data in the image (the Dockerfile builds the plain server today). Rewards are paid by the game locally, the server only stores.
- Party and duel netcode runs between clients; the Node server only relays (owner datagrams, direct-link signals), as the Godot server did.

## Before the cutover (no production touched)
1. Copy production data: `fly ssh sftp get -R /data ./data-copy` (read only).
2. `next/server/tools/staging.sh ./data-copy 8080` starts the Node server on a COPY. Point a web build at it with `?kf_server=ws://127.0.0.1:8080`. Sign in with a real account, open the Kingdom page, enter a Kingdom, walk the courtyard with two browsers, run a dungeon descent.
3. `python3 next/server/tools/godot_vs_node.py <godot>` runs Godot's `test_game_server` as a client against the Node server (last run: all passed, only the Gateway-object checks are skipped and the spawn is the courtyard's).
4. CI (`.github/workflows/next-server.yml`): typecheck, tests, bundle, then a Docker build and a smoke test of the image. It never deploys.

## Cutover (when Ricardo says go)
1. Tell players: the server restarts once; characters are on their devices and in the vault.
2. Back up the volume: `fly volumes snapshots create <volume id>` and `fly ssh sftp get -R /data ./backup-$(date +%F)`.
3. Deploy the Node image to the same app: from `next/server`, `fly deploy --config fly.toml` (the config there builds `next/server/Dockerfile`). Do NOT use the repo's `deploy-server.yml` path at the same time.
4. Check: `fly logs` shows `room server listening on port 8080` and `saving accounts and Kingdoms in /data`; sign in on the web build; a vault sync; open a Kingdom room.
5. Watch the first idle sleep and wake (10 minutes empty, then connect): the first connection must succeed within the client's 30 s retry.

## Rollback
The data files are unchanged in format, so rollback is a redeploy of the Godot image:
1. `fly deploy --config fly.toml` from the repo root (the Godot config, `Dockerfile.server`), or re-run the Deploy workflow on the `live` branch.
2. If a file was damaged: stop the app, restore the volume snapshot taken in step 2, start it again.
Rollback needs nothing converted back: the Node server writes the files the Godot server reads.

## Open before a real cutover
Realm ops and exact vault codec (waiting on the ported game logic wiring), a real Docker build of the image (CI does it; no daemon in the cloud session), a load check with 8 clients, and Ricardo's hand-check of two real browsers.
