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
