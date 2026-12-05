// The I/O edges (next/netcode) shaped the way the ported game logic (src/game/world_link.ts) expects them:
// Godot signals as G.Signal fields, GDScript method names. Wire texts are the same as the Godot client's.
import * as G from '../gd/runtime';
import { WsHubTransport, type WsFactory } from '../../netcode/src/wsHubTransport';
import { PeerMesh } from '../../netcode/src/peerMesh';
import type { PeerLink } from '../../netcode/src/peerLink';

/** HubTransport (scripts/net/hub_transport.gd) over `WsHubTransport`. The server plays the room's host, so only the guest side exists. */
export class HubTransportAdapter {
  hosting = new G.Signal();
  connected = new G.Signal();
  closed = new G.Signal();
  failed = new G.Signal();
  peer_joined = new G.Signal();
  peer_left = new G.Signal();
  message = new G.Signal();
  constructor(public ws: WsHubTransport) {
    ws.onConnected = () => this.connected.$emit();
    ws.onClosed = () => this.closed.$emit();
    ws.onFailed = (why) => this.failed.$emit(why);
    ws.onMessage = (peer, channel, text) => this.message.$emit(peer, channel, text);
  }
  get room_code(): string { return this.ws.roomCode; }
  is_supported(): boolean { return true; }
  host(): void { this.ws.host(); }
  join(code: string): void { this.ws.join(code); }
  enter(kingdom: string, token: string): void { this.ws.enter(kingdom, token); }
  send(_peer: string, channel: string, text: string): void { this.ws.send(channel === 'ctl' ? 'ctl' : 'inp', text); }
  kick(_peer: string): void {}
  poll(): void {}
  close(): void { this.ws.close(); }
  invite_link(code: string): string {
    if (typeof location === 'undefined') return '';
    const q = new URLSearchParams(location.search);
    q.set('world', code);
    return location.origin + location.pathname + '?' + q.toString();
  }
}

/** PeerMesh (scripts/net/peer_mesh.gd) over the netcode package's `PeerMesh`. */
export class PeerMeshAdapter {
  signal_out = new G.Signal();
  packet = new G.Signal();
  constructor(public mesh: PeerMesh) {
    mesh.onSignal = (to, text) => this.signal_out.$emit(to, text);
    mesh.onPacket = (from, text) => this.packet.$emit(from, text);
  }
  static create(makeLink: () => PeerLink): PeerMeshAdapter { return new PeerMeshAdapter(new PeerMesh(makeLink)); }
  get ever_open(): boolean { return this.mesh.everOpen; }
  get my_id(): number { return this.mesh.myId; }
  set_peers(me: number, ids: number[]): void { this.mesh.setPeers(me, ids); }
  peers(): number[] { return this.mesh.peers(); }
  take_signal(from: number, text: string): void { this.mesh.takeSignal(from, text); }
  send(to: number, text: string): boolean { return this.mesh.send(to, text); }
  healthy(to: number): boolean { return this.mesh.healthy(to); }
  poll(): void { this.mesh.poll(); }
  close(): void { this.mesh.close(); }
}

export type { WsFactory };
