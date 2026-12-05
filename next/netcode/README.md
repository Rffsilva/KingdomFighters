# next/netcode

TypeScript port of the client netcode (same wire strings as `scripts/net/`).

Done: `netInput.ts` (input packing), `rollbackSession.ts` (duels / rollback fallback), tested over a lossy, late fake link.
Not yet: PeerLink/PeerMesh/WebRTC, WorldClient (guest side of WorldLink), AccountClient, OwnerSession and its game glue
(needs the sim port; `RollbackGame` is the interface it will drive).

`npm test`, `npm run typecheck`.
