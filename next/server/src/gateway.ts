import { WebSocketServer, WebSocket } from "ws";
import { createServer, type Server as HttpServer } from "node:http";
import { cleanCode, randomCode } from "./codes.js";
import type { ServerState } from "./serverState.js";
import { fail } from "./kingdomBook.js";
import { WorldHost, type Rect, type Setup, type Saved, isSiegeSetup, isWorldSetup, isSurvivorSetup, isDefenceSetup, isPartyTheme } from "./rooms/worldHost.js";
import { DungeonSaves, KIND_DUNGEON } from "./rooms/dungeonSaves.js";
import { PartyKeeper, SiegeKeeper, type Keeper, type RewardPayer, type Who } from "./rooms/keepers.js";
import { characterName } from "./rooms/names.js";
import type { Doc } from "./store.js";

export const MAX_ROOMS = 100;
export const EMPTY_ROOM_TICKS = 1800;
export const SAVED_REFRESH_TICKS = 600;
export const GREETING_TICKS = 600;
export const REFUSAL_TICKS = 6;
export const MAX_REQUESTS = 20;
export const LOSSY_LIMIT = 16 * 1024;
export const PING_MS = 20000;
export const CLOSE_GRACE_MS = 1500;
export const MAX_PAYLOAD = 4 * 1024 * 1024;

export interface Layout {
  spawn: { x: number; y: number };
  hall: Rect;
  arenaYard: Rect;
  worldYard: Rect;
  siegeYard: Rect;
  mapYard: Rect;
  pitYard: Rect;
}

/** The courtyard's yards (data/kingdom/courtyard.tres), spawn in sim units, the yards in pixels. */
export const COURTYARD: Layout = {
  spawn: { x: 0 * 100, y: 300 * 100 },
  hall: { x: 460, y: 610, w: 300, h: 230 },
  arenaYard: { x: -770, y: 585, w: 270, h: 150 },
  worldYard: { x: -90, y: 880, w: 180, h: 160 },
  siegeYard: { x: 120, y: -630, w: 220, h: 164 },
  mapYard: { x: -360, y: -760, w: 240, h: 200 },
  pitYard: { x: 580, y: -380, w: 630, h: 320 },
};

type Room = {
  code: string;
  host: WorldHost;
  emptyTicks: number;
  kingdom: boolean;
  slots: Map<number, number>;
  keepers: Keeper[];
  keeperOf: Map<number, Keeper>;
  keeperOfRun: Map<number, Keeper>;
  saves: DungeonSaves | null;
};

type Client = { id: number; ws: WebSocket; room: Room | null; open: boolean; address: string; alive: boolean };

const text = (data: unknown): string => (typeof data === "string" ? data : Buffer.isBuffer(data) ? data.toString("utf8") : Array.isArray(data) ? Buffer.concat(data as Buffer[]).toString("utf8") : Buffer.from(data as ArrayBuffer).toString("utf8"));

/**
 * The server's front door (scripts/server/gateway.gd): accepts WebSockets, lets a client create or
 * join an anonymous room ("G|CREATE", "G|JOIN|CODE" when there are no accounts) or, with accounts, ask
 * about its account ("S|" + JSON) and enter a Kingdom's room ({"op":"enter","token","kingdom"}). After
 * the first answer a text is "c" (reliable channel) or "i" (unordered) + the message.
 */
export class Gateway {
  rooms = new Map<string, Room>();
  payer: RewardPayer | null = null;
  layout: Layout = COURTYARD;
  private clients = new Map<number, Client>();
  private waiting = new Map<number, number>();
  private requests = new Map<number, number>();
  private accountOf = new Map<number, number>();
  private refused = new Map<number, number>();
  private nextId = 1;
  private ticks = 0;
  private http: HttpServer;
  private wss: WebSocketServer;
  private pingTimer?: NodeJS.Timeout;
  dropped = 0;
  onRoomOpened: (code: string) => void = () => {};
  onRoomClosed: (code: string) => void = () => {};

  constructor(public state: ServerState | null = null) {
    this.http = createServer((req, res) => {
      // A plain GET answers a health check (Fly's TCP check only needs the port).
      res.writeHead(200, { "content-type": "text/plain" });
      res.end("Kingdom Fighters game server\n");
    });
    this.wss = new WebSocketServer({ server: this.http, maxPayload: MAX_PAYLOAD, perMessageDeflate: false });
    this.wss.on("connection", (ws, req) => this.onConnected(ws, String(req.headers["fly-client-ip"] ?? req.socket.remoteAddress ?? "")));
    if (state) {
      state.isOnline = (account, kingdom) => this.isOnline(account, kingdom);
      state.on("membership_ended", (kingdom: string, account: number) => this.membershipEnded(kingdom, account));
      state.on("account_disabled", (account: number) => this.accountDisabled(account));
    }
    this.pingTimer = setInterval(() => this.heartbeat(), PING_MS);
    this.pingTimer.unref();
  }

  /** One ping round: a client that answered none of the last one is dead (a phone that lost its signal or was locked never closes the line): it is cut, so its
   *  player leaves the room instead of standing in it for ever, and a run's owner is not waited for. */
  heartbeat(): void {
    for (const c of [...this.clients.values()]) {
      if (c.ws.readyState !== WebSocket.OPEN) continue;
      if (!c.alive) { c.ws.terminate(); continue; }
      c.alive = false;
      try { c.ws.ping(); } catch { /* closing */ }
    }
  }

  listen(port: number, host = "0.0.0.0"): Promise<number> {
    return new Promise((resolve, reject) => {
      this.http.once("error", reject);
      this.http.listen(port, host, () => resolve((this.http.address() as { port: number }).port));
    });
  }

  connections(): number {
    return this.clients.size;
  }
  players(): number {
    let n = 0;
    for (const r of this.rooms.values()) n += r.host.count();
    return n;
  }

  async close(): Promise<void> {
    clearInterval(this.pingTimer);
    for (const room of [...this.rooms.values()]) this.closeRoom(room);
    for (const c of this.clients.values()) c.ws.close(1001, "server stopping");
    // A client that does not answer the closing handshake must not hold the stop (and the last save) up: it is cut after a moment.
    const cut = setTimeout(() => { for (const c of this.clients.values()) c.ws.terminate(); }, CLOSE_GRACE_MS);
    cut.unref();
    await new Promise<void>((r) => this.wss.close(() => r()));
    clearTimeout(cut);
    await new Promise<void>((r) => this.http.close(() => r()));
  }

  // ---- connections ----
  private onConnected(ws: WebSocket, address: string): void {
    const id = this.nextId++;
    const c: Client = { id, ws, room: null, open: true, address, alive: true };
    this.clients.set(id, c);
    this.waiting.set(id, 0);
    this.requests.set(id, 0);
    ws.on("message", (data, isBinary) => {
      c.alive = true;
      if (isBinary) return;
      // One bad or late message must never take the server (and every room on it) down.
      try { this.onMessage(c, text(data)); } catch (e) { console.error("message failed:", e); }
    });
    // Any answer to a ping (or any message) shows the line is alive.
    ws.on("pong", () => { c.alive = true; });
    ws.on("close", () => this.onClosed(c));
    ws.on("error", () => {});
  }

  private onClosed(c: Client): void {
    c.open = false;
    this.waiting.delete(c.id);
    this.refused.delete(c.id);
    this.requests.delete(c.id);
    this.accountOf.delete(c.id);
    this.clients.delete(c.id);
    const room = c.room;
    if (room && this.rooms.has(room.code)) room.host.peerLeft(String(c.id));
  }

  private sendTo(id: number, msg: string, lossy = false): void {
    const c = this.clients.get(id);
    if (!c || c.ws.readyState !== WebSocket.OPEN) return;
    if (lossy && c.ws.bufferedAmount > LOSSY_LIMIT) {
      this.dropped += 1;
      return;
    }
    c.ws.send(msg);
  }

  /** Hangs up on a client; `why` is the close reason the page reads ("replaced", "removed"): a page that is told so does not come back by itself. */
  private kick(id: number, why = "kicked"): void {
    this.clients.get(id)?.ws.close(1000, why);
  }

  private onMessage(c: Client, msg: string): void {
    if (c.room) {
      if (msg.length > 1) c.room.host.message(String(c.id), msg[0] === "c" ? "ctl" : "inp", msg.slice(1));
      return;
    }
    if (msg.startsWith("S|")) {
      void this.request(c, msg.slice(2));
      return;
    }
    const parts = msg.split("|");
    if (parts[0] !== "G" || parts.length < 2) return;
    if (this.state) {
      this.refuse(c, "Sign in to enter a Kingdom.");
      return;
    }
    if (parts[1] === "CREATE") {
      if (this.rooms.size >= MAX_ROOMS) this.refuse(c, "The game server is full. Try again later.");
      else this.enter(c, this.openRoom());
    } else if (parts[1] === "JOIN") {
      const code = cleanCode(parts.slice(2).join("|"));
      const room = this.rooms.get(code);
      if (room) this.enter(c, room);
      else this.refuse(c, "No server with that code.");
    }
  }

  private async request(c: Client, json: string): Promise<void> {
    this.requests.set(c.id, (this.requests.get(c.id) ?? 0) + 1);
    if (!this.state || (this.requests.get(c.id) ?? 0) > MAX_REQUESTS) {
      this.refuse(c, "The game server does not take that.");
      return;
    }
    let op: Doc;
    try {
      op = JSON.parse(json);
      if (!op || typeof op !== "object" || Array.isArray(op)) { this.sendTo(c.id, "S|" + JSON.stringify(fail("invalid"))); return; }
    } catch {
      this.sendTo(c.id, "S|" + JSON.stringify(fail("invalid")));
      return;
    }
    if (String(op.op ?? "") === "enter") {
      try { this.enterKingdom(c, op); } catch (e) { console.error("enter failed:", e); this.refuse(c, "The game server could not take you in. Try again."); }
      return;
    }
    // Whatever the client wrote, `_from` is where the connection really is.
    op._from = c.address;
    let answer: Doc;
    try {
      answer = await this.state.handle(op);
    } catch (e) {
      console.error("request failed:", e);
      answer = fail("server_error");
    }
    this.sendTo(c.id, "S|" + JSON.stringify(answer));
  }

  private enterKingdom(c: Client, op: Doc): void {
    const state = this.state!;
    const account = state.accounts.accountFor(String(op.token ?? ""), state.rules.session_days);
    const code = cleanCode(String(op.kingdom ?? ""));
    if (!account) this.refuse(c, "Sign in again.");
    else if (state.kingdoms.roleOf(code, account.id) === "") this.refuse(c, "You are not in that Kingdom.");
    else if (!this.rooms.has(code) && this.rooms.size >= MAX_ROOMS) this.refuse(c, "The game server is full. Try again later.");
    else {
      // The same account twice (a refreshed page): the old connection goes.
      for (const other of this.clients.values()) {
        if (other.id !== c.id && this.accountOf.get(other.id) === account.id && other.room && other.room.code === code) this.kick(other.id, "replaced");
      }
      this.accountOf.set(c.id, account.id);
      this.enter(c, this.rooms.get(code) ?? this.openRoom(code));
    }
  }

  private enter(c: Client, room: Room): void {
    this.waiting.delete(c.id);
    c.room = room;
    this.sendTo(c.id, "G|OK|" + room.code);
    room.host.peerJoined(String(c.id));
  }

  private refuse(c: Client, why: string): void {
    this.sendTo(c.id, "G|ERR|" + why);
    this.waiting.delete(c.id);
    this.refused.set(c.id, REFUSAL_TICKS);
  }

  // ---- rooms ----
  private openRoom(kingdomCode = ""): Room {
    const kingdom = kingdomCode !== "";
    let code = kingdom ? kingdomCode : randomCode();
    while (!kingdom && this.rooms.has(code)) code = randomCode();
    const state = this.state;
    const room: Room = {
      code, host: null as unknown as WorldHost, emptyTicks: 0, kingdom, slots: new Map(), keepers: [], keeperOf: new Map(), keeperOfRun: new Map(), saves: null,
    };
    const host = new WorldHost({
      send: (peer, channel, msg) => {
        if (channel === "ctl") this.sendTo(Number(peer), "c" + msg);
        else this.sendTo(Number(peer), "i" + msg, true);
      },
      kick: (peer) => this.kick(Number(peer)),
    });
    room.host = host;
    const L = this.layout;
    host.spawn = L.spawn;
    host.hall = L.hall;
    host.arenaYard = L.arenaYard;
    host.worldYard = L.worldYard;
    host.siegeYard = L.siegeYard;
    host.mapYard = L.mapYard;
    host.pitYard = L.pitYard;
    if (kingdom) {
      if (state) {
        room.saves = new DungeonSaves(state.store, code);
        room.saves.knownAccount = (a) => state.accounts.accounts.has(a);
        host.keptGame = (id) => this.keptGame(room, id) as any;
        host.on("descent_resumed", (run: number, kept: Doc) => this.roomResumed(room, run, kept));
        host.on("live_close_asked", (id: number) => this.roomCloseLive(room, id));
        host.siegeKit = (_r, threat) => state.realmEngine.siegeKit(code, threat);
        host.attackKit = (_r, territory) => state.realmEngine.attackKit(code, territory);
        host.defenceKit = () => state.realmEngine.defenceKit(code);
        this.refreshSaved(room);
      }
      host.on("server_asked", (id: number, t: string) => this.roomAsked(room, id, t));
    }
    host.on("descent_started", (setup: Setup, ids: number[]) => this.roomDescent(room, setup, ids));
    host.on("descent_relayed", (from: number, packet: string) => room.keeperOf.get(from)?.receive(from, packet));
    host.on("descent_left", (id: number, last: number) => {
      const k = room.keeperOf.get(id);
      if (!k) return;
      k.left(id, last);
      room.keeperOf.delete(id);
    });
    host.on("descent_joined", (run: number, seat: number, id: number, frame: number) => this.roomJoined(room, run, seat, id, frame));
    host.on("descent_join_cancelled", (run: number, _seat: number, id: number) => {
      room.keeperOfRun.get(run)?.cancelJoin(id);
      room.keeperOf.delete(id);
    });
    this.rooms.set(code, room);
    this.onRoomOpened(code);
    return room;
  }

  private who(room: Room, id: number): Who {
    const peer = room.host.peerOf(id);
    return { account: peer !== "" ? this.accountOf.get(Number(peer)) ?? 0 : 0, slot: room.slots.get(id) ?? -1 };
  }

  private keeperName(room: Room): (who: Who, id: number) => string {
    return (who, id) => {
      const sheet = who.account > 0 ? this.state?.characterOf(who.account, who.slot) : null;
      return sheet ? characterName(sheet) : room.host.remotes.get(id)?.name ?? "";
    };
  }

  private roomAsked(room: Room, id: number, t: string): void {
    const parts = t.split("|");
    switch (parts[0]) {
      case "SLOT":
        if (parts.length > 1) room.slots.set(id, parseInt(parts[1]) || 0);
        break;
      case "BOARD":
        room.host.tell(id, "BOARD|" + JSON.stringify(this.state && room.kingdom ? this.state.kingdoms.timesOf(room.code, thisWeek(this.state.now())) : []));
        break;
      case "CKPT": {
        // "CKPT|frame|xp0,xp1,xp2,xp3|text": the game of a seated player, to keep; "CKPT|-": cleared or lost.
        const k = room.keeperOf.get(id);
        if (!k || parts.length <= 1) break;
        if (parts[1] === "-") k.keep(id, 0, [], "-");
        else if (parts.length > 3) k.keep(id, parseInt(parts[1]) || 0, parts[2].split(",").map((n) => parseInt(n) || 0), parts.slice(3).join("|"));
        break;
      }
      case "CHEST":
      case "REPORT":
      case "SIEGE": {
        const k = room.keeperOf.get(id);
        if (k) k.ask(id, parts);
        else if (parts[0] === "CHEST") room.host.tell(id, "CHEST|{}");
        break;
      }
      default:
        // SURVIVE, WORLD, SIEGEPAY: the player's game paid itself on the device; the server only stores.
        break;
    }
  }

  private roomDescent(room: Room, setup: Setup, ids: number[]): void {
    const state = this.state;
    const players = ids.map((id) => this.who(room, id));
    const send = (id: number, t: string) => room.host.tell(id, t);
    let keeper: Keeper;
    if (isSiegeSetup(setup) && state) {
      keeper = new SiegeKeeper(setup, ids, players, room.code, state.now(), state.realmEngine, send, isDefenceSetup(setup));
    } else if (isWorldSetup(setup)) {
      keeper = new PartyKeeper(setup, ids, players, null, null, send, this.keeperName(room), this.payer);
    } else {
      keeper = new PartyKeeper(setup, ids, players, room.saves, null, send, this.keeperName(room), this.payer, isSurvivorSetup(setup));
    }
    if (room.kingdom) keeper.kingdom = room.code;
    room.keepers.push(keeper);
    room.keeperOfRun.set(Number(setup.run ?? 0), keeper);
    for (const id of ids) if (id >= 0) room.keeperOf.set(id, keeper);
  }

  private keptGame(room: Room, id: number): Doc | null {
    for (const k of room.keepers) if (k.keeps(id)) return null;
    return room.saves?.getSave(id) ?? null;
  }

  private roomResumed(room: Room, run: number, kept: Doc): void {
    const survivors = isPartyTheme(Number(kept.setup.theme));
    const keeper = new PartyKeeper(kept.setup, [], [], room.saves, kept, (id, t) => room.host.tell(id, t), this.keeperName(room), this.payer, survivors);
    if (room.kingdom) keeper.kingdom = room.code;
    room.keepers.push(keeper);
    room.keeperOfRun.set(run, keeper);
  }

  private roomJoined(room: Room, run: number, seat: number, id: number, frame: number): void {
    const keeper = room.keeperOfRun.get(run);
    if (!keeper) return;
    keeper.join(seat, id, this.who(room, id), frame, room.host.remotes.get(id)?.code ?? "");
    room.keeperOf.set(id, keeper);
  }

  private refreshSaved(room: Room): void {
    if (!room.saves || !this.state) return;
    const live = room.keepers.filter((k) => k.saveId > 0).map((k) => k.saveId);
    room.host.setSaved(room.saves.listing(live, this.state.rules.slot_idle_minutes * 60) as Saved[]);
  }

  /** A player asks the Gatekeeper to close the Kingdom's live dungeon. */
  private roomCloseLive(room: Room, id: number): void {
    const state = this.state!;
    const saves = room.saves;
    const entry = saves?.slot(KIND_DUNGEON);
    if (!saves || !entry) return room.host.notice(id, "There is no dungeon to close.");
    if (room.keepers.length > 0 || room.host.runsUnderWay().size > 0) return room.host.notice(id, "Somebody is down there: close it when everyone is up.");
    const peer = room.host.peerOf(id);
    const account = peer !== "" ? this.accountOf.get(Number(peer)) ?? 0 : 0;
    const members: Doc[] = entry.members ?? [];
    const abandoned = DungeonSaves.holdsChests(entry, saves.knownAccount) && state.rules.slot_idle_minutes > 0
      && saves.now() - Number(entry.saved_at) > state.rules.slot_idle_minutes * 60;
    if (!abandoned && members.length > 0 && !members.some((m) => Number(m.account) === account)) {
      return room.host.notice(id, "Only the adventurers of that dungeon can close it.");
    }
    const paid = this.closeLive(saves, entry);
    this.refreshSaved(room);
    room.host.notice(id, paid > 0 ? `The dungeon is closed. ${paid} unopened chest${paid === 1 ? "" : "s"} went to ${paid === 1 ? "its owner's" : "their owners'"} Armory.` : "The dungeon is closed.");
  }

  /** Closes the Kingdom's live dungeon `entry`: every member who hasn't opened their chest gets it opened into their Armory (when a payer is plugged in). */
  private closeLive(saves: DungeonSaves, entry: Doc): number {
    let paid = 0;
    if (entry.cleared && this.payer?.chest && this.state) {
      for (const m of entry.members ?? []) {
        if (!m.opened && Number(m.account) > 0 && this.state.accounts.accounts.has(Number(m.account))) {
          if (this.payer.chest({ account: Number(m.account), slot: Number(m.slot) }, Number(m.seat), entry.setup, !!entry.boss, -1)) paid++;
        }
      }
    }
    saves.remove(Number(entry.id));
    return paid;
  }

  private closeIdleSlots(room: Room): void {
    const minutes = this.state!.rules.slot_idle_minutes;
    if (minutes <= 0 || room.keepers.length > 0 || room.host.runsUnderWay().size > 0 || !room.saves) return;
    for (const entry of room.saves.idle(minutes * 60)) this.closeLive(room.saves, entry);
  }

  private closeRoom(room: Room): void {
    for (const k of room.keepers) k.retire();
    // A client left in a closed room would sit on its open socket, answered by nobody: it is hung up on, so its page enters again.
    for (const c of [...this.clients.values()]) if (c.room === room) { c.room = null; this.kick(c.id, "closed"); }
    room.host.close();
    this.rooms.delete(room.code);
    this.onRoomClosed(room.code);
  }

  // ---- ticks ----
  /** Once per 1/60 s. */
  tick(): void {
    this.ticks += 1;
    for (const room of [...this.rooms.values()]) {
      try {
        this.tickRoom(room);
      } catch (e) {
        // A room that fails is closed; the others, and the timer, go on.
        console.error(`room ${room.code} failed:`, e);
        try { this.closeRoom(room); } catch { /* gone */ }
      }
    }
    this.tickClients();
  }

  private tickRoom(room: Room): void {
    {
      room.host.tickRoom();
      for (const k of [...room.keepers]) {
        k.tick();
        if (k.done()) {
          room.keepers.splice(room.keepers.indexOf(k), 1);
          k.retire();
          this.refreshSaved(room);
          for (const [run, kk] of room.keeperOfRun) if (kk === k) room.keeperOfRun.delete(run);
        }
      }
      if (room.saves && this.state && (this.ticks + hash(room.code)) % SAVED_REFRESH_TICKS === 0) {
        room.saves.expire();
        this.closeIdleSlots(room);
        this.refreshSaved(room);
      }
      if (room.host.count() === 0) {
        room.emptyTicks += 1;
        if (room.emptyTicks > EMPTY_ROOM_TICKS) this.closeRoom(room);
      } else room.emptyTicks = 0;
    }
  }

  private tickClients(): void {
    for (const [id, n] of [...this.refused]) {
      if (n - 1 <= 0) {
        this.refused.delete(id);
        this.kick(id);
      } else this.refused.set(id, n - 1);
    }
    for (const [id, n] of [...this.waiting]) {
      if (n + 1 > GREETING_TICKS) {
        this.waiting.delete(id);
        this.kick(id);
      } else this.waiting.set(id, n + 1);
    }
  }

  // ---- accounts ----
  private isOnline(account: number, kingdom: string): boolean {
    for (const [id, a] of this.accountOf) if (a === account && this.clients.get(id)?.room?.code === kingdom) return true;
    return false;
  }
  private membershipEnded(kingdom: string, account: number): void {
    for (const c of this.clients.values()) if (c.room?.code === kingdom && (account === 0 || this.accountOf.get(c.id) === account)) this.kick(c.id, "removed");
  }
  private accountDisabled(account: number): void {
    for (const [id, a] of this.accountOf) if (a === account) this.kick(id, "removed");
  }
}

function hash(s: string): number {
  let h = 0;
  for (const ch of s) h = (h * 31 + ch.charCodeAt(0)) | 0;
  return Math.abs(h);
}

/** The calendar week of unix seconds (DeepConfig.week_of). */
function thisWeek(unix: number): number {
  return Math.trunc((Math.trunc(unix / 86400) + 3) / 7);
}
