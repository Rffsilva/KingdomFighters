# Server-hosted Kingdoms

Online Kingdoms move from "the host's browser is the server" (see [online.md](online.md#online-mode)) to **servers that run on their own**, with accounts and saves in a database. This page holds what the user decided (2026-10-25), the architecture and the plan. Status: **phase 0 built** (the measurements and the server skeleton); nothing else yet.

## What the user decided (2026-10-25)
- **Kingdoms live on a server that any player can connect to.** A player can **create a Kingdom** and **invite people** to it. The Online page lists **your servers**: join one or create a new one. After joining, you **pick the character** that joins.
- **Roles**: every member is a **Kingdom admin** or a **player**. Admins invite players and kick them out; players can't. (_Proposed_: whoever creates a Kingdom is its first admin, an admin can make others admins, and a Kingdom always has at least one admin.)
- **Accounts**: **Discord** login for now, **by invitation only** (no open sign-up yet).
- **Start fresh**: local characters and chest are not imported.
- **Hosting**: free if possible, up to about **$10 a month** for now; **EU** first, more regions later.
- **Authority**: server-authoritative, as proposed below.
- **Online Versus** can be changed later (it stays peer to peer for now).

## Architecture (agreed)
1. A **dedicated Godot headless server** (a Linux export of this project, preset "Linux Server") runs the same `CombatSim` for every room and dungeon. No second implementation of the rules.
2. **Server-authoritative, input-sequenced**: clients send only inputs; the server steps the sim at 60 ticks per second and owns outcomes, loot, XP, gold and every saved value. Clients predict and roll back (`RollbackSession`); on a mismatch the server sends a state snapshot (`CombatSim.save_state`).
3. **WebSocket** first (`WsServer`, plain `ws://` behind a proxy that does TLS, so clients open `wss://`), behind the same text interface as `HubTransport` so WebRTC can replace it later.
4. **Accounts, Kingdoms (members and roles) and characters in a database**, behind a save interface so the game still runs without a server.
5. Deploy: the server export is built from the same commit as the Pages client; client and server compare a **build id** on connect.

## Phase plan
0. **Spike** (built, below).
1. Dedicated host for the courtyard: a `WsHubTransport` and the server playing `WorldLink`'s host role; Kingdom rooms with codes; no browser host.
2. Accounts and saves: Discord login (invite list), Kingdoms with members and roles (admin invites and kicks), characters and the account chest in the database, the server stops accepting a client-declared character.
3. Authoritative courtyard sim (clients send inputs, replicas become real fighters).
4. Dungeon runs on the server (seed, instance, chest rolls, rewards, replays).
5. Duels and Versus on the server (optional).
6. Operations: backups, metrics, rate limits, regions.

## Phase 0 results (2026-10-25)
Machine: 4 vCPU Intel Xeon 2.8 GHz (the cloud sandbox), Godot 4.7.1. `tools/server_bench.gd` plays a crypt level with 4 AI-driven players (the presets) against the dungeon's goblins, tick by tick.

| Run | Per tick (mean / p99) |
|---|---|
| Before: 4 players + 50 goblins, editor binary | 25 ms / 43 ms |
| After the sim fixes below, editor binary | 13 ms / 24 ms |
| After, **release server export** | **11.6 ms / 20.8 ms** |
| 4 players alone | 0.9 ms |
| 4 players + 10 goblins | 4.3 ms (before the fixes) |

A 60 Hz tick has 16.7 ms. Reading:
- **A tick costs about 0.2 ms per fighter** after the fixes (it was 0.4). A courtyard of 8 players is about 1.5 ms; a dungeon room with a party of 4 and 15 awake enemies is about 4 ms. So **about 3 to 4 dungeon rooms per core** at the mean, fewer at the p99. That fits a small start (tens of players) but not many dungeon rooms on one cheap core.
- **Sim fixes made** (same results: the final state checksum of the same run is identical before and after, and all tests pass): the separation pass read each fighter's radius through reflection for every pair, the wall check called a function and re-read the radius for each of 61 walls for each fighter, and each fighter looked itself up in the fighter list twice per tick. Radii are now read once, walls far from a fighter are skipped without a call, the index is passed in.
- **Still slow**: the Enemy AI (`think`, about 3 ms for 54 fighters) and the O(n²) separation (about 3 ms). **Idle enemies cost as much as awake ones**: the sim runs every fighter every tick. For dungeons, enemies should only join the sim when their room wakes up (the generator already has trigger types), or the sim needs a dormant state.
- `CombatSim.snapshot()` + `save_state()` takes about 16 ms for 54 fighters. The server doesn't need it every tick; do the desync checksum rarely or on demand and keep it off the tick path.
- **The sim has no teams**: `nearest_opponent` picks the nearest non-KO fighter, so enemies target each other as well as players. A dungeon needs a team or faction (enemies never attack enemies) before it can be played.
- A WebSocket server in the Linux export works (`WsServer`, `tests/test_ws_echo.gd`; `tools/ws_ping.gd` measures round trips to a running server: about 7 ms median on loopback, which is mostly the 60 fps polling of both ends).

## Built so far
- `scripts/server/ws_server.gd` (`WsServer`): a WebSocket server over `TCPServer` and `WebSocketPeer.accept_stream`, ids per client, text messages.
- `scripts/server/server_main.gd`, `scenes/server_main.tscn`: the server's entry (the main scene of the "dedicated_server" feature in `project.godot`): `mode=echo` (default) or `mode=bench`, `port=`.
- Export preset **Linux Server** (`export_presets.cfg`, output `build/server/kf-server.x86_64`, about 109 MB for now: the data and audio come along; slimming it is for later).
- `tools/server_bench.gd` / `tools/server_bench.tscn`, `tools/ws_ping.gd`, `tests/test_ws_echo.gd`.

Run: `godot --headless --path . --export-release "Linux Server" build/server/kf-server.x86_64` (needs the Linux x86_64 export template), then `./build/server/kf-server.x86_64 --headless -- mode=echo port=8080`. The release template ignores `--script` and scene paths, so the benchmark runs as `-- mode=bench ticks=1800 swarm=1` (also `level=`, `party=`, `rooms=`, `walls=`, `enemies=`). In the editor binary: `godot --headless --path . res://tools/server_bench.tscn -- ticks=900`.

## Open
- Which host: Fly.io (shared CPU, EU region) fits the budget; check its current pricing and free allowance before committing. The sim wants a dedicated core for dungeon rooms.
- The Discord application (a client id and secret kept as server secrets) and the invite list: how invites are issued (Discord server membership, an invite code, or an allow list of Discord ids).
- Whether a Kingdom is one persistent room (the courtyard) or the account's whole castle; and what "your servers" stores (_Proposed_: a Kingdom has a name, an owner, members with roles, and its courtyard).
