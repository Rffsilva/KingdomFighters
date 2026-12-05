import type { SaveStore, Doc } from "../store.js";

export const KIND_DUNGEON = "dungeon";
export const KIND_SURVIVOR = "survivor";
const KINDS = [KIND_DUNGEON, KIND_SURVIVOR];
const LEGACY_KIND_ARENA = "arena";
const LEGACY_ARENA_THEME = 100;
export const MAX = 1;

/**
 * The dungeons and Survivors runs a Kingdom's parties left unfinished, one document per Kingdom
 * (scripts/server/dungeon_saves.gd): one slot per kind, kept for ever while its chests wait.
 */
export class DungeonSaves {
  saves: Doc[] = [];
  private nextId = 1;
  private name: string;
  knownAccount: (account: number) => boolean = () => true;
  nowOverride = 0;

  constructor(private store: SaveStore, kingdom: string, now = 0) {
    this.nowOverride = now;
    this.name = "dungeon_saves_" + kingdom.toLowerCase().replace(/[:\/\\?*"|%<>]/g, "").replaceAll(" ", "_");
    const doc = store.read(this.name);
    this.nextId = Number(doc.next ?? 1);
    for (const s of doc.saves ?? []) {
      if (s && typeof s === "object" && s.id !== undefined && s.text !== undefined) {
        if (String(s.kind ?? "") === LEGACY_KIND_ARENA && Number(s.setup?.theme ?? 0) === LEGACY_ARENA_THEME) continue;
        this.saves.push(this.clean(s));
      }
    }
    // The time the server was down is nobody's idle time.
    for (const s of this.saves) s.saved_at = this.now();
    this.expireInner();
  }

  now(): number {
    return this.nowOverride > 0 ? this.nowOverride : Math.floor(Date.now() / 1000);
  }

  private clean(save: Doc): Doc {
    const setup: Doc = save.setup ?? {};
    let kind = String(save.kind ?? KIND_DUNGEON);
    if (kind === LEGACY_KIND_ARENA) kind = KIND_SURVIVOR;
    const ints = (a: unknown, d: number[]) => (Array.isArray(a) ? a : d).map((n) => Math.trunc(Number(n)) || 0);
    return {
      id: Math.trunc(Number(save.id)), kind: KINDS.includes(kind) ? kind : KIND_DUNGEON,
      setup: {
        seed: Math.trunc(Number(setup.seed ?? 1)), theme: Math.trunc(Number(setup.theme ?? 0)), level: Math.trunc(Number(setup.level ?? 1)),
        monster_level: Math.trunc(Number(setup.monster_level ?? 1)), mode: 0, made_for: Math.trunc(Number(setup.made_for ?? 1)),
      },
      names: (Array.isArray(save.names) ? save.names : []).map(String), frame: Math.trunc(Number(save.frame ?? 0)),
      text: String(save.text), saved_at: Math.trunc(Number(save.saved_at ?? 0)), credit: ints(save.credit, [0, 0, 0, 0]),
      cleared: !!save.cleared, boss: !!save.boss,
      members: (Array.isArray(save.members) ? save.members : []).filter((m: unknown) => m && typeof m === "object").map((m: Doc) => ({
        account: Math.trunc(Number(m.account ?? 0)), slot: Math.trunc(Number(m.slot ?? -1)), seat: Math.trunc(Number(m.seat ?? 0)),
        name: String(m.name ?? ""), opened: !!m.opened,
      })),
    };
  }

  newId(): number {
    return this.nextId++;
  }
  getSave(id: number): Doc | null {
    return this.saves.find((s) => s.id === id) ?? null;
  }

  put(save: Doc): void {
    const entry = this.clean(save);
    entry.saved_at = this.now();
    const at = this.saves.findIndex((s) => s.id === entry.id);
    if (at >= 0) this.saves[at] = entry;
    else this.saves.push(entry);
    this.expireInner();
    this.write();
  }

  remove(id: number): void {
    const k = this.saves.findIndex((s) => s.id === id);
    if (k >= 0) {
      this.saves.splice(k, 1);
      this.write();
    }
  }

  private expireInner(): boolean {
    const before = this.saves.length;
    this.saves.sort((a, b) => a.saved_at - b.saved_at);
    for (const kind of KINDS) {
      while (this.saves.filter((s) => s.kind === kind).length > MAX) this.saves.splice(this.saves.findIndex((s) => s.kind === kind), 1);
    }
    return this.saves.length !== before;
  }

  expire(): void {
    if (this.expireInner()) this.write();
  }

  slot(kind: string): Doc | null {
    return this.saves.find((s) => s.kind === kind) ?? null;
  }

  /** A won dungeon with a chest nobody has opened is never closed by idling. */
  static holdsChests(save: Doc, known: (account: number) => boolean = () => true): boolean {
    if (!save.cleared) return false;
    return (save.members ?? []).some((m: Doc) => !m.opened && Number(m.account) > 0 && known(Number(m.account)));
  }

  idle(seconds: number): Doc[] {
    return this.saves.filter((s) => this.now() - s.saved_at > seconds && !DungeonSaves.holdsChests(s, this.knownAccount));
  }

  /** What a player in the gate hall is offered: the saves not followed by a party now. */
  listing(live: number[] = [], idleLimit = 0) {
    return this.saves.filter((s) => !live.includes(s.id)).map((s) => ({
      id: s.id, kind: s.kind, idle: Math.max(this.now() - s.saved_at, 0),
      closes_in: idleLimit > 0 && !DungeonSaves.holdsChests(s, this.knownAccount) ? Math.max(idleLimit - (this.now() - s.saved_at), 0) : -1,
      theme: s.setup.theme, level: s.setup.level, monster_level: s.setup.monster_level, mode: 0, names: s.names, cleared: s.cleared,
    }));
  }

  private write(): void {
    this.store.write(this.name, { next: this.nextId, saves: this.saves });
  }
}
