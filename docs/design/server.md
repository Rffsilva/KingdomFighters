# Server-hosted Kingdoms

Online Kingdoms move from "the host's browser is the server" (see [online.md](online.md#online-mode)) to **servers that run on their own**, with accounts and saves in a database. This page holds what the user decided (2026-10-25), the architecture and the plan. Status: **phase 0 and phase 1 built** (the measurements and the server skeleton; the server hosts Online rooms). No hosted server yet, so the game still uses the browser-hosted rooms until an address is set.

## What the user decided (2026-10-25)
- **Kingdoms live on a server that any player can connect to.** A player can **create a Kingdom** and **invite people** to it. The Online page lists **your servers**: join one or create a new one. After joining, you **pick the character** that joins.
- **Roles**: every member is a **Kingdom admin** or a **player**. Admins invite players and kick them out; players can't. (_Proposed_: whoever creates a Kingdom is its first admin, an admin can make others admins, and a Kingdom always has at least one admin.)
- **Accounts** (changed 2026-10-25, first Discord, then email): **email and password**, a lost password recovered with a recovery key or a mailed code, and **by access invite only** for now: the user gives an access link to the people he wants as alpha testers. **Kingdoms have their own invites** (a Kingdom invite code), a different thing: anyone with an account can make a Kingdom and its admins invite people who already have an account.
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
1. **Dedicated host for the courtyard** (built, below): `WsHubTransport`, `Gateway`, and `WorldLink` in dedicated mode; rooms with codes; no browser host.
2. Accounts and saves: email and password accounts (access invites), recovery, Kingdoms with members and roles (admin invites and kicks), characters and the account chest in the database, the server stops accepting a client-declared character.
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

## Phase 1: the server hosts Online rooms (built 2026-10-25)
- **One WebSocket per player** to the server. The first text asks for a room: `G|CREATE` (the server makes a 5-letter code) or `G|JOIN|CODE`; the answer is `G|OK|CODE` or `G|ERR|why` (a refused connection is kept open a few ticks so the answer arrives). From then on a text is `c` (reliable channel) or `i` (unordered channel) followed by the same message `WorldLink` always used, so **the courtyard, the marks, the duels and the stands work unchanged**. A WebSocket is one ordered stream, so both channels share it.
- **`WorldLink` in dedicated mode** (`character` null): the server is the host with **no player 0**: it passes on everybody's state, decides marks and duels, drops quiet players, and calls `tick_room()` every tick. Every player, the creator too, is a guest with an id from 1.
- **`Gateway`** (`scripts/server/gateway.gd`) holds the rooms (up to `MAX_ROOMS`, 100) and ticks them at 60 Hz from `server_main.gd` (`mode=rooms`, the default); a room that stays empty for 30 seconds closes; a connection that asks for nothing for 10 seconds is dropped.
- **Client**: `WsHubTransport` (`scripts/net/ws_hub_transport.gd`) is a `HubTransport`, so `WorldLink` and the courtyard don't change. `ServerEndpoint` decides which transport Online mode uses: the server's when its address is known (`?kf_server=wss://host` on the page, `--server=ws://host:port` in a desktop build, or `ServerEndpoint.DEFAULT_URL` once there is a hosted server), else the browsers hosting each other over PeerJS as before. The invite link keeps `?kf_server=`.
- **What it changes**: no NAT or TURN problems, a room survives any player leaving (no "the host left"), and desktop builds can play Online too. **What it doesn't yet**: the client still sends its own character (`H|code`, `U|code`) and its own position: accounts, saved characters and the authoritative sim are phases 2 and 3. There are no Kingdoms (members, admins) yet either: a room is a code that anyone with it can join.
- Tests: `tests/test_game_server.gd` (real WebSockets on loopback: create, join, unknown code, seeing each other, walking passed on, a duel, leaving, an empty room closing). `tools/room_probe.gd` checks a running server end to end (`-- url=ws://127.0.0.1:8080`); it passed against the exported Linux server.

## Hosting on Fly.io (2026-10-25)
The user has a Fly.io account. The cloud sandbox can't reach Fly, so **GitHub Actions deploys**: `.github/workflows/deploy-server.yml` runs on pushes to `main` that touch the server's code or data (and by hand): it builds the Linux Server export, runs the server tests, starts the export and checks it with `tools/room_probe.gd`, then `flyctl deploy` (`fly.toml`: app `kingdom-fighters-server`, Amsterdam, one `shared-cpu-1x` machine with 512 MB that never stops; `Dockerfile.server` copies the export into `debian:bookworm-slim`). Fly terminates TLS, so clients open `wss://kingdom-fighters-server.fly.dev` (`ServerEndpoint.DEFAULT_URL`, to be set once it is live). **One-time setup by the user**: create the app (`fly apps create kingdom-fighters-server`, or another name and change `fly.toml`), create a deploy token (`fly tokens create deploy -a kingdom-fighters-server`) and save it as the GitHub repository secret `FLY_API_TOKEN` (Settings, Secrets and variables, Actions); never paste it in a chat. Without the secret the workflow builds and tests but skips the deploy. A shared 512 MB machine costs a few dollars a month on Fly (check current pricing).

## Accounts and invites (built 2026-10-25, phase 2)
The user dropped Discord ("I don't know how to build discord apps ... an email and password form that you can recover in case you lost it") and then separated the two kinds of invite ("anyone that wants to play the online mode will need an account. This is reserved for people I want to give access to my game for now, like alpha testers. The Kingdoms then it's a system inside of online, and that will have other type of invite codes"). Built in `scripts/server/` and `scripts/game/kingdoms_screen.gd`.
- **Two kinds of invite**, both expiring and used once (`ServerRules`, `data/server_rules.tres`; saved in the Kingdom book):
  - **Access invite**: a long token in a link (`?access=TOKEN` on the game's page), made by the **server owner** only (the first account) on the Online page's "Access to the test" page. Valid 14 days, one person. It is the only thing that lets someone make an account. The owner also sees the accounts there and can disable one.
  - **Kingdom invite**: a short code (`ABCD-EFGH`, 8 letters and digits without look-alikes), or a link `?join=CODE`, made by an **admin of that Kingdom** (at most 20 open per Kingdom, 20 a day per account). Valid 7 days, one person, adds an existing account to the Kingdom as a **player**. A player without an account has to get an access link first; a code in the link is kept and used after sign-up.
- **Accounts**: an email (the login, kept in lower case), a password (at least 8 characters, kept as a salted chain of 20,000 HMAC-SHA256 rounds, `Passwords`; never the text) and a name others see. Several wrong passwords lock an email for 10 minutes (5 tries). Sign-ins are tokens kept 90 days on the device (`user://session.cfg`, per server address) and renewed on use; a new password ends all of them.
- **Roles**: unchanged. Anyone with an account makes up to 5 Kingdoms and owns them; the owner is an admin who can't be kicked or leave; admins make Kingdom codes and kick players; only the owner promotes or removes admins.
- **Recovery** (both): at sign-up and after every reset the player is shown a **recovery key** (16 letters in groups of four, shown once; only a hash is kept) which sets a new password with `recover`, and a **mailed code** (`forgot`, then `reset`: 8 letters and digits, valid 30 minutes, one mail every 2 minutes per email, the same answer whether or not the email has an account) when the server can send mail. Mail goes through **Brevo's** API (`BrevoMailer`; free: 300 a day, one verified sender address, no domain). Without it the server says so (`no_mail`) and the recovery key is the way.
- **The first account**: when no account exists the server prints a **bootstrap access link** in its log at start (`fly logs`, or the app's Live Logs in the Fly dashboard; the link already carries `?kf_server=`); the first person to use it becomes the server owner.
- **Protocol**: in account mode the first text of a connection is `S|<json>`, a request `{"op": ..., "token": ...}`, answered by `S|<json>` (`{"ok": true, ...}` or `{"ok": false, "error": code}`; 20 requests per connection). Without a sign-in: `register` (access invite, email, name, password), `login` (email and password, or a saved token), `recover`, `forgot`, `reset`, `invite_info` (what an invite is: `type` access or kingdom). Signed in: `kingdoms`, `create_kingdom`, `delete_kingdom`, `members`, `make_invite` (a Kingdom code), `invites`, `revoke_invite`, `join` (a Kingdom code), `kick`, `set_role`, `leave`, `change_password`, `logout`; owner only: `make_access`, `access_invites`, `revoke_access`, `accounts`, `disable`. **`{"op":"enter","token","kingdom"}` enters a Kingdom's room**, after which the connection speaks the room protocol of phase 1; the room is the Kingdom's (its code is the Kingdom's code), a kicked player is dropped from it at once, deleting a Kingdom closes it. The old `G|CREATE` / `G|JOIN` are refused in account mode (`accounts=0` keeps phase 1's anonymous rooms for tests).
- **Server arguments and settings**: `port=`, `data=` (default `/data` when that folder exists, else `user://server-data`), `accounts=0`. Mail: environment variables `BREVO_API_KEY`, `MAIL_FROM` (the sender address verified in Brevo) and optionally `MAIL_FROM_NAME`.
- **Fly**: the saves live on the volume `kf_data` mounted at `/data` (`fly.toml` `[mounts]`). One-time: `fly volumes create kf_data --region ams --size 1 -a kingdom-fighters-server`. Optional, for the mailed code: a free Brevo account, a verified sender address, an API key, then `fly secrets set BREVO_API_KEY=... MAIL_FROM=... -a kingdom-fighters-server`. A Fly volume belongs to one machine, so keep one machine.
- **Client**: `AccountClient` sends one request on a short-lived WebSocket; `AccountSession` keeps the sign-in and reads `?access=` / `?join=`; `KingdomsScreen` is the pages (sign in, create an account, forgot, recovery key, your Kingdoms with a field for a Kingdom code, a Kingdom's page with members, kick, promote, leave, delete and "Make an invite code", and the owner's access page); `OnlineMode` shows them first whenever the server's address is known (`?kf_server=` or `ServerEndpoint.DEFAULT_URL`), then the character, then `WsHubTransport.enter`. In a Kingdom's room the invite button makes a Kingdom code link for admins and is hidden for players. Without a server address Online mode is the browser-hosted PeerJS room as before.
- Tests: `tests/test_accounts.gd` (passwords, the books, both invites, roles, expiry, lockout, recovery by key and by mailed code, saving), `tests/test_kingdom_server.gd` (real WebSockets: registering, rooms, rights, kicking), `tests/test_kingdoms_screen.gd` (the pages, button by button, against a real server), `tests/test_online_kingdoms.gd` (Online mode: saved sign-in, Kingdom, character, entering the room, the invite button for an admin and not for a player).
- Not done: changing a password from a page (the `change_password` op exists), an owner's way to enable a disabled account or to make another account an owner, sign-in rate limits by address (only by email), emails confirmed by a link.

## Where the saves live (updated 2026-10-25)
With the budget (free to about $10 a month) and one EU machine, the first store is **files on a Fly volume** (about $0.15 a month for 1 GB, with daily snapshots) behind a save interface: accounts, Kingdoms with members and roles, characters, the account chest, written atomically on each change. It needs no second service, replaces the Supabase plan for now, and is fine for hundreds of accounts. The catch: a volume belongs to one machine in one region, so **multi-region later means moving to a real database (Postgres)**; the save interface is there for that.

## Built so far (phase 0)
- `scripts/server/ws_server.gd` (`WsServer`): a WebSocket server over `TCPServer` and `WebSocketPeer.accept_stream`, ids per client, text messages.
- `scripts/server/server_main.gd`, `scenes/server_main.tscn`: the server's entry (the main scene of the "dedicated_server" feature in `project.godot`): `mode=echo` (default) or `mode=bench`, `port=`.
- Export preset **Linux Server** (`export_presets.cfg`, output `build/server/kf-server.x86_64`, about 109 MB for now: the data and audio come along; slimming it is for later).
- `tools/server_bench.gd` / `tools/server_bench.tscn`, `tools/ws_ping.gd`, `tests/test_ws_echo.gd`.

Run: `godot --headless --path . --export-release "Linux Server" build/server/kf-server.x86_64` (needs the Linux x86_64 export template), then `./build/server/kf-server.x86_64 --headless -- port=8080` (`mode=rooms` is the default; `mode=echo` is the echo server). The release template ignores `--script` and scene paths, so the benchmark runs as `-- mode=bench ticks=1800 swarm=1` (also `level=`, `party=`, `rooms=`, `walls=`, `enemies=`). In the editor binary: `godot --headless --path . res://tools/server_bench.tscn -- ticks=900`.

## Open
- Which host: Fly.io (shared CPU, EU region) fits the budget; check its current pricing and free allowance before committing. The sim wants a dedicated core for dungeon rooms.
- The Fly volume, the `FLY_API_TOKEN` secret and, for the mailed code, a Brevo account: the user's.
- Whether a Kingdom is one persistent room (the courtyard) or the account's whole castle; and what "your servers" stores (_Proposed_: a Kingdom has a name, an owner, members with roles, and its courtyard).
