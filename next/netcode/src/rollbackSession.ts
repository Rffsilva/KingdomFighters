import { pack, unpack, predict, DIR_BITS, BUTTONS, PICK_BITS, HELD_BIT, type SimInput } from "./netInput.js";

/**
 * The game a RollbackSession drives (scripts/net/rollback_session.gd): deterministic, with saved states.
 * `step` gets the two sides' inputs in side order.
 */
export interface RollbackGame<S = unknown> {
  save(): S;
  load(state: S): void;
  step(inputs: [SimInput, SimInput]): void;
  checksum(): number;
}

export const TICKS_PER_SECOND = 60;
export const CHECK_INTERVAL = 30;
export const MAX_SENT = 40;
export const MAX_LEAD = 2;

/**
 * Rollback netcode for two players over any transport that can send a string to the other side
 * (unordered, lossy and late are all fine). Wire format, one string per tick:
 *   "start;ack;frame;sent_ms;echo_ms;held_ms;check_frame;check_hash;i0,i1,..."
 */
export class RollbackSession {
  frame = 0;
  /** Packets to send, in order: the owner empties it every tick. */
  outgoing: string[] = [];
  pendingRollback = -1;
  desyncFrame = -1;
  rollbacks = 0;
  framesResimulated = 0;
  rttMs = -1;
  silentTicks = 0;

  private local = new Map<number, number>();
  private remote = new Map<number, number>();
  private used = new Map<number, number>();
  private states = new Map<number, unknown>();
  private remoteKnown = 0;
  private remoteAck = 0;
  private lastRemoteInput = 0;
  private checks = new Map<number, number>();
  private remoteChecks = new Map<number, number>();
  private remoteFrame = 0;
  private sincePacket = 0;
  private heard = false;
  private echoMs = 0;
  private echoAtMs = 0;
  private skippedLast = false;
  private pendingPresses = 0;

  constructor(public game: RollbackGame<any>, public localSide: number, public inputDelay = 2, public maxPredict = 8) {
    for (let f = 0; f < inputDelay; f++) this.local.set(f, 0);
  }

  /** One physics tick. `local` is the packed input read this tick; `nowMs` a monotonic clock. Returns true when the game advanced a frame. */
  update(local: number, nowMs: number): boolean {
    this.silentTicks += 1;
    this.sincePacket += 1;
    const heldMask = (1 << (DIR_BITS + BUTTONS.length + PICK_BITS)) - 1;
    const pressMask = heldMask & ~(((1 << DIR_BITS) - 1) | (1 << HELD_BIT));
    this.pendingPresses |= local & pressMask;
    let advanced = false;
    if (this.canAdvance()) {
      const sampled = (local & ~pressMask) | this.pendingPresses;
      this.pendingPresses = 0;
      this.local.set(this.frame + this.inputDelay, sampled);
      this.applyRollback();
      this.play(this.frame);
      this.frame += 1;
      advanced = true;
      this.skippedLast = false;
    } else {
      this.skippedLast = true;
      this.applyRollback();
    }
    this.exchangeChecks();
    this.prune();
    this.send(nowMs);
    return advanced;
  }

  private canAdvance(): boolean {
    if (this.frame >= this.remoteKnown + this.maxPredict) return false;
    // Ahead of the other side's clock: wait a tick (never two in a row).
    if (this.heard && !this.skippedLast && this.lead() >= MAX_LEAD) return false;
    return true;
  }

  private lead(): number {
    const oneWay = this.rttMs < 0 ? 0 : Math.trunc((this.rttMs * TICKS_PER_SECOND) / 2000);
    return this.frame - (this.remoteFrame + oneWay + this.sincePacket);
  }

  private applyRollback(): void {
    if (this.pendingRollback < 0) return;
    const from = this.pendingRollback;
    this.pendingRollback = -1;
    if (from >= this.frame || !this.states.has(from)) return;
    this.rollbacks += 1;
    this.game.load(this.states.get(from));
    for (let f = from; f < this.frame; f++) {
      this.play(f);
      this.framesResimulated += 1;
    }
  }

  /** Saves the state before frame `f`, then plays it. */
  private play(f: number): void {
    this.states.set(f, this.game.save());
    if (f % CHECK_INTERVAL === 0) this.checks.set(f, this.game.checksum());
    const theirs = this.remote.has(f) ? this.remote.get(f)! : predict(this.lastRemoteInput);
    this.used.set(f, theirs);
    const inputs: SimInput[] = [unpack(0), unpack(0)];
    inputs[this.localSide] = unpack(this.local.get(f) ?? 0);
    inputs[1 - this.localSide] = unpack(theirs);
    this.game.step(inputs as [SimInput, SimInput]);
  }

  /** Takes a packet from the other side. Late, repeated or lost ones are fine. */
  receive(packet: string, nowMs: number): void {
    const parts = packet.split(";");
    if (parts.length < 9) return;
    const n = (s: string) => parseInt(s, 10) || 0;
    this.silentTicks = 0;
    const start = n(parts[0]);
    this.remoteAck = Math.max(this.remoteAck, n(parts[1]));
    const theirFrame = n(parts[2]);
    if (!this.heard || theirFrame >= this.remoteFrame) {
      this.remoteFrame = theirFrame;
      this.sincePacket = 0;
    }
    this.heard = true;
    this.echoMs = n(parts[3]);
    this.echoAtMs = nowMs;
    const echoed = n(parts[4]);
    if (echoed > 0) {
      const rtt = nowMs - echoed - n(parts[5]);
      if (rtt >= 0) this.rttMs = this.rttMs < 0 ? rtt : Math.trunc((this.rttMs * 3 + rtt) / 4);
    }
    if (n(parts[6]) >= 0) this.remoteChecks.set(n(parts[6]), n(parts[7]));
    if (parts[8] !== "") {
      const values = parts[8].split(",");
      values.forEach((v, k) => this.storeRemote(start + k, n(v)));
    }
    while (this.remote.has(this.remoteKnown)) {
      this.lastRemoteInput = this.remote.get(this.remoteKnown)!;
      this.remoteKnown += 1;
    }
  }

  private storeRemote(f: number, v: number): void {
    if (f < this.remoteKnown || this.remote.has(f)) return;
    this.remote.set(f, v);
    // The game already played this frame on a guess, and guessed wrong.
    if (this.used.has(f) && this.used.get(f) !== v) {
      this.pendingRollback = this.pendingRollback < 0 ? f : Math.min(this.pendingRollback, f);
    }
  }

  private exchangeChecks(): void {
    for (const [f, theirs] of [...this.remoteChecks]) {
      if (this.checks.has(f) && f <= this.remoteKnown) {
        if (this.checks.get(f) !== theirs && this.desyncFrame < 0) this.desyncFrame = f;
        this.remoteChecks.delete(f);
      }
    }
  }

  private send(nowMs: number): void {
    const last = this.frame + this.inputDelay - 1;
    const first = Math.max(this.remoteAck, last + 1 - MAX_SENT);
    const values: string[] = [];
    for (let f = first; f <= last; f++) values.push(String(this.local.get(f) ?? 0));
    // The newest checksum of a state that came from real inputs only.
    let checkFrame = -1;
    for (const f of this.checks.keys()) if (f <= this.remoteKnown && f > checkFrame) checkFrame = f;
    const held = this.echoMs > 0 ? nowMs - this.echoAtMs : 0;
    this.outgoing.push([first, this.remoteKnown, this.frame, nowMs, this.echoMs, held, checkFrame, this.checks.get(checkFrame) ?? 0, values.join(",")].join(";"));
  }

  private prune(): void {
    const keepFrom = Math.min(this.remoteKnown, this.frame) - 1;
    for (const f of [...this.states.keys()]) {
      if (f < keepFrom) {
        this.states.delete(f);
        this.used.delete(f);
        this.remote.delete(f);
      }
    }
    for (const f of [...this.local.keys()]) if (f < Math.min(this.remoteAck, keepFrom) - 1) this.local.delete(f);
    for (const f of [...this.checks.keys()]) if (f < keepFrom - CHECK_INTERVAL * 4) this.checks.delete(f);
    for (const f of [...this.remoteChecks.keys()]) if (f < keepFrom - CHECK_INTERVAL * 4) this.remoteChecks.delete(f);
  }

  /** Frames behind the real inputs the game is playing on a guess. */
  predictedFrames(): number {
    return Math.max(this.frame - this.remoteKnown, 0);
  }
}

export { pack, unpack, predict };
