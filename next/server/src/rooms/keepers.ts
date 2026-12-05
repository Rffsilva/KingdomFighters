import type { Doc } from "../store.js";
import { DungeonSaves, KIND_DUNGEON, KIND_SURVIVOR } from "./dungeonSaves.js";
import type { Setup } from "./worldHost.js";
import type { Result } from "../kingdomBook.js";

export const MAX_KEPT_TEXT = 3000000;
export const MIN_SAVE_FRAMES = 300;

export type Who = { account: number; slot: number };
export type Send = (id: number, text: string) => void;

/**
 * What the game server pays for a run, as a plug-in. The Godot server rolled XP, gold and chests with
 * the game's own rules (DungeonRewards); the game pays on the device since 2026-12-05 and the server
 * only stores, so nothing is wired by default and a chest request is answered "CHEST|{}".
 */
export interface RewardPayer {
  report?(who: Who, killXp: number, gold: number, cleared: boolean): void;
  chest?(who: Who, seat: number, setup: Doc, boss: boolean, xp: number): Doc | null;
}

/** A referee-like follower of a descent: the room treats all of them the same way. */
export interface Keeper {
  valid: boolean;
  over: boolean;
  saveId: number;
  kingdom: string;
  join(seat: number, id: number, who: Who, at: number, code: string): void;
  cancelJoin(id: number): void;
  receive(from: number, packet: string): void;
  left(from: number, last: number): void;
  done(): boolean;
  tick(): void;
  keeps(id: number): boolean;
  keep(from: number, at: number, seatXp: number[], text: string): void;
  retire(): void;
  /** A "REPORT|..." from a seated player; chest request; other ask texts. */
  ask(from: number, parts: string[]): void;
}

type Seat = { id: number; who: Who; in: boolean };

/**
 * A dungeon's or Survivors party's keeper: seats, the Kingdom's kept game (CKPT texts) and the
 * members who still have a chest waiting (the trusting referee of dungeon_referee.gd and
 * survivor_keeper.gd, without the payments).
 */
export class PartyKeeper implements Keeper {
  valid = true;
  over = false;
  saveId = 0;
  kingdom = "";
  members: Doc[] = [];
  cleared = false;
  bossCleared = false;
  private seats: (Seat | null)[] = [null, null, null, null];
  private names = ["", "", "", ""];
  private kept: Doc | null = null;
  private setup: Doc;
  private kind: string;

  constructor(
    setup: Setup, ids: number[], players: Who[], private saves: DungeonSaves | null, kept: Doc | null,
    private send: Send, private nameOf: (who: Who, id: number) => string, private payer: RewardPayer | null = null,
    survivors = false,
  ) {
    this.kind = survivors ? KIND_SURVIVOR : KIND_DUNGEON;
    this.setup = { seed: setup.seed ?? 1, theme: setup.theme ?? 0, level: setup.level ?? 0, monster_level: setup.monster_level ?? 1, mode: 0, made_for: setup.made_for ?? ids.length };
    if (kept) {
      this.saveId = Number(kept.id);
      this.kept = structuredClone(kept);
      this.kept.kind = this.kind;
      for (let k = 0; k < Math.min(kept.names.length, 4); k++) this.names[k] = String(kept.names[k]);
      this.members = (kept.members ?? []).map((m: Doc) => ({ ...m }));
      this.cleared = !!kept.cleared;
      this.bossCleared = !!kept.boss;
      return;
    }
    ids.forEach((id, i) => this.sit(i, id, players[i]));
  }

  private sit(seat: number, id: number, who: Who): void {
    this.seats[seat] = { id, who, in: true };
    this.names[seat] = this.nameOf(who, id);
    if (this.kind === KIND_DUNGEON) this.noteMember(seat, who, this.names[seat]);
  }

  private noteMember(seat: number, who: Who, name: string): Doc {
    let m = this.members.find((x) => x.account === who.account && x.slot === who.slot);
    if (m) {
      m.seat = seat;
      m.name = name;
      return m;
    }
    m = { account: who.account, slot: who.slot, seat, name, opened: false };
    this.members.push(m);
    return m;
  }

  join(seat: number, id: number, who: Who, _at: number, _code: string): void {
    if (seat < 0 || seat >= this.seats.length) return;
    this.sit(seat, id, who);
    this.persist();
  }
  cancelJoin(id: number): void {
    this.seats.forEach((s, k) => {
      if (s && s.id === id && s.in) this.seats[k] = null;
    });
  }
  receive(): void {}
  tick(): void {}
  left(from: number): void {
    for (const s of this.seats) if (s && s.id === from) s.in = false;
  }
  done(): boolean {
    return !this.seats.some((s) => s && s.in);
  }
  keeps(id: number): boolean {
    return this.saveId > 0 && this.saveId === id;
  }
  private seatOf(id: number): number {
    return this.seats.findIndex((s) => s && s.id === id);
  }

  private persist(): void {
    if (!this.saves || this.over || this.kind !== KIND_DUNGEON) return;
    if (!this.kept) {
      if (!this.cleared) return;
      if (this.saveId === 0) this.saveId = this.saves.newId();
      this.kept = { id: this.saveId, kind: this.kind, setup: this.setup, names: this.names, frame: 0, text: "", credit: [0, 0, 0, 0] };
    }
    this.kept.members = this.members;
    this.kept.cleared = this.cleared;
    this.kept.boss = this.bossCleared;
    this.saves.put(this.kept);
  }

  keep(from: number, at: number, _seatXp: number[], text: string): void {
    if (!this.saves || this.over || this.seatOf(from) < 0) return;
    if (text === "-") {
      if (this.kind === KIND_SURVIVOR || !this.cleared) {
        this.over = true;
        if (this.saveId > 0) this.saves.remove(this.saveId);
        this.kept = null;
      }
      return;
    }
    if (text.length > MAX_KEPT_TEXT || at < MIN_SAVE_FRAMES) return;
    if (this.saveId === 0) this.saveId = this.saves.newId();
    this.kept = {
      id: this.saveId, kind: this.kind, setup: this.setup, names: [...this.names], frame: at, text, credit: [0, 0, 0, 0],
      members: this.kind === KIND_DUNGEON ? this.members : [], cleared: this.cleared, boss: this.bossCleared,
    };
    this.saves.put(this.kept);
  }

  retire(): void {
    if (!this.saves || this.over) return;
    if (this.kind === KIND_DUNGEON) this.persist();
    else if (this.kept) this.saves.put(this.kept);
  }

  /** "REPORT|kill xp|gold|cleared|boss room cleared|in time" and "CHEST|...". */
  ask(from: number, parts: string[]): void {
    const seat = this.seatOf(from);
    if (parts[0] === "CHEST") {
      this.send(from, "CHEST|{}");
      return;
    }
    if (parts[0] === "REPORT" && seat >= 0 && parts.length > 3 && this.kind === KIND_DUNGEON) {
      const cleared = parts[3] === "1";
      if (cleared && !this.cleared) {
        this.cleared = true;
        this.bossCleared = parts.length > 4 && parts[4] === "1";
        this.persist();
      }
      this.payer?.report?.(this.seats[seat]!.who, parseInt(parts[1]) || 0, parseInt(parts[2]) || 0, cleared);
    }
  }
}

/** A Marshal's siege, attack or defence: the Kingdom is settled once, on the settling seat's report. */
export interface SiegeSettler {
  settleSiege(code: string, account: number, threat: number, begunAt: number, won: boolean, lost: Doc): Result;
  settleAttack(code: string, account: number, won: boolean, lost: Doc): Result;
  settleDefence(code: string, account: number, won: boolean, lost: Doc): Result;
}

export class SiegeKeeper implements Keeper {
  valid = true;
  over = false;
  saveId = 0;
  kingdom = "";
  private settled = false;
  private threat: number;
  private territory: number;
  private defending: boolean;
  private seats: (Seat | null)[] = [null, null, null];

  constructor(setup: Setup, private ids: number[], players: Who[], kingdom: string, private begunAt: number, private realm: SiegeSettler, private send: Send, defending: boolean) {
    this.kingdom = kingdom;
    this.threat = setup.monster_level ?? 1;
    this.territory = setup.territory ?? -1;
    this.defending = defending;
    for (let i = 0; i < Math.min(ids.length, 3); i++) this.seats[i] = { id: ids[i], who: players[i], in: true };
  }
  join(): void {}
  cancelJoin(): void {}
  receive(): void {}
  tick(): void {}
  keeps(): boolean { return false; }
  retire(): void {}
  keep(): void {}
  done(): boolean {
    return !this.seats.some((s) => s && s.in);
  }
  left(from: number): void {
    for (const s of this.seats) if (s && s.id === from) s.in = false;
    if ((this.territory >= 0 || this.defending) && !this.settled && this.done()) {
      this.settled = true;
      const last = this.seats[Math.max(this.ids.indexOf(from), 0)];
      const account = last?.who.account ?? 0;
      if (this.defending) this.realm.settleDefence(this.kingdom, account, false, {});
      else this.realm.settleAttack(this.kingdom, account, false, {});
    }
  }
  private settlerId(): number {
    for (const s of this.seats) if (s && s.in) return s.id;
    return -1;
  }
  ask(from: number, parts: string[]): void {
    if (parts[0] !== "SIEGE" || parts.length < 2 || this.settled || from !== this.settlerId()) return;
    this.settled = true;
    const lost: Doc = {};
    for (const pair of (parts[2] ?? "").split(",")) {
      const kv = pair.split(":");
      if (kv.length === 2) lost[kv[0]] = parseInt(kv[1]) || 0;
    }
    const seat = this.seats[this.ids.indexOf(from)];
    const account = seat?.who.account ?? 0;
    const won = parts[1] === "1";
    const answer = this.defending ? this.realm.settleDefence(this.kingdom, account, won, lost)
      : this.territory >= 0 ? this.realm.settleAttack(this.kingdom, account, won, lost)
      : this.realm.settleSiege(this.kingdom, account, this.threat, this.begunAt, won, lost);
    if (!answer.ok) return;
    const text = "SIEGE|" + JSON.stringify({ paid: answer.paid, won: answer.won });
    for (const s of this.seats) if (s && s.in) this.send(s.id, text);
  }
}
