import type { PeerLink } from "./peerLink.js";

interface Entry { link: PeerLink | null; age: number; quiet: number; wait: number; offered?: boolean }

const MAX_EARLY = 40;

/** The direct links of one player to the others of its party or duel (scripts/net/peer_mesh.gd). No network in here: links come from `makeLink`. */
export class PeerMesh {
  openTimeoutTicks = 600;
  quietTicks = 30;
  retryTicks = 1800;
  myId = -1;
  everOpen = false;
  /** A text for player `to`, to be carried by the room. */
  onSignal: (to: number, text: string) => void = () => {};
  /** A packet that came straight from player `from`. */
  onPacket: (from: number, text: string) => void = () => {};
  private links = new Map<number, Entry>();
  private early = new Map<number, string[]>();

  constructor(public makeLink: () => PeerLink) {}

  setPeers(me: number, ids: number[]): void {
    this.myId = me;
    for (const id of [...this.links.keys()]) if (!ids.includes(id)) this.drop(id);
    for (const id of [...this.early.keys()]) if (!ids.includes(id)) this.early.delete(id);
    for (const id of ids) {
      if (id !== me && id >= 0 && !this.links.has(id)) {
        this.begin(id);
        const waiting = this.early.get(id) ?? [];
        this.early.delete(id);
        for (const t of waiting) this.takeSignal(id, t);
      }
    }
  }

  peers(): number[] { return [...this.links.keys()]; }

  private begin(id: number): void {
    const link = this.makeLink();
    this.links.set(id, { link, age: 0, quiet: 0, wait: 0 });
    link.onSignal = (t) => this.onSignal(id, t);
    link.onMessage = (t) => {
      const e = this.links.get(id);
      if (e && e.link === link) { e.quiet = 0; this.onPacket(id, t); }
    };
    // The lower id speaks first, so the two never both offer.
    link.start(this.myId < id);
  }

  private drop(id: number): void {
    this.links.get(id)?.link?.close();
    this.links.delete(id);
  }

  takeSignal(from: number, text: string): void {
    let e = this.links.get(from);
    if (!e) {
      const list = this.early.get(from) ?? [];
      if (list.length < MAX_EARLY) list.push(text);
      this.early.set(from, list);
      return;
    }
    if (e.link === null || (text.startsWith("o|") && e.offered)) {
      e.link?.close();
      this.links.delete(from);
      this.begin(from);
      e = this.links.get(from)!;
    }
    if (text.startsWith("o|")) e.offered = true;
    e.link!.takeSignal(text);
  }

  /** Sends straight to `to` when its link is open; false when the room must carry it. */
  send(to: number, text: string): boolean {
    const e = this.links.get(to);
    if (!e || !e.link || !e.link.isOpen()) return false;
    e.link.send(text);
    return true;
  }

  healthy(to: number): boolean {
    const e = this.links.get(to);
    return !!e && !!e.link && e.link.isOpen() && e.quiet < this.quietTicks;
  }

  /** Called every tick. */
  poll(): void {
    for (const [id, e] of [...this.links]) {
      if (e.link === null) {
        e.wait -= 1;
        // Only the side that speaks first tries again; the other follows its offer.
        if (e.wait <= 0 && this.myId < id) { this.links.delete(id); this.begin(id); }
        continue;
      }
      e.link.poll();
      if (this.links.get(id) !== e) continue;
      e.age += 1;
      if (e.link.isOpen()) { this.everOpen = true; e.quiet += 1; }
      else if (e.link.isDead() || e.age >= this.openTimeoutTicks) {
        e.link.close();
        e.link = null;
        e.wait = this.retryTicks;
      }
    }
  }

  close(): void {
    this.early.clear();
    for (const id of [...this.links.keys()]) this.drop(id);
  }
}
