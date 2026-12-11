import { EventEmitter } from "node:events";
import {
  DEEP, DungeonRng, FLOOR_LEVELS, MAX_PARTY, MAX_THREAT, SIEGE_KIND, SIEGE_SEATS, SURVIVOR_KIND, THEME_COUNT, UNITS_PER_PX,
  WORLD_KIND, WORLD_REGIONS, REGION_SCRAPMOOR, dailySeed, maxMonsterLevel, randomSeed,
} from "./gameConstants.js";
import type { Result } from "../kingdomBook.js";

/**
 * The room's host, as the game server plays it (the dedicated side of scripts/net/world_link.gd):
 * who is in the shared courtyard, duels and challenges, descents (dungeons, Survivors, Open World,
 * sieges), runs a newcomer can join, kept dungeons, and the relays of the party netcode. Same
 * wire messages as the Godot host, so the game's own WorldLink talks to it unchanged. It holds
 * no player of its own (there is no player 0) and calls `tickRoom()` every tick (60 a second).
 */

export type Rect = { x: number; y: number; w: number; h: number };
export const hasPoint = (r: Rect, px: number, py: number) => px >= r.x && py >= r.y && px < r.x + r.w && py < r.y + r.h;

export const MAX_PLAYERS = 8;
export const SEND_EVERY = 3;
export const TIMEOUT_TICKS = 1800;
export const KEEPALIVE_TICKS = 60;
export const DESCENT_TIMEOUT_TICKS = 240;
/** A player who has just gone down is building the floor (art decoded, shaders compiled: a phone can freeze for several seconds): for this long
 *  after the descent starts (or the player joins it) the silence allowed is DESCENT_START_TIMEOUT_TICKS, not DESCENT_TIMEOUT_TICKS. */
export const DESCENT_START_GRACE_TICKS = 1800;
export const DESCENT_START_TIMEOUT_TICKS = 900;
export const JOIN_LEAD_FRAMES = 60;
export const JOIN_ROUND = 30;
export const DIRECT_LEAVE_MARGIN = 8;
export const JOIN_TIMEOUT_TICKS = 1500;
export const STATE_PIECE = 8000;
export const CHALLENGE_DECLINED = 0;
export const CHALLENGE_GONE = 2;

export const ATTACK_REFUSALS: Record<string, string> = {
  own: "That land is yours already.", attacking: "A fight is on already.",
  not_adjacent: "Too far: take land beside yours.", limit: "Land limit reached: raise the Keep.",
};
export const DEFENCE_REFUSALS: Record<string, string> = { no_raid: "No raid is in the air, or it has landed." };

export interface HubTransport {
  send(peer: string, channel: "ctl" | "inp", text: string): void;
  kick(peer: string): void;
}

export type Remote = {
  id: number; name: string; deepOpen: number; code: string;
  x: number; y: number; facing: number; silent: number; entry: string;
  /** Ticks left of the loading grace of a descent just begun (see DESCENT_START_GRACE_TICKS). */
  grace?: number;
};

export type Setup = {
  seed: number; theme: number; level: number; monster_level: number; mode: number; daily: boolean; weekly: boolean;
  territory?: number; defend?: boolean; run?: number; made_for?: number; kit?: any;
  join_frame?: number; seat?: number; provider?: number;
};

type RunInfo = {
  setup: Setup; seats: number[]; names: string[];
  joining: { id: number; seat: number; frame: number; ticks: number } | null;
  sid?: number; frame?: number; text?: string;
};

export type Saved = {
  id: number; theme: number; level: number; monster_level: number; mode: number; names: string[]; cleared?: boolean; closes_in?: number;
};

export type Kept = { setup: Setup; names: string[]; frame: number; text: string };

/** Splits like GDScript's `split(sep, true, maxsplit)`: at most maxsplit+1 parts, the rest in the last. */
export function splitMax(text: string, sep: string, maxsplit: number): string[] {
  const out: string[] = [];
  let rest = text;
  while (out.length < maxsplit) {
    const at = rest.indexOf(sep);
    if (at < 0) break;
    out.push(rest.slice(0, at));
    rest = rest.slice(at + sep.length);
  }
  out.push(rest);
  return out;
}
export const toInt = (s: string | undefined): number => {
  const n = parseInt(s ?? "", 10);
  return Number.isNaN(n) ? 0 : n;
};
const idsOf = (text: string): number[] => text.split(",").filter((p) => p !== "").map(toInt);

/** How many frames a party packet (split on ";") makes known in a row (PartySession.frames_sent). */
export function framesSent(parts: string[]): number {
  const count = (s: string) => (s === "" ? 0 : s.split(",").length);
  let sent = toInt(parts[1]) + count(parts[6]);
  if (parts.length >= 8 && parts[7] !== "") {
    const head = splitMax(parts[7], ":", 1);
    if (head.length === 2) sent = Math.min(sent, toInt(head[0]) + count(head[1]));
  }
  return sent;
}

export const isPartyTheme = (theme: number) => theme === SURVIVOR_KIND;
export const isSurvivorSetup = (s: Setup) => isPartyTheme(s.theme ?? 0);
export const isWorldSetup = (s: Setup) => (s.theme ?? 0) === WORLD_KIND;
export const isSiegeSetup = (s: Setup) => (s.theme ?? 0) === SIEGE_KIND;
export const isAttackSetup = (s: Setup) => isSiegeSetup(s) && (s.territory ?? -1) >= 0;
export const isDefenceSetup = (s: Setup) => isSiegeSetup(s) && !!s.defend && (s.territory ?? -1) < 0;

/** What a hello's character text tells the host: its name and open Depth (CharacterSheet.from_code). */
export function decodeCharacter(code: string): { name: string; deepOpen: number } | null {
  try {
    const d = JSON.parse(code);
    if (!d || typeof d !== "object" || Array.isArray(d)) return null;
    const open = Math.trunc(Number(d.deep_open ?? 0)) || 0;
    return { name: String(d.name ?? "").slice(0, 24), deepOpen: open > 0 ? Math.min(Math.max(open, 1), DEEP.lastDepth) : 0 };
  } catch {
    return null;
  }
}

export class WorldHost extends EventEmitter {
  spawn = { x: 0, y: 0 };
  hall: Rect = { x: 0, y: 0, w: 0, h: 0 };
  arenaYard: Rect = { x: 0, y: 0, w: 0, h: 0 };
  pitYard: Rect = { x: 0, y: 0, w: 0, h: 0 };
  worldYard: Rect = { x: 0, y: 0, w: 0, h: 0 };
  siegeYard: Rect = { x: 0, y: 0, w: 0, h: 0 };
  mapYard: Rect = { x: 0, y: 0, w: 0, h: 0 };
  /** Builds the Kingdom's kits for sieges, attacks and defences; unset: refused. */
  siegeKit?: (requester: number, threat: number) => Result;
  attackKit?: (requester: number, territory: number) => Result;
  defenceKit?: (requester: number) => Result;
  /** Gives the kept game `id` ({setup, names, frame, text, ...}), or null. */
  keptGame?: (id: number) => (Kept & Record<string, any>) | null;
  clock: () => number = () => Math.floor(Date.now() / 1000);

  remotes = new Map<number, Remote>();
  marks = [-1, -1];
  duelists: number[] = [];
  delving = new Set<number>();
  /** The runs under way as every player knows them. */
  runs = new Map<number, { theme: number; level: number; monster_level: number; mode: number; free: number; names: string[] }>();
  private peers = new Map<string, number>();
  private waiting = new Map<string, number>();
  private nextId = 1;
  private frame = 0;
  private over = false;
  private challenges = new Map<number, number>();
  private runMap = new Map<number, RunInfo>();
  private runOf = new Map<number, number>();
  private nextRun = 1;
  private kit: any = {};
  private frames = new Map<number, number>();
  private straight = new Set<number>();
  private seatedAt = new Map<number, number>();
  private savedList: Saved[] = [];

  constructor(private transport: HubTransport) {
    super();
  }

  count(): number {
    return this.remotes.size;
  }
  peerOf(id: number): string {
    for (const [p, i] of this.peers) if (i === id) return p;
    return "";
  }
  playerOf(peer: string): number {
    return this.peers.get(peer) ?? -1;
  }
  isDelving(id: number): boolean {
    return this.delving.has(id);
  }
  /** Hands a run's seat count and run info to the gateway's referees. */
  runsUnderWay(): Map<number, RunInfo> {
    return this.runMap;
  }
  runOfPlayer(id: number): number | undefined {
    return this.runOf.get(id);
  }
  framesOf(id: number): number {
    return this.frames.get(id) ?? 0;
  }

  // ---- transport events ----
  peerJoined(peer: string): void {
    this.waiting.set(peer, 0);
  }
  peerLeft(peer: string): void {
    this.waiting.delete(peer);
    this.drop(peer);
  }

  private send(peer: string, channel: "ctl" | "inp", text: string): void {
    if (peer !== "") this.transport.send(peer, channel, text);
  }
  private toAll(text: string, except = -1): void {
    for (const [peer, id] of this.peers) if (id !== except) this.transport.send(peer, "ctl", text);
  }
  private sendId(id: number, text: string): void {
    for (const [peer, pid] of this.peers) if (pid === id) this.transport.send(peer, "ctl", text);
  }

  /** The server writes to player `id` ("R|" texts). */
  tell(id: number, text: string): void {
    this.send(this.peerOf(id), "ctl", "R|" + text);
  }
  notice(id: number, text: string): void {
    this.send(this.peerOf(id), "ctl", "F|" + text);
  }

  // ---- ticks ----
  tickRoom(): void {
    if (this.over) return;
    this.frame += 1;
    if (this.frame % SEND_EVERY === 0) this.sendState();
    this.watch();
  }

  private sendState(): void {
    for (const [peer, pid] of this.peers) {
      const entries: string[] = [];
      for (const [id, r] of this.remotes) if (id !== pid && r.entry !== "") entries.push(r.entry);
      if (entries.length) this.transport.send(peer, "inp", "B|" + entries.join(";"));
    }
  }

  private watch(): void {
    if (this.frame % KEEPALIVE_TICKS === 0) for (const peer of this.peers.keys()) this.transport.send(peer, "ctl", "~");
    for (const [id, r] of [...this.remotes]) {
      r.silent += 1;
      const loading = (r.grace ?? 0) > 0;
      if (loading) r.grace = (r.grace ?? 0) - 1;
      if (r.silent > (this.delving.has(id) ? (loading ? DESCENT_START_TIMEOUT_TICKS : DESCENT_TIMEOUT_TICKS) : TIMEOUT_TICKS)) this.drop(this.peerOf(id));
    }
    for (const [run, info] of [...this.runMap]) {
      if (info.joining) {
        info.joining.ticks += 1;
        if (info.joining.ticks > JOIN_TIMEOUT_TICKS) this.cancelJoin(run);
      }
    }
    for (const [peer, n] of [...this.waiting]) {
      if (n + 1 > TIMEOUT_TICKS) {
        this.waiting.delete(peer);
        this.transport.kick(peer);
      } else this.waiting.set(peer, n + 1);
    }
  }

  close(): void {
    this.over = true;
    for (const peer of this.peers.keys()) this.transport.send(peer, "ctl", "X|The host closed the server.");
  }

  // ---- receiving ----
  message(peer: string, channel: "ctl" | "inp", text: string): void {
    if (this.over) return;
    if (channel === "ctl" && text.startsWith("H|")) {
      this.hello(peer, text.slice(2));
      return;
    }
    const id = this.peers.get(peer);
    if (id === undefined) return;
    const r = this.remotes.get(id)!;
    r.silent = 0;
    const ctl = channel === "ctl";
    if (text.startsWith("o|")) this.relayOwner(id, text, ctl);
    else if (ctl && text.startsWith("U|")) {
      // Only a character the room can read goes on to the others: a broken one would break every client that takes it.
      if (this.change(id, text.slice(2))) this.toAll(`U|${id}|${text.slice(2)}`, id);
    } else if (ctl && text.startsWith("Y|")) this.setMark(id, toInt(text.slice(2)));
    else if (ctl && text.startsWith("dc|")) this.challenge(id, toInt(text.slice(3)));
    else if (ctl && text.startsWith("da|")) {
      const a = text.split("|");
      if (a.length >= 3) this.answerChallenge(id, toInt(a[1]), a[2] === "1");
    } else if (ctl && text.startsWith("S|")) {
      const f = text.split("|");
      if (f.length >= 6) {
        const asked: Setup = {
          seed: 0, theme: toInt(f[1]), level: toInt(f[2]), monster_level: toInt(f[3]), mode: toInt(f[4]), daily: f[5] === "1", weekly: f[5] === "2",
        };
        if (f.length >= 7 && toInt(f[6]) >= 0) asked.territory = toInt(f[6]);
        if (f.length >= 8 && toInt(f[7]) === 1) asked.defend = true;
        this.startDescent(id, asked);
      }
    } else if (ctl && text.startsWith("I|")) this.joinRun(id, toInt(text.slice(2)));
    else if (ctl && text === "X") this.emit("live_close_asked", id);
    else if (ctl && text.startsWith("j|")) this.resumeSaved(id, toInt(text.slice(2)));
    else if (ctl && text.startsWith("t|")) {
      const t = splitMax(text, "|", 4);
      // A game's state goes from a player of a run to another of the same run (a friend joining it), never to somebody who is not in it.
      if (t.length === 5 && this.mayLink(id, toInt(t[1]))) this.passState(toInt(t[1]), toInt(t[2]), toInt(t[3]), t[4]);
    } else if (ctl && text === "O") this.leaveDescent(id);
    else if (ctl && text.startsWith("R|")) this.emit("server_asked", id, text.slice(2));
    else if (ctl && text.startsWith("T|")) this.emit("teleport_asked", id, text.slice(2));
    else if (!ctl && text.startsWith("Q|")) this.relayDescent(id, text);
    else if (!ctl && text.startsWith("q|")) {
      const q = splitMax(text, "|", 2);
      if (q.length === 3) {
        this.straight.add(id);
        const lists = q[1].split("/");
        const deaf = idsOf(lists[0]);
        this.relayDescent(id, "Q|" + q[2], [...deaf, ...(lists.length > 1 ? idsOf(lists[1]) : [])], deaf);
      }
    } else if (ctl && text.startsWith("w|")) {
      const w = splitMax(text, "|", 2);
      if (w.length === 3 && this.mayLink(id, toInt(w[1]))) this.send(this.peerOf(toInt(w[1])), "ctl", `w|${id}|${w[2]}`);
    } else if (!ctl && text.startsWith("k|")) {
      if (this.duelists.length === 2 && this.duelists.includes(id)) this.toWatchers(this.duelists.indexOf(id), text.slice(2));
    } else if (ctl && text.startsWith("E|")) {
      if (this.duelists.includes(id)) this.finishDuel(toInt(text.slice(2)));
    } else if (!ctl && text.startsWith("x|")) {
      if (this.duelists.length === 2 && this.duelists.includes(id)) {
        const other = this.duelists[1 - this.duelists.indexOf(id)];
        this.relayDuel(other, (other === 0 ? "K|" : "m|") + text.slice(2));
        this.toWatchers(this.duelists.indexOf(id), text.slice(2));
      }
    } else if (!ctl && text.startsWith("K|")) {
      if (this.duelists.length === 2 && this.duelists.includes(id)) {
        this.relayDuel(this.duelists[1 - this.duelists.indexOf(id)], text);
        this.toWatchers(this.duelists.indexOf(id), text.slice(2));
      }
    } else if (!ctl && text.startsWith("P|")) {
      const p = text.split("|");
      if (p.length >= 6) {
        r.entry = `${id},${p[1]},${p[2]},${p[3]},${p[4]},${p[5]}`;
        r.x = toInt(p[2]);
        r.y = toInt(p[3]);
        r.facing = toInt(p[4]);
      }
    }
  }

  // ---- the room ----
  private hello(peer: string, code: string): void {
    if (this.peers.has(peer)) return;
    this.waiting.delete(peer);
    const sheet = decodeCharacter(code);
    if (!sheet) {
      this.transport.kick(peer);
      return;
    }
    if (this.count() >= MAX_PLAYERS) {
      this.transport.send(peer, "ctl", "X|The server is full.");
      this.transport.kick(peer);
      return;
    }
    const id = this.nextId++;
    this.peers.set(peer, id);
    this.transport.send(peer, "ctl", `W|${id}`);
    for (const [oid, o] of this.remotes) this.transport.send(peer, "ctl", `J|${oid}|${o.x}|${o.y}|${o.facing}|${o.code}`);
    this.transport.send(peer, "ctl", `M|${this.marks[0]}|${this.marks[1]}`);
    if (this.duelists.length === 2) this.transport.send(peer, "ctl", `D|-1|${this.duelists[0]}|${this.duelists[1]}`);
    if (this.delving.size) this.transport.send(peer, "ctl", "N|" + [...this.delving].join(","));
    for (const run of this.runMap.keys()) this.transport.send(peer, "ctl", this.runText(run));
    if (this.savedList.length) this.transport.send(peer, "ctl", this.savedText());
    this.toAll(`J|${id}|${this.spawn.x}|${this.spawn.y}|0|${code}`, id);
    this.remotes.set(id, { id, name: sheet.name, deepOpen: sheet.deepOpen, code, x: this.spawn.x, y: this.spawn.y, facing: 0, silent: 0, entry: "" });
    this.emit("joined", id);
  }

  private drop(peer: string): void {
    const id = this.peers.get(peer);
    if (id === undefined) return;
    this.peers.delete(peer);
    this.transport.kick(peer);
    if (this.remotes.delete(id)) this.emit("left", id);
    this.toAll(`L|${id}`);
    this.forgetInDuels(id);
    this.leaveDescent(id);
  }

  private change(id: number, code: string): boolean {
    const sheet = decodeCharacter(code);
    const r = this.remotes.get(id);
    if (!sheet || !r) return false;
    r.name = sheet.name;
    r.deepOpen = sheet.deepOpen;
    r.code = code;
    this.emit("updated", id);
    return true;
  }

  // ---- duels ----
  private setMark(id: number, mark: number): void {
    if (this.duelists.length === 2) return;
    let changed = false;
    for (let m = 0; m < this.marks.length; m++) {
      if (this.marks[m] === id && m !== mark) {
        this.marks[m] = -1;
        changed = true;
      }
    }
    if (mark >= 0 && mark < this.marks.length && this.marks[mark] === -1) {
      this.marks[mark] = id;
      changed = true;
    }
    if (!changed) return;
    if (this.marks[0] >= 0 && this.marks[1] >= 0) {
      const matchSeed = Math.floor(Math.random() * 0x100000000);
      this.duelists = [this.marks[0], this.marks[1]];
      this.marks = [-1, -1];
      this.toAll(`D|${matchSeed}|${this.duelists[0]}|${this.duelists[1]}`);
      this.emit("marks_changed");
      this.emit("duel_started", matchSeed, this.duelists);
      return;
    }
    this.toAll(`M|${this.marks[0]}|${this.marks[1]}`);
    this.emit("marks_changed");
  }

  private standsIn(id: number, area: Rect): boolean {
    const r = this.remotes.get(id);
    if (!r) return false;
    return hasPoint(area, Math.trunc(r.x / UNITS_PER_PX), Math.trunc(r.y / UNITS_PER_PX));
  }

  private challenge(from: number, target: number): void {
    if (from === target || this.duelists.length === 2 || !this.standsIn(from, this.pitYard) || !this.standsIn(target, this.pitYard)) {
      this.tellChallenge(from, target, CHALLENGE_GONE);
      return;
    }
    this.challenges.set(target, from);
    this.sendId(target, `dc|${from}`);
  }

  private answerChallenge(who: number, from: number, accept: boolean): void {
    if ((this.challenges.get(who) ?? -2) !== from) return;
    this.challenges.delete(who);
    if (!accept) {
      this.tellChallenge(from, who, CHALLENGE_DECLINED);
      return;
    }
    if (this.duelists.length === 2 || !this.standsIn(from, this.pitYard) || !this.standsIn(who, this.pitYard)) {
      this.tellChallenge(from, who, CHALLENGE_GONE);
      return;
    }
    if (this.marks[0] >= 0 || this.marks[1] >= 0) {
      this.marks = [-1, -1];
      this.toAll("M|-1|-1");
      this.emit("marks_changed");
    }
    this.setMark(from, 0);
    this.setMark(who, 1);
  }

  private tellChallenge(to: number, about: number, result: number): void {
    this.sendId(to, `da|${about}|${result}`);
  }

  private finishDuel(winner: number): void {
    if (this.duelists.length !== 2) return;
    const ids = this.duelists;
    this.duelists = [];
    if (!ids.includes(winner)) winner = -1;
    this.toAll(`E|${winner}|${ids[0]}|${ids[1]}`);
    this.emit("duel_ended", winner, ids);
  }

  private forgetInDuels(id: number): void {
    this.challenges.delete(id);
    for (const [asked, from] of [...this.challenges]) if (from === id) this.challenges.delete(asked);
    if (this.duelists.includes(id)) this.finishDuel(this.duelists[1 - this.duelists.indexOf(id)]);
    else if (this.marks.includes(id)) this.setMark(id, -1);
  }

  private relayDuel(to: number, text: string): void {
    this.send(this.peerOf(to), "inp", text);
  }

  private toWatchers(side: number, packet: string): void {
    for (const [peer, id] of this.peers) if (!this.duelists.includes(id)) this.transport.send(peer, "inp", `V|${side}|${packet}`);
  }

  // ---- owner netcode relay ----
  private passOwner(from: number, to: number, text: string, reliable: boolean): void {
    this.send(this.peerOf(to), reliable ? "ctl" : "inp", `o|${from}|${text}`);
  }

  private relayOwner(from: number, text: string, reliable: boolean): void {
    const o = splitMax(text, "|", 2);
    if (o.length < 3 || !this.runOf.has(from) || !this.delving.has(from)) return;
    const to = toInt(o[1]);
    const run = this.runOf.get(from)!;
    if (!this.delving.has(to) || (this.runOf.get(to) ?? -1) !== run) return;
    const info = this.runMap.get(run)!;
    if (info.joining && info.joining.id === from) {
      info.joining = null;
      this.announceRun(run);
    }
    this.passOwner(from, to, o[2], reliable);
  }

  // ---- descents ----
  private mayLink(a: number, b: number): boolean {
    if (a === b || this.peerOf(a) === "" || this.peerOf(b) === "") return false;
    if (this.runOf.has(a) && this.runOf.has(b) && this.runOf.get(a) === this.runOf.get(b)) return true;
    return this.duelists.length === 2 && this.duelists.includes(a) && this.duelists.includes(b);
  }

  private nameOf(id: number): string {
    return this.remotes.get(id)?.name ?? "";
  }

  private refuse(id: number, why: string): void {
    this.send(this.peerOf(id), "ctl", "F|" + why);
  }

  private startDescent(requester: number, setup: Setup): void {
    let refusal = this.refusalFor(requester, setup);
    let ids: number[] = [];
    if (refusal === "") {
      const everyone = [...this.remotes.keys()].sort((a, b) => a - b);
      const arena = isSurvivorSetup(setup);
      const world = isWorldSetup(setup);
      const siege = isSiegeSetup(setup);
      const attack = isAttackSetup(setup) || isDefenceSetup(setup);
      const yard = attack ? this.mapYard : siege ? this.siegeYard : world ? this.worldYard : arena ? this.arenaYard : this.hall;
      for (const id of everyone) if (!this.delving.has(id) && this.standsIn(id, yard)) ids.push(id);
      if (siege && ids.includes(requester)) ids = [requester, ...ids.filter((i) => i !== requester)];
      if (!arena && !world && !siege) refusal = this.deepRefusal(setup, ids);
      const most = siege ? SIEGE_SEATS : MAX_PARTY;
      if (ids.length > most) {
        refusal = `${siege ? "A siege" : world ? "The Open World" : arena ? "The Survive field" : "A dungeon"} takes ${most} at most: ${ids.length} are standing at the ${
          siege ? "map table" : world ? "gate" : arena ? "yard" : "hall"}.`;
      }
    }
    if (refusal === "" && isAttackSetup(setup)) {
      const made = this.attackKit!(requester, setup.territory!);
      if (made.ok) {
        this.kit = made.kit;
        setup.monster_level = Number(made.threat);
      } else refusal = ATTACK_REFUSALS[String(made.error ?? "")] ?? "The Marshal cannot march now.";
    }
    if (refusal === "" && isDefenceSetup(setup)) {
      const held = this.defenceKit!(requester);
      if (held.ok) {
        this.kit = held.kit;
        setup.monster_level = Number(held.threat);
      } else refusal = DEFENCE_REFUSALS[String(held.error ?? "")] ?? "The Marshal cannot ride out now.";
    }
    if (refusal !== "") {
      this.refuse(requester, refusal);
      return;
    }
    const today = Math.trunc(this.clock() / 86400);
    setup.seed = setup.daily && !isSurvivorSetup(setup) ? dailySeed(today) : randomSeed();
    if (setup.weekly && DEEP.depthOf(setup.monster_level) === DEEP.weeklyDepth) setup.seed = DEEP.weeklySeed(DEEP.weekOf(this.clock()));
    if (isSiegeSetup(setup)) setup.kit = this.kit;
    if (!isSurvivorSetup(setup) && !isWorldSetup(setup) && !isSiegeSetup(setup) && DEEP.depthOf(setup.monster_level) > 0) {
      const drawn = DEEP.themeIndex(setup.seed, THEME_COUNT);
      setup.theme = drawn;
      setup.level = FLOOR_LEVELS[(DEEP.floorNumber > 0 ? DEEP.floorNumber : FLOOR_LEVELS.length) - 1];
    }
    const run = this.nextRun++;
    const seats = [-1, -1, -1, -1];
    const names = ["", "", "", ""];
    ids.forEach((id, k) => {
      seats[k] = id;
      names[k] = this.nameOf(id);
      this.runOf.set(id, run);
      this.frames.set(id, 0);
    });
    this.runMap.set(run, { setup, seats, names, joining: null });
    setup.run = run;
    setup.made_for = ids.length;
    this.toAll(`G|${setup.seed}|${setup.theme}|${setup.level}|${setup.monster_level}|${setup.mode}|${ids.join(",")}|${run}|${ids.length}|-1|-1|-1${
      isSiegeSetup(setup) ? "|" + Buffer.from(JSON.stringify(setup.kit), "utf8").toString("base64") : ""}`);
    setup.join_frame = -1;
    setup.seat = -1;
    setup.provider = -1;
    this.noteDescent(setup, ids);
    this.announceRun(run);
  }

  private anySiege(): boolean {
    for (const r of this.runMap.values()) if (isSiegeSetup(r.setup)) return true;
    return false;
  }

  private refusalFor(requester: number, setup: Setup): string {
    if (isDefenceSetup(setup)) {
      if (this.delving.has(requester)) return "You are out already.";
      if (!this.standsIn(requester, this.mapYard)) return "Stand at the map table to ride out.";
      if (setup.level !== 0) return "The Marshal doesn't know that march.";
      if (!this.defenceKit) return "The map table rides out only with the Kingdom's server.";
      if (this.anySiege()) return "A siege is under way already: the Kingdom has one army.";
      return "";
    }
    if (isAttackSetup(setup)) {
      if (this.delving.has(requester)) return "You are out already.";
      if (!this.standsIn(requester, this.mapYard)) return "Stand at the map table to march.";
      if (setup.level !== 0) return "The Marshal doesn't know that march.";
      if (!this.attackKit) return "The map table marches only with the Kingdom's server.";
      if (this.anySiege()) return "A siege is under way already: the Kingdom has one army.";
      return "";
    }
    if (isSiegeSetup(setup)) {
      if (this.delving.has(requester)) return "You are out already.";
      if (!this.standsIn(requester, this.siegeYard)) return "Stand at the Marshal's map table to ride out.";
      if (setup.level !== 0 || setup.monster_level < 1 || setup.monster_level > MAX_THREAT) return "The Marshal doesn't know that siege.";
      if (!this.siegeKit) return "The Marshal rides out only with the Kingdom's server.";
      if (this.anySiege()) return "A siege is under way already: the Kingdom has one army.";
      const made = this.siegeKit(requester, setup.monster_level);
      if (!made.ok) return made.error === "locked" ? "That threat is not open yet." : "The Marshal cannot ride out now.";
      this.kit = made.kit;
      return "";
    }
    if (isWorldSetup(setup)) {
      if (this.delving.has(requester)) return "You are out in the world already.";
      if (!this.standsIn(requester, this.worldYard)) return "Stand at the Open World gate to go out.";
      if (setup.level < REGION_SCRAPMOOR || setup.level >= WORLD_REGIONS || setup.monster_level < 1 || setup.monster_level > 30) return "The gate doesn't know that road.";
      return "";
    }
    if (isSurvivorSetup(setup)) {
      if (this.delving.has(requester)) return "You are in a run already.";
      if (!this.standsIn(requester, this.arenaYard)) return "Stand in the Survive yard to go in.";
      return setup.level === 0 && setup.monster_level === 1 && setup.mode === 0 ? "" : "The Warden doesn't know that run.";
    }
    if (this.delving.has(requester)) return "You are down a dungeon already.";
    if (!this.standsIn(requester, this.hall)) return "Stand in the gate hall to go down.";
    // Only a dungeon under way is "live" here: a party out in the Open World or on a siege has no dungeon slot, and a Survivors run has its own.
    for (const r of this.runMap.values()) {
      if (!isSurvivorSetup(r.setup) && !isWorldSetup(r.setup) && !isSiegeSetup(r.setup)) return "A dungeon is live already. Enter it, or close it at the Gatekeeper, to start another.";
    }
    if (this.hasKeptDungeon()) return "A dungeon is live already. Enter it, or close it at the Gatekeeper, to start another.";
    if (setup.theme < 0 || setup.theme >= THEME_COUNT || setup.level < 1 || setup.level > 4) return "The Gatekeeper doesn't know that dungeon.";
    const depth = DEEP.depthOf(setup.monster_level);
    if (setup.monster_level < 1 || setup.monster_level > maxMonsterLevel(depth > 0) || setup.mode !== 0) return "The Gatekeeper doesn't know those monsters.";
    if (depth > 0 && !DEEP.isBuilt(depth)) return "The Deep goes no deeper yet.";
    return "";
  }

  private deepRefusal(setup: Setup, ids: number[]): string {
    const depth = DEEP.depthOf(setup.monster_level);
    if (depth <= 0) return "";
    if (setup.weekly && depth !== DEEP.weeklyDepth) return `This week's Depth is Depth ${DEEP.weeklyDepth}.`;
    for (const id of ids) {
      const r = this.remotes.get(id);
      if (!r || r.deepOpen < depth) return `${this.nameOf(id) !== "" ? this.nameOf(id) : "Someone"} has not opened Depth ${depth} of the Deep.`;
    }
    return "";
  }

  private noteDescent(setup: Setup, ids: number[]): void {
    for (const id of ids) if (id >= 0) { this.delving.add(id); const r = this.remotes.get(id); if (r) r.grace = DESCENT_START_GRACE_TICKS; }
    this.emit("descent_started", setup, ids);
  }

  private relayDescent(from: number, text: string, only: number[] | null = null, unheard: number[] = []): void {
    if (!this.runOf.has(from) || !this.delving.has(from)) return;
    const run = this.runOf.get(from)!;
    const parts = text.split(";");
    if (parts.length >= 7) this.frames.set(from, Math.max(this.frames.get(from) ?? 0, framesSent(parts)));
    const info = this.runMap.get(run)!;
    if (info.joining && info.joining.id === from) {
      info.joining = null;
      this.announceRun(run);
    }
    this.emit("descent_relayed", from, text.slice(2));
    for (const id of info.seats) {
      if (id < 0 || id === from || !this.delving.has(id)) continue;
      if (only !== null && !only.includes(id)) continue;
      const peer = this.peerOf(id);
      if (peer !== "") this.transport.send(peer, "inp", unheard.includes(id) ? `n|${from}|${text.slice(2)}` : text);
    }
  }

  private leaveDescent(id: number): void {
    if (!this.delving.has(id)) return;
    let last = this.frames.get(id) ?? 0;
    if (this.straight.has(id)) last = Math.max(last - DIRECT_LEAVE_MARGIN, this.seatedAt.get(id) ?? 0);
    const run = this.runOf.get(id) ?? 0;
    this.runOf.delete(id);
    this.frames.delete(id);
    this.straight.delete(id);
    this.seatedAt.delete(id);
    const info = this.runMap.get(run);
    if (info) {
      const k = info.seats.indexOf(id);
      if (k >= 0) info.seats[k] = -1;
      const joining = info.joining;
      if (joining && joining.id === id) {
        info.joining = null;
        this.toAll(`c|${run}|${joining.seat}|${id}`);
        this.emit("descent_join_cancelled", run, joining.seat, id);
      }
      if (info.seats.every((x) => x < 0)) {
        this.runMap.delete(run);
        this.runs.delete(run);
        this.toAll(`Z|${run}|-`);
      } else this.announceRun(run);
    }
    this.toAll(`O|${id}|${last}`);
    this.delving.delete(id);
    this.emit("descent_left", id, last);
  }

  private joinRun(id: number, run: number): void {
    let refusal = "";
    const info = this.runMap.get(run);
    if (!info) refusal = "That party is not down there any more.";
    else if (this.delving.has(id)) refusal = "You are down a dungeon already.";
    else if (isSiegeSetup(info.setup)) refusal = "A siege cannot be joined once it has begun.";
    else if (isWorldSetup(info.setup) && !this.standsIn(id, this.worldYard)) refusal = "Stand at the Open World gate to join.";
    else if (!isWorldSetup(info.setup) && !this.standsIn(id, isSurvivorSetup(info.setup) ? this.arenaYard : this.hall)) {
      refusal = isSurvivorSetup(info.setup) ? "Stand in the Survive yard to join." : "Stand in the gate hall to join.";
    } else if (info.joining) refusal = "Someone is joining that party: try again in a moment.";
    else if (!info.seats.includes(-1)) refusal = "That party is full.";
    if (refusal !== "" || !info) {
      this.refuse(id, refusal);
      return;
    }
    const seats = info.seats;
    const name = this.nameOf(id);
    let seat = -1;
    for (let k = 0; k < seats.length; k++) {
      if (seats[k] < 0 && info.names[k] === name) {
        seat = k;
        break;
      }
    }
    if (seat < 0) seat = seats.indexOf(-1);
    let furthest = 0;
    let provider = -1;
    for (const s of seats) {
      if (s >= 0) {
        furthest = Math.max(furthest, this.frames.get(s) ?? 0);
        if (provider < 0) provider = s;
      }
    }
    let frame = Math.trunc((furthest + JOIN_LEAD_FRAMES + JOIN_ROUND - 1) / JOIN_ROUND) * JOIN_ROUND;
    const keptStart = provider < 0 && info.sid !== undefined;
    if (keptStart) frame = Number(info.frame);
    seats[seat] = id;
    info.names[seat] = name;
    info.joining = { id, seat, frame, ticks: 0 };
    this.runOf.set(id, run);
    this.frames.set(id, frame);
    this.seatedAt.set(id, frame);
    const setup = info.setup;
    const told = `G|${setup.seed}|${setup.theme}|${setup.level}|${setup.monster_level}|${setup.mode}|${seats.join(",")}|${run}|${setup.made_for}|${frame}|${seat}|${provider}`;
    this.send(this.peerOf(id), "ctl", told);
    this.toAll(`A|${run}|${seat}|${id}|${frame}|${provider}`);
    this.delving.add(id);
    { const r = this.remotes.get(id); if (r) r.grace = DESCENT_START_GRACE_TICKS; }
    this.emit("descent_joined", run, seat, id, frame, provider);
    if (keptStart) {
      this.sendDescentState(id, String(info.text));
      delete info.text;
    }
    this.announceRun(run);
  }

  private resumeSaved(id: number, sid: number): void {
    for (const [run, info] of this.runMap) {
      if (info.sid === sid) {
        this.joinRun(id, run);
        return;
      }
    }
    const kept = this.keptGame ? this.keptGame(sid) : null;
    let refusal = "";
    if (!kept) refusal = "That dungeon can't be continued any more.";
    else if (String(kept.text ?? "") === "") refusal = "That dungeon has no game left to enter (it was won). Close it to get the chests.";
    else if (this.delving.has(id)) refusal = "You are down a dungeon already.";
    else if (isPartyTheme(Number(kept.setup.theme ?? 0))) {
      if (!this.standsIn(id, this.arenaYard)) refusal = "Stand in the Survive yard to continue.";
    } else if (!this.standsIn(id, this.hall)) refusal = "Stand in the gate hall to continue.";
    if (refusal !== "" || !kept) {
      this.refuse(id, refusal);
      return;
    }
    const run = this.nextRun++;
    const setup: Setup = { ...kept.setup, daily: false, run };
    const names = ["", "", "", ""];
    for (let k = 0; k < Math.min(kept.names.length, names.length); k++) names[k] = String(kept.names[k]);
    this.runMap.set(run, { setup, seats: [-1, -1, -1, -1], names, joining: null, sid, frame: Number(kept.frame), text: String(kept.text) });
    this.emit("descent_resumed", run, kept);
    this.joinRun(id, run);
    const text = this.savedText();
    this.toAll(text);
    this.noteSaved(text);
  }

  private hasKeptDungeon(): boolean {
    const taken = [...this.runMap.values()].filter((r) => r.sid !== undefined).map((r) => r.sid);
    return this.savedList.some((s) => !taken.includes(s.id) && !isPartyTheme(s.theme));
  }

  /** Host: the dungeons that can be continued now; tells everybody. */
  setSaved(list: Saved[]): void {
    this.savedList = list;
    const text = this.savedText();
    this.toAll(text);
    this.noteSaved(text);
  }

  private savedText(): string {
    return "z|" + this.savedEntries().join(";");
  }

  private savedEntries(): string[] {
    const taken = [...this.runMap.values()].filter((r) => r.sid !== undefined).map((r) => r.sid);
    const out: string[] = [];
    for (const s of this.savedList) {
      if (taken.includes(s.id)) continue;
      const names = s.names.map((n) => String(n).replaceAll(",", " ").replaceAll(";", " ").replaceAll("|", " ").replaceAll("+", " ")).join("+");
      out.push(`${s.id},${s.theme},${s.level},${s.monster_level},${s.mode},${names},${s.cleared ? 1 : 0},${s.closes_in ?? -1}`);
    }
    return out;
  }

  /** The kept dungeons nobody has continued yet. */
  continuable(arena: boolean): number[] {
    return this.savedList.filter((s) => isPartyTheme(s.theme) === arena).map((s) => s.id).sort((a, b) => a - b);
  }

  private noteSaved(_text: string): void {
    this.emit("runs_changed");
  }

  private cancelJoin(run: number): void {
    const info = this.runMap.get(run);
    if (!info || !info.joining) return;
    const joining = info.joining;
    info.joining = null;
    if (info.seats[joining.seat] === joining.id) info.seats[joining.seat] = -1;
    this.runOf.delete(joining.id);
    this.frames.delete(joining.id);
    this.delving.delete(joining.id);
    this.toAll(`c|${run}|${joining.seat}|${joining.id}`);
    this.emit("descent_join_cancelled", run, joining.seat, joining.id);
    if (info.sid !== undefined && info.seats.every((x) => x < 0)) {
      this.runMap.delete(run);
      this.runs.delete(run);
      this.toAll(`Z|${run}|-`);
      const text = this.savedText();
      this.toAll(text);
      this.noteSaved(text);
      return;
    }
    this.announceRun(run);
  }

  sendDescentState(to: number, text: string): void {
    const pieces: string[] = [];
    for (let at = 0; at < Math.max(text.length, 1); at += STATE_PIECE) pieces.push(text.slice(at, at + STATE_PIECE));
    pieces.forEach((p, k) => this.passState(to, k, pieces.length, p));
  }

  private passState(to: number, index: number, count: number, text: string): void {
    this.send(this.peerOf(to), "ctl", `t|${index}|${count}|${text}`);
  }

  private announceRun(run: number): void {
    const text = this.runText(run);
    this.toAll(text);
    const z = text.split("|");
    if (z.length >= 8) {
      this.runs.set(run, { theme: toInt(z[2]), level: toInt(z[3]), monster_level: toInt(z[4]), mode: toInt(z[5]), free: toInt(z[6]), names: z[7].split(",").filter((s) => s !== "") });
    }
    this.emit("runs_changed");
  }

  private runText(run: number): string {
    const info = this.runMap.get(run)!;
    const setup = info.setup;
    const names: string[] = [];
    info.seats.forEach((s, k) => {
      if (s >= 0) names.push(info.names[k]);
    });
    const free = info.joining || isSiegeSetup(setup) ? 0 : info.seats.filter((s) => s === -1).length;
    return `Z|${run}|${setup.theme}|${setup.level}|${setup.monster_level}|${setup.mode}|${free}|${names.join(",")}`;
  }
}
