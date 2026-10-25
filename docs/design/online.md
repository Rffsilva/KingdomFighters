# Online Versus

A 1 vs 1 match against a friend over the internet, on **rollback netcode**. Main menu: **Battle**, then **Online Versus**. It reuses Versus: the presets, rounds (first to 2 round wins), the Super gauge carried between rounds.

## Flow
1. **Host a room**: the game shows a 5-letter room code and an invite link (`...?room=CODE`). **Join with code**, or open the link, which skips straight to joining. On a phone, tapping the code field opens the browser's own text box (Godot's field doesn't reliably bring up the phone keyboard in the browser).
2. When both are in, each picks a preset or one of their own characters (Characters screen; the character is sent to the other player as one line of text, `C|` plus `CharacterSheet.to_code`, before the pick, which goes out as -1), the weapon set it starts every round with, and its gamepad controls (Arcade, Soulslike or Custom, kept on this device only), then presses Ready. The opponent's pick and weapon set are shown. The host picks the match seed and starts it. The host is **P1**, the guest **P2**.
3. The fight plays like Versus. Esc, the gamepad's Menu button or the touch Menu button opens a menu, but **the match doesn't pause**. At the end of the match: Rematch (both must ask) or leave.
4. If the other player leaves, or no packet comes for 5 seconds, the match ends with a message. If the two games ever disagree (see below), it ends too.

Online play needs the **web build** (it uses the browser's WebRTC). Desktop builds show a note.

## Connection
- **Peer to peer over WebRTC data channels**: the game data goes straight between the two browsers, so GitHub Pages (no server) is enough.
- **Signaling** (finding each other) uses **PeerJS's free public cloud server**; the host's peer id is `kf-<code>`. The PeerJS script is loaded from jsDelivr when the player opens Online Versus.
- **Tradeoff**: PeerJS's default setup has a public STUN server and a shared TURN relay with no promises. If a pair's NATs can't be punched through (some mobile networks, strict corporate networks) and the relay is busy, they can't connect. For reliable play a TURN server of our own would be needed. The PeerJS cloud server is also best effort: if it goes down, no rooms open. Self-hosting the `peer` server is a small change (the page URL can point at one: `?kf_peer_host=...&kf_peer_port=...&kf_peer_path=...&kf_peer_secure=1`).
- Two channels: **ctl** (reliable, ordered: picks, start, rematch) and **inp** (unordered: one packet per tick).

## Rollback
Code in `scripts/net/`; the game it drives is `OnlineMatch` (the sim plus the round flow).
- Each tick the local input is **delayed 2 frames**, the other side's input is **guessed** (its last walking direction and guard, never a repeated press), and the sim steps.
- Every packet repeats all the inputs the other side hasn't acknowledged (up to 40), so a lost or late packet costs nothing. When the real input of an earlier frame differs from the guess, the session **loads the state saved before that frame and plays the frames again**.
- It never plays more than **8 frames on guesses**: past that it waits. It also waits a tick when it is 2 frames ahead of where the other side should be (from the round trip time the packets measure), so two clocks don't drift apart.
- **Desync check**: every 30 frames each side sends a checksum of the confirmed state (`CombatSim.snapshot()` plus the round flow); a mismatch ends the match.
- Visual events (hit bursts, popups) come only from the newest frame of a tick, so a hit that only shows up while replaying a rolled-back frame has no burst.

## Determinism audit
The sim was already deterministic: integer math only, the only random numbers are the AI's seeded generator (`rng_state`, not used online since both sides are humans), no engine time, and the sim's state is all in `CombatSim`, `FighterState` and `ProjectileState`. Floats appear only in drawing and in reading sticks (`Facing.from_stick`, on the local side before the input is packed). Nothing needed fixing. What was added: `CombatSim.save_state()` / `load_state()` (through `StateUtil`, which copies every script variable, so a new state variable is saved without extra code).

**Rule for sim code**: a new variable on `CombatSim`, `FighterState` or `ProjectileState` is saved automatically, but it must hold only ints, strings, Vector2i, bools, resources that never change in a match, or arrays and dictionaries of those. Anything else needs `StateUtil` extended.

## Testing
`tests/test_rollback.gd` runs two sessions through a fake bad network (delay, jitter, reordering, 15% loss) and checks both end where a match with no netcode ends, that saving and loading the sim (even across a round change) resumes identically, and that a drifting peer is detected. The two-browser check is done by hand: export the web build, serve it with a local `peer` server (see the URL options above) and open two tabs.

# Online mode

The landing menu's **Online** (next to Battle and Kingdom): Kingdom mode's castle courtyard shared with friends. Up to **8 players** walk about the same courtyard, see each other's characters (look, gear, name over their head) and use the doors, the gear chest and the training pen as in Kingdom mode. The Arena is for Kingdom mode for now (its door says so); the Dungeon door's gate hall is shared (who stands in it shows in the Gatekeeper's menu), but descending is solo for now.

## Flow
1. **Online** opens a page: pick one of your characters (Kingdom's 3 slots; with none, it says to create one), then **Host a server** or type a server code and **Join with code**. An invite link (`...?world=CODE`) opens the game on this page with the code filled in; the player picks a character and joins. Web build only (desktop shows the same note as Online Versus).
2. The host's server opens: its **code** and a **Copy invite link** button stay on screen for everyone in the room, so anybody can invite. A joining player appears at the courtyard's spawn point.
3. Esc, the gamepad's Start or the touch Menu button opens the courtyard menu (2026-10-24): Resume, Controls and Leave server; the room goes on behind it (the character just stands). In the stands Esc stands up and in a duel it gives the duel up, as before. **The host's browser is the server**: when the host leaves (or its connection drops for 10 seconds) the room closes and the guests are told. A guest who leaves or goes quiet for 10 seconds is dropped; the others see them go.
4. Changing gear at the chest sends the new character to everyone. The chest opens **without pausing**: the room goes on, the character just stands there.
5. **The castle is wider than the screen** (2026-10-24): the camera follows the character sideways (`ArenaView.camera`, `center_on`; Kingdom mode scrolls too). Left of the keep's yard lies the **dueling ground**, a fenced sand yard with a gate and a **DUELS** sign, two **marks** (P1 left, P2 right) in it and a banner row along the wall. Both are in `data/kingdom/courtyard.tres` (`CourtyardLayout`: `bounds`, `duel_ground`, `duel_marks`, ...).

## Duels (2026-10-24)
Two players really fight each other on the dueling ground, with the whole fight kit.
1. A player stands on a mark and presses Use to be **ready** (Use again, or walking off, steps back). A taken mark can't be taken; a mark of Kingdom mode only says duels are fought online.
2. When both marks have a player the **host starts the duel**: a 2 round match like Versus (rounds, the Super gauge carried over), HUD with both fighters, the fighters' own characters (`CharacterSheet.to_code` is what the other side has, so both games are the same). The others in the room see "Duel: A vs B" over the ground and the two standing on their marks, and can watch the fight from the **stands**.
3. The match is a `Duel` (`scripts/net/duel.gd`): `OnlineMatch` (given the castle's arena config, its walls and fences, and the marks as start positions) on `RollbackSession`, like Online Versus. **Its packets go through the host** (`K|packet`, a star, so two guests can duel each other), which costs one more hop than Online Versus' direct link.
4. The first duelist to see the match end tells the host (`E|id`), who tells everybody. A duelist who **leaves loses**; **Esc gives the duel up** (the room stays); a duel whose packets stop for 5 seconds or whose games disagree is called off. Meanwhile the room goes on: the duelist's character just stands on its mark in everybody else's world.
5. **The stands** (2026-10-24): three wooden tiers with a red front cloth against the keep's wall, north of the ground (solid, `CourtyardLayout.stands`). Standing on the walkway in front of them (`stands_spot`) and pressing Use **takes a seat**: the character sits (no input, the room goes on) and, while a duel is under way, the view shows it, with both fighters' bars, from the start of the duel. Use or Esc stands up; the view goes back when the duel ends. How it works: the host passes each duelist's rollback packets on to everybody else too (`V|side|packet`) and a `DuelWatcher` (`scripts/net/duel_watcher.gd`) plays the same `OnlineMatch` from the two sides' confirmed inputs (the match is deterministic), a few frames behind, catching up when it falls behind. Anyone in the room can watch, seated or not is only whether the view shows it. Someone who comes in mid duel sees the next one (`D|-1|id0|id1` tells them one is going on).
6. Messages (`WorldLink`, reliable channel unless noted): `Y|mark` (stand ready, `-1` steps back), `M|id0|id1` (who is on the marks), `D|seed|id0|id1` (duel start; also sent to a player who joins during one), `E|winner|id0|id1` (the end; winner -1 for none), and, on the unordered channel, `K|packet` (to the other duelist) and `V|side|packet` (to the spectators).

## How it is built
Not rollback: nobody simulates anyone else's character for real, and a player's own character is never rewound, so walking feels the same as alone.
- **Transport**: `HubTransport` (host plus any number of guests, two channels like `NetTransport`) over PeerJS, `PeerJsHubTransport`. The host's peer id is `kfw-<code>` (so an Online Versus code never opens a world room). A star: every guest only connects to the host, who passes on what the others need. Same signaling and TURN tradeoffs as Online Versus, same `?kf_peer_*` URL options. The page says goodbye on `pagehide`, so a closed tab leaves at once.
- **`WorldLink`** (`scripts/net/world_link.gd`) is the room's protocol, with no network or engine in it. A guest says hello with its character (`CharacterSheet.to_code`); the host answers with the guest's player id and who is there, tells the others, and relays. Lobby messages go on the reliable channel; every 3 ticks (20 a second) each player sends its last **9 inputs** (repeated, so a lost packet costs nothing) and **where it stood** after them, and the host sends each guest a bundle of everyone else's latest.
- **`OnlineWorld`** (`scripts/net/online_world.gd`) puts the others into the courtyard's sim as **replicas** (`FighterStats.replica`), after the character (fighter 0) and the training dummy (fighter 1). A replica is given the inputs its player pressed (after a 4 tick buffer; a guess of "keep walking" if packets stop, stopping after 12 ticks) and is **eased onto the reported position**: half way when it is off by a little, a jump past 60 px. So walking, dodging and the whole fight kit show on everyone's screen and can't drift far.
- **Replicas are harmless**: they hit nothing, can't be hit, and nobody's attack locks onto them (they still stand in each other's way). Each player's **pen and dummy are their own**: you see a friend swing in the pen, at a dummy of their own screen. Sparring against each other is Versus.
- A player's own sim is replaced when the chest closes (`start`), so the replicas are put back where they were (`OnlineWorld.set_sim`). `CombatSim.remove_fighter` takes a leaver out and fixes the indexes the sim stores.

## On the game server (2026-10-25)
When the page has the game server's address (`?kf_server=`), Online mode uses it instead of a browser host: the server plays the host of every room, so a room survives anyone leaving and there are no NAT problems. The protocol on top is the same. See [server.md](server.md#phase-1-the-server-hosts-online-rooms-built-2026-10-25).

## Limits (Proposed, not asked)
- 8 players per server (`WorldLink.MAX_PLAYERS`); a ninth is told the server is full.
- No host migration: the host leaving ends the room.
- No chat or emotes yet.
- A duel is 1 vs 1, 2 rounds; no ranking or rewards yet.

## Testing
`tests/test_online_world.gd`: the replica rules, `remove_fighter`, joining, a full room, a bad hello, leaving and closing, quiet players, changing character, and three players walking about through a fake network with delay and 20% loss (replicas stay within 90 px while walking and exactly on their players when everyone stops), a long gap, a swing seen on another screen, marks (ready, taken, step back, both marks start the duel, joining mid duel), whole duels fought between two guests and between the host and a guest on a link with delay and 10% loss (everybody hears the same winner), a duelist leaving, spectators (the host and a guest replay the same duel and end with the same wins), a seat in the stands showing the duel in the view, and the lobby and courtyard scenes (marks, the duel in the view, giving up). The two-browser check was done with a local `peer` server and three headless Chromium tabs on a web export (join by link, names, walking, a guest leaving).
