# next/netcode

TypeScript port of the client netcode I/O edges (same wire strings as `scripts/net/`).

Done and tested (`npm test`, `npm run typecheck`):
- `netInput.ts`, `rollbackSession.ts`: input packing and duel rollback (to be replaced by the game-logic thread's transpiled versions).
- `peerLink.ts` (`RtcPeerLink` over a browser RTCPeerConnection, Godot's signal texts), `peerMesh.ts`.
- `wsHubTransport.ts` (room websocket), `accountClient.ts` (S| requests with the wake retry, `errorText`).
- Tested against the Node gateway in `next/server`.

Not yet: WorldClient, OwnerSession and the games (the game-logic thread transpiles scripts/net with goldens), Node WorldHost wiring to them.
