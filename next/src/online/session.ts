// The Online menu's service: one signed-in account, its Kingdoms, and the room of the Kingdom the player is in. Screens read `state` and call
// the methods; `onChange` fires whenever either moves. Talks to the server of ?kf_server= (else the hosted Godot server: same wire).
// Rewards stay local: nothing here asks the server to pay.
import { V2i } from '../gd/runtime';
import { errorText } from '../../netcode/src/accountClient';
import { RtcPeerLink } from '../../netcode/src/peerLink';
import { OnlineAccount, OnlineRoom } from './client';

/** The hosted server (scripts/net/server_endpoint.gd DEFAULT_URL); ?kf_server=ws://... overrides it (tests use a local Node server). */
export const DEFAULT_URL = 'wss://kingdom-fighters-server.fly.dev';
export const TOKEN_KEY = 'kf.online.token.v1';

export interface KingdomRow { code: string; name: string; members: number; online: number; role: string }
export interface Player { id: number; name: string; level: number; me: boolean }

/** Where in the courtyard each door stands (pixels; the server checks the yards). */
export const SPOTS = {
  hall: [610, 720], survive: [-640, 660], world: [0, 960], siege: [230, -550], map: [-240, -660],
  mark0: [830, -220], mark1: [1070, -220],
} as const;

const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

export class OnlineSession {
  account: OnlineAccount;
  signedIn = false;
  name = '';
  kingdoms: KingdomRow[] = [];
  kingdom: KingdomRow | null = null;
  room: OnlineRoom | null = null;
  notice = '';
  busy = false;
  onChange: () => void = () => {};
  private timer: ReturnType<typeof setInterval> | null = null;
  /** '' while the connection holds, 'reconnecting' while it is being won back, 'gone' when it could not be. */
  status: '' | 'reconnecting' | 'gone' = '';
  /** Waits between tries to win the connection back (ms); the tests shorten it. */
  retryDelays = [1000, 2000, 4000, 8000, 15000, 15000];
  attempts = 0;

  constructor(public url: string = DEFAULT_URL, private sheet: () => any, private direct = true, private wsFactory?: any) {
    this.account = new OnlineAccount({ url, wsFactory, makeLink: direct ? () => new RtcPeerLink() : undefined });
  }

  private say(text: string): void { this.notice = text; this.onChange(); }
  private fail(a: { error?: unknown }): false { this.say(errorText(String(a.error))); return false; }

  /** Signs in again with the token the browser kept. */
  async resume(): Promise<boolean> {
    const token = store()?.getItem(TOKEN_KEY);
    if (!token) return false;
    const a = await this.account.resume(token);
    if (!a.ok) { store()?.removeItem(TOKEN_KEY); return false; }
    return this.opened();
  }
  async signIn(email: string, password: string): Promise<boolean> {
    this.busy = true; this.onChange();
    const a = await this.account.login(email.trim(), password);
    this.busy = false;
    if (!a.ok) return this.fail(a);
    return this.opened();
  }
  /** A new account: `invite` is the access or Kingdom invite link's code. */
  async register(invite: string, email: string, name: string, password: string): Promise<boolean> {
    this.busy = true; this.onChange();
    const a = await this.account.register(invite.trim(), email.trim(), name.trim(), password);
    this.busy = false;
    if (!a.ok) return this.fail(a);
    return this.opened();
  }
  private async opened(): Promise<boolean> {
    this.signedIn = true;
    this.name = this.account.name;
    store()?.setItem(TOKEN_KEY, this.account.token);
    this.notice = '';
    await this.loadKingdoms();
    return true;
  }
  signOut(): void {
    this.leave();
    store()?.removeItem(TOKEN_KEY);
    this.signedIn = false; this.kingdoms = []; this.account.token = '';
    this.onChange();
  }

  async loadKingdoms(): Promise<void> {
    const a: any = await this.account.ask({ op: 'kingdoms' });
    if (!a.ok) { this.fail(a); return; }
    this.kingdoms = (a.kingdoms ?? []).map((k: any) => ({
      code: String(k.code), name: String(k.name ?? k.code), members: Number(k.members ?? k.member_count ?? 0), online: Number(k.online ?? 0), role: String(k.role ?? ''),
    }));
    this.onChange();
  }
  async found(name: string): Promise<boolean> {
    try { await this.account.createKingdom(name); } catch (e) { this.say(String((e as Error).message)); return false; }
    await this.loadKingdoms();
    return true;
  }
  async joinWithInvite(invite: string): Promise<boolean> {
    const a = await this.account.join(invite.trim());
    if (!a.ok) return this.fail(a);
    await this.loadKingdoms();
    return true;
  }
  /** A fresh invite code for the Kingdom (members and friends use it to join). */
  async invite(code: string): Promise<string> {
    const a: any = await this.account.makeInvite(code);
    if (!a.ok) { this.fail(a); return ''; }
    return String(a.token ?? a.invite ?? a.code ?? '');
  }
  async treasury(code: string): Promise<number> {
    const a: any = await this.account.realm(code, 'realm_get');
    return a.ok ? Number(a.realm?.treasury ?? 0) : 0;
  }

  // --- the room ---
  async enter(k: KingdomRow): Promise<boolean> {
    this.leave();
    this.busy = true; this.onChange();
    const room = new OnlineRoom({ url: this.url, wsFactory: this.wsFactory, makeLink: this.direct ? () => new RtcPeerLink() : undefined }, this.sheet(), 0);
    try {
      await room.enter(k.code, this.account.token);
    } catch (e) {
      this.busy = false;
      this.say(String((e as Error).message || 'Could not enter the Kingdom.'));
      return false;
    }
    this.busy = false;
    this.room = room; this.kingdom = k;
    room.startPump();
    this.timer = setInterval(() => { this.watch(); this.onChange(); }, 500);
    this.onChange();
    return true;
  }
  /** The room's link ended by itself (the server closed or the network dropped): win the room back. */
  private watch(): void {
    if (this.status === '' && this.room?.lost() && this.kingdom) void this.reconnect();
  }
  /** Enters the same Kingdom again with the account's token, backing off between tries; the courtyard is where the player stands again (a run in
   *  progress was the room's, and is over for this player). Returns whether the room was won back. */
  async reconnect(): Promise<boolean> {
    const k = this.kingdom;
    if (!k) return false;
    this.status = 'reconnecting'; this.attempts = 0; this.onChange();
    for (const wait of this.retryDelays) {
      await new Promise((r) => setTimeout(r, wait));
      if (this.kingdom !== k) return false; // the player left meanwhile
      this.attempts++;
      const room = new OnlineRoom({ url: this.url, wsFactory: this.wsFactory, makeLink: this.direct ? () => new RtcPeerLink() : undefined }, this.sheet(), 0);
      try { await room.enter(k.code, this.account.token); } catch { room.close(); continue; }
      if (this.kingdom !== k) { room.close(); return false; }
      this.room?.close();
      this.room = room; room.startPump();
      this.door = null;
      this.status = ''; this.say('Connection won back.');
      return true;
    }
    this.status = 'gone'; this.say('The connection was lost.');
    return false;
  }
  leave(): void {
    this.status = '';
    if (this.timer) clearInterval(this.timer);
    this.timer = null;
    this.room?.close();
    this.room = null; this.kingdom = null;
  }
  /** Who is in the room, you first. */
  players(): Player[] {
    const r = this.room;
    if (!r?.link) return [];
    const out: Player[] = [{ id: r.myId, name: r.sheet.name, level: r.sheet.level, me: true }];
    for (const [id, p] of r.link.remotes.entries()) out.push({ id, name: String(p.name ?? p.sheet?.name ?? '?'), level: Number(p.sheet?.level ?? 0), me: false });
    return out;
  }
  /** What the room is doing now: nothing, a descent (kind), a duel. */
  doing(): string {
    const r = this.room;
    if (!r) return '';
    if (r.duel) return 'duel';
    return r.descent ? r.descentKind : '';
  }

  private at(spot: readonly [number, number], facing = 0): void {
    this.room!.link.set_position(new V2i(spot[0] * 100, spot[1] * 100), facing);
  }
  /** Where a door's party gathers: the yard (pixels, as the server holds it) and what asking there does. */
  static readonly DOORS: Record<string, { rect: [number, number, number, number]; go: (r: OnlineRoom, level: number) => void }> = {
    dungeon: { rect: [460, 610, 300, 230], go: (r, lv) => r.link.request_descent(0, 1, lv, 0, false) },
    survivors: { rect: [-770, 585, 270, 150], go: (r) => r.link.request_survivors() },
    world: { rect: [-90, 880, 180, 160], go: (r, lv) => r.link.request_world(0, lv) },
    siege: { rect: [120, -630, 220, 164], go: (r) => r.link.request_siege(1) },
  };
  /** The door the player stands at (a yard of the courtyard), or null. */
  door: string | null = null;
  /** Steps to a door's yard; the others join by stepping there too, then anyone presses Go. */
  stand(door: string): void {
    const d = OnlineSession.DOORS[door];
    this.door = door;
    this.at([d.rect[0] + d.rect[2] / 2, d.rect[1] + d.rect[3] / 2]);
    this.onChange();
  }
  /** Players standing in a door's yard now (you included when you stand there). */
  standing(door: string): number {
    const r = this.room;
    if (!r?.link) return 0;
    const [x, y, w, h] = OnlineSession.DOORS[door].rect;
    const inside = (px: number, py: number) => px >= x * 100 && py >= y * 100 && px < (x + w) * 100 && py < (y + h) * 100;
    let n = this.door === door ? 1 : 0;
    for (const p of r.link.remotes.values()) if (p.pos && inside(p.pos.x, p.pos.y)) n++;
    return n;
  }
  /** Asks the door's keeper to send everyone in its yard out together. */
  go(level: number): void {
    if (this.door) OnlineSession.DOORS[this.door].go(this.room!, level);
  }
  /** Steps onto a duel mark of the tiltyard (0 or 1): the duel starts when someone stands on the other. */
  duelMark(mark: 0 | 1): void { this.at(mark === 0 ? SPOTS.mark0 : SPOTS.mark1, mark === 0 ? 0 : 4); this.door = null; setTimeout(() => this.room?.link.ready_at(mark), 400); }
  refusal(): string { const r = this.room?.refusals ?? []; return r[r.length - 1] ?? ''; }
}
