// The Online menu's service: one signed-in account, its Kingdoms, and the room of the Kingdom the player is in. Screens read `state` and call
// the methods; `onChange` fires whenever either moves. Talks to the server of ?kf_server= (else the hosted Godot server: same wire).
// Rewards stay local: nothing here asks the server to pay.
import { V2i } from '../gd/runtime';
import { errorText } from '../../netcode/src/accountClient';
import { RtcPeerLink } from '../../netcode/src/peerLink';
import { OnlineAccount, OnlineRoom } from './client';
import { stopVaultSync } from './vault_sync';

/** The hosted server (scripts/net/server_endpoint.gd DEFAULT_URL); ?kf_server=ws://... overrides it (tests use a local Node server). */
export const DEFAULT_URL = 'wss://api.kingdomfighters.dev';
export const TOKEN_KEY = 'kf.online.token.v1';
/** The Kingdom the player entered last (kingdom.html's shared castle reads it). */
export const KINGDOM_KEY = 'kf.next.kingdom.code';

/** What a friend link says before anyone signs in. */
export interface LinkInfo { valid: boolean; kingdom: string; kingdomName: string; by: string }

/** The friend link of a Kingdom: the game's page with `?join=<code>`, and `&at=<door>` when the party gathers at a gate. `page` is any URL
 *  of the game (the title page or online.html); the server override of a test page is kept. */
export function friendUrl(page: string, code: string, door: string | null = null): string {
  const from = new URL(page);
  const to = new URL('./', from);
  const shown = code.length === 8 ? `${code.slice(0, 4)}-${code.slice(4)}` : code;
  to.searchParams.set('join', shown);
  if (door) to.searchParams.set('at', door);
  const server = from.searchParams.get('kf_server');
  if (server) to.searchParams.set('kf_server', server);
  return to.toString();
}

export interface MemberRow { id: number; name: string; role: string; owner: boolean; online: boolean; me: boolean }
export interface KingdomRow { code: string; name: string; members: number; online: number; role: string }
const classOf = (sheet: any): string => String(sheet?.archetype ?? "").replace(/^res:\/\/data\/archetypes\/|\.tres$/g, "");
/** A party that is out and has a free seat: which gate it left by and who is in it. */
export interface OpenRun { id: number; door: 'dungeon' | 'survivors' | 'world'; names: string[]; free: number }
export interface Player { id: number; name: string; level: number; me: boolean; /** The class id ("wizard"), "" when unknown. */ classId: string }

/** Where in the courtyard each door stands (pixels; the server checks the yards). */
export const SPOTS = {
  hall: [610, 720], survive: [-640, 660], world: [0, 960], siege: [230, -550], map: [-240, -660],
  mark0: [830, -220], mark1: [1070, -220],
} as const;

const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

export class OnlineSession {
  account: OnlineAccount;
  signedIn = false;
  /** Playing on a guest account (a friend link and a name): the Kingdoms page offers to keep it. */
  guest = false;
  name = '';
  kingdoms: KingdomRow[] = [];
  kingdom: KingdomRow | null = null;
  room: OnlineRoom | null = null;
  notice = '';
  /** A recovery key the server just gave (a new account, a recovery): shown once, until the player says it is written down. */
  pendingKey = '';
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
    if (!a.ok) {
      // Only a sign-in the server refuses is forgotten; a server out of reach keeps it for the next visit.
      if (a.error === 'bad_token') { store()?.removeItem(TOKEN_KEY); this.account.token = ''; }
      else this.notice = errorText(String(a.error));
      return false;
    }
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
    const a: any = await this.account.register(invite.trim(), email.trim(), name.trim(), password);
    this.busy = false;
    if (!a.ok) return this.fail(a);
    this.pendingKey = String(a.recovery_key ?? '');
    return this.opened();
  }
  /** Back in with the recovery key (a new password; the old key is spent and a new one is shown once). */
  async recover(email: string, key: string, password: string): Promise<boolean> {
    this.busy = true; this.onChange();
    const a: any = await this.account.recover(email.trim(), key.trim(), password);
    this.busy = false;
    if (!a.ok) return this.fail(a);
    this.pendingKey = String(a.recovery_key ?? '');
    return this.opened();
  }
  /** Mails a reset code; false (see `notice`) when the server can not mail. */
  async forgot(email: string): Promise<boolean> {
    const a = await this.account.forgot(email.trim());
    if (!a.ok) return this.fail(a);
    this.say('If that address has an account, a code is on its way.');
    return true;
  }
  /** Back in with the mailed code. */
  async reset(email: string, code: string, password: string): Promise<boolean> {
    this.busy = true; this.onChange();
    const a: any = await this.account.reset(email.trim(), code.trim(), password);
    this.busy = false;
    if (!a.ok) return this.fail(a);
    this.pendingKey = String(a.recovery_key ?? '');
    return this.opened();
  }
  /** The members of a Kingdom with their roles. */
  async members(code: string): Promise<MemberRow[]> {
    const a: any = await this.account.members(code);
    if (!a.ok) { this.fail(a); return []; }
    return (a.members ?? []).map((m: any) => ({ id: Number(m.id), name: String(m.name ?? '?'), role: String(m.role ?? 'player'), owner: !!m.owner, online: !!m.online, me: Number(m.id) === this.account.accountId }));
  }
  async kick(code: string, id: number): Promise<boolean> {
    const a = await this.account.kick(code, id);
    if (!a.ok) return this.fail(a);
    await this.loadKingdoms();
    return true;
  }
  async setRole(code: string, id: number, role: 'admin' | 'player'): Promise<boolean> {
    const a = await this.account.setRole(code, id, role);
    return a.ok ? true : this.fail(a);
  }
  /** What a friend link opens, asked before signing in. */
  async linkInfo(invite: string): Promise<LinkInfo> {
    const a: any = await this.account.inviteInfo(invite.trim());
    return { valid: !!a.ok && !!a.valid && a.type === 'kingdom', kingdom: String(a.kingdom ?? ''), kingdomName: String(a.kingdom_name ?? ''), by: String(a.by_name ?? '') };
  }
  /** One click from a friend link: a guest account with this name, already a member of the link's Kingdom. */
  async playAsGuest(invite: string, name: string): Promise<boolean> {
    this.busy = true; this.onChange();
    const a = await this.account.asGuest(invite.trim(), name.trim());
    this.busy = false;
    if (!a.ok) return this.fail(a);
    return this.opened();
  }
  /** A guest keeps the account: returns the recovery key, '' when refused (see `notice`). */
  async keep(email: string, password: string): Promise<string> {
    const a: any = await this.account.claim(email.trim(), password);
    if (!a.ok) { this.fail(a); return ''; }
    this.guest = false; this.notice = ''; this.onChange();
    return String(a.recovery_key ?? '');
  }
  /** The parties that are out and can still be joined (sieges cannot once begun). */
  runs(): OpenRun[] {
    const link = this.room?.link;
    if (!link) return [];
    const out: OpenRun[] = [];
    for (const [id, r] of link.runs.entries()) {
      const theme = Number(r.get('theme')), free = Number(r.get('free'));
      if (!(free > 0) || theme === 103) continue;
      out.push({ id: Number(id), door: theme === 101 ? 'survivors' : theme === 102 ? 'world' : 'dungeon', free, names: [...(r.get('names') ?? [])].map(String).filter((n) => n !== '') });
    }
    return out.sort((a, b) => a.id - b.id);
  }
  /** Steps to the gate a party left by and asks to join it; the room starts the run for this player a moment later (or refuses: `refusal`). */
  joinRun(run: OpenRun, waitMs = 400): void {
    this.stand(run.door);
    this.asking();
    const room = this.room;
    setTimeout(() => { if (this.room === room && room && !room.descent) room.link.request_join(run.id); }, waitMs);
  }
  /** After a party link: when the party has already left by the link's gate and nobody waits there, go after it. Returns whether it asked. */
  async chase(door: string | null, waitMs = 1500): Promise<boolean> {
    if (!door || !OnlineSession.DOORS[door] || !this.room) return false;
    const room = this.room;
    const t0 = Date.now();
    while (Date.now() - t0 < waitMs && this.room === room && !this.runs().some((r) => r.door === door)) await new Promise((r) => setTimeout(r, 50));
    if (this.room !== room || this.standing(door) > 1) return false;
    const run = this.runs().find((r) => r.door === door);
    if (!run) return false;
    this.joinRun(run);
    return true;
  }

  /** Follows a friend link while signed in: joins its Kingdom when not a member yet, enters its room and steps to the gate the link
   *  names (where the party gathers). Returns whether the player stands in the room. */
  async follow(invite: string, door: string | null = null): Promise<boolean> {
    const a: any = await this.account.join(invite.trim());
    if (!a.ok) return this.fail(a);
    await this.loadKingdoms();
    const k = this.kingdoms.find((row) => row.code === String(a.kingdom));
    if (!k || !(await this.enter(k))) return false;
    if (door && OnlineSession.DOORS[door]) this.stand(door);
    return true;
  }
  /** The link a member shares to bring friends in (with the gate the player stands at, so the party gathers there); '' when refused. */
  async shareLink(page: string): Promise<string> {
    if (!this.kingdom) return '';
    const a: any = await this.account.friendLink(this.kingdom.code);
    if (!a.ok) { this.fail(a); return ''; }
    return friendUrl(page, String(a.token), this.door);
  }

  private async opened(): Promise<boolean> {
    this.signedIn = true;
    this.guest = this.account.guest;
    this.name = this.account.name;
    store()?.setItem(TOKEN_KEY, this.account.token);
    this.notice = '';
    await this.loadKingdoms();
    return true;
  }
  signOut(): void {
    this.leave();
    stopVaultSync();
    store()?.removeItem(TOKEN_KEY);
    this.signedIn = false; this.pendingKey = ''; this.kingdoms = []; this.account.token = '';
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
    // A second press (a double click, a tap and a Enter) while the room is being entered: the first one carries on alone. A second room would be entered by the
    // same account, and the server would close the first as "replaced": the page would then say the account was used from another window.
    if (this.entering) return false;
    this.entering = true;
    try { return await this.enterRoom(k); } finally { this.entering = false; }
  }
  private entering = false;
  private async enterRoom(k: KingdomRow): Promise<boolean> {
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
    this.door = null;
    store()?.setItem(KINGDOM_KEY, k.code);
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
    // The server said why it hung up: another window of this account took the room, or the player is no longer a member. Coming
    // back would only fight that window (each kicking the other out for ever) or be refused.
    const why = this.room?.transport?.ws?.closeReason ?? '';
    if (why === 'replaced' || why === 'removed') return this.giveUp(why === 'replaced' ? 'This account entered the Kingdom from another window, so this one was closed.' : 'You are no longer in this Kingdom.');
    this.status = 'reconnecting'; this.attempts = 0; this.onChange();
    for (const wait of this.retryDelays) {
      await new Promise((r) => setTimeout(r, wait));
      if (this.kingdom !== k) return false; // the player left meanwhile
      this.attempts++;
      const room = new OnlineRoom({ url: this.url, wsFactory: this.wsFactory, makeLink: this.direct ? () => new RtcPeerLink() : undefined }, this.sheet(), 0);
      try { await room.enter(k.code, this.account.token); } catch (e) {
        room.close();
        const msg = String((e as Error)?.message ?? '');
        // A refusal is final (retrying for a minute changes nothing); a lost connection is tried again.
        if (/not in that Kingdom|Sign in again/.test(msg)) return this.giveUp(msg);
        continue;
      }
      if (this.kingdom !== k) { room.close(); return false; }
      this.room?.close();
      this.room = room; room.startPump();
      this.door = null;
      this.status = ''; this.say('Connection won back.');
      // The good news is shown for a few seconds, not for the rest of the visit.
      setTimeout(() => { if (this.notice === 'Connection won back.') { this.notice = ''; this.onChange(); } }, 4000);
      return true;
    }
    this.status = 'gone'; this.say('The connection was lost.');
    return false;
  }
  private giveUp(text: string): false { this.status = 'gone'; this.say(text); return false; }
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
    const out: Player[] = [{ id: r.myId, name: r.sheet.name, level: r.sheet.level, me: true, classId: classOf(r.sheet) }];
    for (const [id, p] of r.link.remotes.entries()) out.push({ id, name: String(p.name ?? p.sheet?.name ?? '?'), level: Number(p.sheet?.level ?? 0), me: false, classId: classOf(p.sheet) });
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
    // (a player who is out on a run still has the gate as their last place: they do not count)
    for (const [id, p] of r.link.remotes.entries()) if (p.pos && inside(p.pos.x, p.pos.y) && !r.link.delving.has(id)) n++;
    return n;
  }
  /** Asks the door's keeper to send everyone in its yard out together. */
  go(level: number): void {
    if (this.door && this.room) { this.asking(); OnlineSession.DOORS[this.door].go(this.room, level); }
  }
  /** Steps onto a duel mark of the tiltyard (0 or 1): the duel starts when someone stands on the other. */
  duelMark(mark: 0 | 1): void { this.at(mark === 0 ? SPOTS.mark0 : SPOTS.mark1, mark === 0 ? 0 : 4); this.door = null; setTimeout(() => this.room?.link.ready_at(mark), 400); }
  /** How many refusals the room had when the player last asked for something: only a newer one answers that ask. */
  private refusalsSeen = 0;
  /** The room's answer to the latest ask ('' when it was not refused): an old refusal is not shown again after a good start. */
  refusal(): string { const r = this.room?.refusals ?? []; return r.length > this.refusalsSeen ? r[r.length - 1] : ''; }
  /** Marks that the player is asking for something now (a gate, a party to join). */
  private asking(): void { this.refusalsSeen = this.room?.refusals.length ?? 0; }
}
