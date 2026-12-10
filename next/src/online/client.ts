// The online client, end to end and headless: an account on the game server, a Kingdom, a room, and the games the room starts
// (owner-session co-op descents, rollback duels, realm ops). It composes the ported pieces (netcode edges, WorldLink, OnlineDescent,
// Duel) the way scripts/game/online_mode.gd and online_courtyard.gd do; the page (online.html) and the tests both use it.
// The game pays rewards locally and the server only stores (#1123): nothing here asks the server to pay.
import * as G from '../gd/runtime';
import { AccountClient, errorText, type Answer } from '../../netcode/src/accountClient';
import { WsHubTransport, type WsFactory } from '../../netcode/src/wsHubTransport';
import type { PeerLink } from '../../netcode/src/peerLink';
import { HubTransportAdapter, PeerMeshAdapter } from '../net/adapters';
import { WorldLink } from '../game/world_link';
import { OnlineDescent } from '../game/online_descent';
import { OnlineSiege } from '../game/online_siege';
import { OnlineSurvivors } from '../game/online_survivors';
import { OnlineOuting } from '../game/online_outing';
import { SurvivorGame } from '../game/survivor_game';
import { Duel } from '../game/duel';
import { NetInput } from '../game/net_input';
import { DungeonGame } from '../game/dungeon_game';
import { CharacterSheet } from '../game/character_sheet';
import { PartyNet } from '../game/party_net';
import { StateCodec } from '../game/state_codec';

export interface ClientOptions {
  url: string;
  /** The websocket factory (the browser's by default, `ws` in Node tests). */
  wsFactory?: WsFactory;
  /** A WebRTC link per peer (browsers); without it the party's packets go through the room. */
  makeLink?: () => PeerLink;
  /** Stat rules handed to WorldLink (the config's, `CharacterSheet._default_rules()` when absent). */
  rules?: any;
  /** The party netcode: the owner decides (default) or the rollback fallback (`?kf_net=rollback`). */
  net?: 'owner' | 'rollback';
  /** How long `enter` waits for the server's welcome before it gives up (ms; 15000 when absent). */
  welcomeMs?: number;
}

export type Setup = Record<string, any>;

const B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
const B64_BACK = new Map([...B64].map((c, i) => [c, i] as [string, number]));
/** Marshalls (base64 of a PackedByteArray, here a number[]): what the owner netcode's datagrams are wrapped in. */
export const Marshalls = {
  raw_to_base64(bytes: number[]): string {
    let out = '';
    for (let i = 0; i < bytes.length; i += 3) {
      const a = bytes[i], b = bytes[i + 1], c = bytes[i + 2];
      const n = (a << 16) | ((b ?? 0) << 8) | (c ?? 0);
      out += B64[(n >> 18) & 63] + B64[(n >> 12) & 63] + (b === undefined ? '=' : B64[(n >> 6) & 63]) + (c === undefined ? '=' : B64[n & 63]);
    }
    return out;
  },
  base64_to_raw(text: string): number[] {
    const out: number[] = [];
    const t = text.replace(/=+$/, '');
    let acc = 0, bits = 0;
    for (const ch of t) {
      const v = B64_BACK.get(ch);
      if (v === undefined) continue;
      acc = (acc << 6) | v; bits += 6;
      if (bits >= 8) { bits -= 8; out.push((acc >> bits) & 255); acc &= (1 << bits) - 1; }
    }
    return out;
  },
  base64_to_utf8(text: string): string { return new TextDecoder().decode(Uint8Array.from(Marshalls.base64_to_raw(text))); },
  utf8_to_base64(text: string): string { return Marshalls.raw_to_base64(Array.from(new TextEncoder().encode(text))); },
};
G.setExternal('Marshalls', Marshalls);

// StateCodec.pack and unpack (the generator skips them: bytes and compression): the wire is this client's own tagged JSON, compress is a copy.
(StateCodec as any).pack = function (state: any): string {
  (StateCodec as any).unnamed.length = 0;
  const bytes = G.var_to_bytes((StateCodec as any)._encode(state, ''));
  return `${bytes.length}:${Marshalls.raw_to_base64(bytes)}`;
};
(StateCodec as any).unpack = function (text: string): any {
  const at = text.indexOf(':');
  if (at < 1) return new G.GDDict();
  const size = parseInt(text.slice(0, at), 10);
  const raw = Marshalls.base64_to_raw(text.slice(at + 1));
  if (!(size >= 1) || raw.length === 0) return new G.GDDict();
  const back = G.bytes_to_var(raw);
  return back instanceof G.GDDict ? back : new G.GDDict();
};

// The generator leaves out WorldLink.release_listeners (Godot signal introspection): the same thing for G.Signal fields.
(WorldLink.prototype as any).release_listeners = function (): void {
  for (const v of Object.values(this)) if (v instanceof G.Signal) (v as any).subs = [];
};

/** A signed-in player: the account calls the server answers one by one. */
export class OnlineAccount {
  token = '';
  accountId = 0;
  name = '';
  /** A guest account (made from a friend link with a name only) until the player keeps it. */
  guest = false;
  accounts: AccountClient;
  constructor(public opts: ClientOptions) {
    this.accounts = new AccountClient(opts.url, opts.wsFactory);
    // The hosted server sleeps when empty and takes a while to wake: its first request keeps trying (the AccountClient default). Only a local server (tests, ?kf_server=ws://localhost) answers or refuses at once.
    if (/^wss?:\/\/(localhost|127\.|\[::1\])/.test(opts.url)) AccountClient.wakeMs = 0;
  }
  async ask(op: Record<string, unknown>): Promise<Answer> {
    const a = await this.accounts.request(this.token ? { token: this.token, ...op } : op);
    return a;
  }
  private take(a: Answer): Answer {
    if (a.ok) {
      if (typeof a.token === 'string') this.token = a.token;
      const acc: any = a.account;
      if (acc) { this.accountId = Number(acc.id); this.name = String(acc.name ?? ''); this.guest = !!acc.guest; }
    }
    return a;
  }
  async register(invite: string, email: string, name: string, password: string): Promise<Answer> {
    this.token = '';
    return this.take(await this.ask({ op: 'register', invite, email, name, password }));
  }
  async login(email: string, password: string): Promise<Answer> {
    // A token still held (a sign-in the server just refused as ended) must not travel with the password: the server would
    // answer for the token and never look at the password.
    this.token = '';
    return this.take(await this.ask({ op: 'login', email, password }));
  }
  async resume(token: string): Promise<Answer> {
    this.token = token;
    return this.take(await this.ask({ op: 'resume' }));
  }
  async createKingdom(name: string): Promise<string> {
    const a = await this.ask({ op: 'create_kingdom', name });
    if (!a.ok) throw new Error(errorText(String(a.error)));
    return String((a as any).code ?? (a as any).kingdom?.code);
  }
  /** One realm op of a Kingdom (realm_get, realm_give, realm_build, realm_attack ...): the server answers the Kingdom's view. */
  realm(kingdom: string, op: string, extra: Record<string, unknown> = {}): Promise<Answer> {
    return this.ask({ op, kingdom, ...extra });
  }
  vaultGet(): Promise<Answer> { return this.ask({ op: 'vault_get' }); }
  vaultPut(rev: number, roster: unknown, chest: unknown): Promise<Answer> { return this.ask({ op: 'vault_put', rev, roster, chest }); }
  makeInvite(kingdom: string): Promise<Answer> { return this.ask({ op: 'make_invite', kingdom }); }
  join(invite: string): Promise<Answer> { return this.ask({ op: 'join', invite }); }
  /** What an invite or friend link opens (valid, kingdom, kingdom_name, by_name); needs no sign-in. */
  inviteInfo(invite: string): Promise<Answer> { return this.accounts.request({ op: 'invite_info', invite }); }
  /** A guest account from a Kingdom's friend link: a name is all it takes. */
  async asGuest(invite: string, name: string): Promise<Answer> { this.token = ''; return this.take(await this.ask({ op: 'guest', invite, name })); }
  /** A guest keeps the account with an email and a password (the answer carries the recovery key). */
  async claim(email: string, password: string): Promise<Answer> { return this.take(await this.ask({ op: 'claim', email, password })); }
  /** Back into an account with the recovery key: sets a new password (the answer carries a new recovery key). */
  async recover(email: string, key: string, password: string): Promise<Answer> { this.token = ''; return this.take(await this.ask({ op: 'recover', email, key, password })); }
  /** Mails a reset code (the same answer whether or not the address has an account; "no_mail" when the server can not mail). */
  forgot(email: string): Promise<Answer> { return this.accounts.request({ op: 'forgot', email }); }
  /** Sets a new password with the mailed code (the answer carries a new recovery key). */
  async reset(email: string, code: string, password: string): Promise<Answer> { this.token = ''; return this.take(await this.ask({ op: 'reset', email, code, password })); }
  /** The Kingdom's members with roles (any member asks). */
  members(kingdom: string): Promise<Answer> { return this.ask({ op: 'members', kingdom }); }
  kick(kingdom: string, account: number): Promise<Answer> { return this.ask({ op: 'kick', kingdom, account }); }
  setRole(kingdom: string, account: number, role: 'admin' | 'player'): Promise<Answer> { return this.ask({ op: 'set_role', kingdom, account, role }); }
  /** The Kingdom's standing friend link code (any member). */
  friendLink(kingdom: string): Promise<Answer> { return this.ask({ op: 'friend_link', kingdom }); }
}

/** The room of a Kingdom, from this player's side: the WorldLink and the games it starts. */
export class OnlineRoom {
  link: any = null;
  transport!: HubTransportAdapter;
  endedReason = '';
  /** A running descent (dungeon, Survivors ...) of this player, if one started. */
  descent: any = null;
  /** What kind of game the descent is: dungeon, survivors, siege, attack, world. */
  descentKind = '';
  duel: Duel | null = null;
  duelReported = false;
  duelResults: { winner: number; ids: number[] }[] = [];
  descentSetups: { setup: any; ids: number[] }[] = [];
  refusals: string[] = [];
  said: string[] = [];
  private pump: ReturnType<typeof setInterval> | null = null;

  constructor(public opts: ClientOptions, public sheet: any, public slot = 0) {
    PartyNet.forced = opts.net === 'rollback' ? PartyNet.ROLLBACK : PartyNet.OWNER;
  }

  /** Enters the Kingdom's room; resolves when the server has welcomed this player (it knows its id). */
  enter(kingdom: string, token: string): Promise<void> {
    const rules = this.opts.rules ?? (CharacterSheet as any)._default_rules();
    const ws = new WsHubTransport(this.opts.url, this.opts.wsFactory);
    this.transport = new HubTransportAdapter(ws);
    return new Promise<void>((resolve, reject) => {
      let done = false;
      const timer = setTimeout(() => fail('The server did not answer. Try again in a moment.'), this.opts.welcomeMs ?? 15000);
      const fail = (why: string) => {
        if (done) return;
        done = true; clearTimeout(timer);
        this.close();
        reject(new Error(why));
      };
      this.transport.failed.$connect((why: string) => fail(why));
      this.transport.connected.$connect(() => {
        const link: any = new WorldLink(this.transport, false, this.sheet, rules);
        this.link = link;
        if (this.opts.makeLink) link.use_mesh(PeerMeshAdapter.create(this.opts.makeLink));
        this.hook();
        link.welcomed.$connect(() => { if (done) return; done = true; clearTimeout(timer); link.ask_server('SLOT|' + this.slot); resolve(); });
      });
      ws.enter(kingdom, token);
    });
  }

  /** Why the link ended ('' while it holds). A game that holds the link has taken the room's listeners, so the link's own flag counts too. */
  lost(): string { return this.endedReason || (this.link?._over ? String(WorldLink.LOST) : ''); }

  private hooked: Array<[any, (...a: any[]) => void]> = [];
  /** The room's listeners on the link (again after a game has let go of them). Calling it again replaces the earlier ones: each call used to add a second
   *  set, so after one run every refusal, duel result and started descent was heard (and kept) twice. */
  hook(): void {
    const link = this.link;
    for (const [sig, cb] of this.hooked) sig.$disconnect(cb);
    this.hooked = [];
    const on = (sig: any, cb: (...a: any[]) => void) => { sig.$connect(cb); this.hooked.push([sig, cb]); };
    on(link.ended, (reason: string) => { this.endedReason = reason; });
    on(link.descent_started, (setup: any, ids: number[]) => this.onDescentStarted(setup, ids));
    on(link.descent_refused, (why: string) => { this.refusals.push(String(why)); });
    on(link.server_said, (text: string) => { this.said.push(String(text)); });
    on(link.duel_started, (seed: number, ids: number[]) => this.onDuelStarted(seed, ids));
    on(link.duel_packet, (packet: string) => this.duel?.receive(packet, Date.now()));
    on(link.duel_ended, (winner: number, ids: number[]) => { this.duelResults.push({ winner, ids: [...ids] }); this.duel = null; });
  }

  /** The fighter a duelist fights as: this player's own code, or the sheet the room holds for the other. */
  duelFighter(id: number): any {
    const catalog = G.res('res://data/training_catalog.tres');
    const base = G.res('res://data/fighters/player.tres');
    let sheet = id === this.myId ? CharacterSheet.from_code(this.link.my_code, this.opts.rules ?? (CharacterSheet as any)._default_rules()) : this.link.remotes.get(id).sheet;
    if (!sheet) sheet = this.sheet;
    return sheet.to_preset(catalog.presets, base);
  }

  /** The rules of a duel on the dueling ground: the courtyard's walls at fight speed (Courtyard.duel_config). */
  static duelConfig(): any {
    const layout = G.res('res://data/kingdom/courtyard.tres');
    const config = G.res('res://data/sim_config.tres').$duplicate();
    config.arena_half_width = layout.half_width();
    config.arena_half_height = layout.half_height();
    config.walk_speed_increase_percent = 0;
    config.walk_speed_exempt = [];
    return config;
  }

  private onDuelStarted(seed: number, ids: number[]): void {
    const side = ids.indexOf(this.myId);
    if (side < 0) return;
    if (!this.link.remotes.has(ids[1 - side])) { this.link.report_duel(ids[1 - side]); return; }
    const layout = G.res('res://data/kingdom/courtyard.tres');
    const presets = [this.duelFighter(ids[0]), this.duelFighter(ids[1])];
    this.duel = new Duel(seed, side, ids, presets, layout.duel_marks, OnlineRoom.duelConfig());
    this.duelReported = false;
  }

  /** One tick of the running duel with this player's packed input (rollback session). Returns whether the sim advanced. */
  stepDuel(input: number, nowMs = Date.now()): boolean {
    const d = this.duel;
    if (!d) return false;
    this.link.poll();
    const advanced = d.step(input, nowMs);
    for (const packet of d.session.outgoing) this.link.send_duel_packet(packet);
    d.session.outgoing.length = 0;
    if (d.over() && !this.duelReported) {
      this.duelReported = true;
      this.link.report_duel(d.winner_id());
    }
    return !!advanced;
  }

  /** Runs the room's pump (poll and the 60-tick send) on a timer; the page and the tests use it while no game has the link. */
  startPump(ms = 1000 / 60): void {
    if (this.pump) return;
    this.pump = setInterval(() => this.idle(), ms);
  }
  stopPump(): void { if (this.pump) clearInterval(this.pump); this.pump = null; }
  idle(): void {
    if (!this.link) return;
    this.link.poll();
    if (!this.descent && !this.duel) this.link.idle_tick();
  }

  get myId(): number { return this.link?.my_id ?? -1; }
  remoteIds(): number[] { return this.link ? [...this.link.remotes.keys()] : []; }

  private onDescentStarted(setup: any, ids: number[]): void {
    const plain = setup;
    this.descentSetups.push({ setup: plain, ids: [...ids] });
    if (!ids.includes(this.myId) || this.duel) return;
    if (this.descent) return;
    const back = new G.GDDict();
    const W: any = WorldLink;
    if (Number(plain.$get('theme', 0)) === SurvivorGame.SURVIVOR_KIND) { this.descentKind = 'survivors'; this.descent = new OnlineSurvivors(this.link, plain, ids, back); }
    else if (W.is_siege_setup(plain)) { this.descentKind = 'siege'; /* attack and defence are sieges whose kit says so (descent.mode) */ this.descent = new OnlineSiege(this.link, plain, ids, back); }
    else if (W.is_world_setup(plain)) { this.descentKind = 'world'; this.descent = new OnlineOuting(this.link, plain, ids, back); }
    else { this.descentKind = 'dungeon'; this.descent = new OnlineDescent(this.link, plain, ids); }
  }

  /** One tick of the running descent with this player's packed input; false while it still waits for the party. */
  stepDescent(input: number): boolean {
    if (!this.descent) return false;
    this.link.poll();
    const ok = this.descent.step(input);
    this.link.tick_room?.();
    return !!ok;
  }
  leaveDescent(): void {
    this.descent?.leave();
    this.link?.leave_descent();
    this.descent = null;
    this.descentKind = '';
    this.hook();
  }

  close(): void {
    this.stopPump();
    try { this.link?.close(); } catch { /* closed */ }
    try { this.transport?.close(); } catch { /* closed */ }
  }
}

export { NetInput, DungeonGame, G };
