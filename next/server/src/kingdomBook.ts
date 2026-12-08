import type { ServerRules } from "./rules.js";
import type { Doc } from "./store.js";
import { randomCode, newToken, newInviteCode, cleanCode } from "./codes.js";

export const ADMIN = "admin";
export const PLAYER = "player";

export type Kingdom = { code: string; name: string; owner: number; members: Map<number, string>; created: number; /** Account ids an admin removed: the standing friend link refuses them (an admin's own invite lets them back). */ removed?: number[] };
export type Invite = { token: string; kingdom: string; by: number; made: number; expires: number; uses: number; link?: boolean };
export type Board = { week: number; times: { name: string; ticks: number }[] };
export type Result = { ok: boolean; error?: string; [k: string]: any };

export const fail = (error: string): Result => ({ ok: false, error });

/** The Kingdoms and their invite links (scripts/server/kingdom_book.gd). */
export class KingdomBook {
  kingdoms = new Map<string, Kingdom>();
  invites = new Map<string, Invite>();
  boards = new Map<string, Board>();
  clock: () => number = () => Math.floor(Date.now() / 1000);

  constructor(public rules: ServerRules) {}

  roleOf(code: string, id: number): string {
    return this.kingdoms.get(code)?.members.get(id) ?? "";
  }
  isAdmin(code: string, id: number): boolean {
    return this.roleOf(code, id) === ADMIN;
  }
  isOwner(code: string, id: number): boolean {
    return this.kingdoms.get(code)?.owner === id;
  }
  cleanName(text: string): string {
    // Line breaks, tabs and other control or direction-changing characters would break a name's line or flip the text next to it.
    return text.replace(/[\u0000-\u001f\u007f-\u009f\u2028\u2029\u202a-\u202e\u2066-\u2069]+/g, " ").replace(/ {2,}/g, " ").trim().slice(0, this.rules.name_max);
  }
  ownedCount(id: number): number {
    let n = 0;
    for (const k of this.kingdoms.values()) if (k.owner === id) n++;
    return n;
  }

  create(id: number, name: string): Result {
    name = this.cleanName(name);
    if (!name) return fail("invalid_name");
    if (this.ownedCount(id) >= this.rules.max_owned_kingdoms) return fail("limit");
    let code = randomCode();
    while (this.kingdoms.has(code)) code = randomCode();
    this.kingdoms.set(code, { code, name, owner: id, members: new Map([[id, ADMIN]]), created: this.clock() });
    return { ok: true, code };
  }

  delete(code: string, id: number): Result {
    if (!this.isOwner(code, id)) return fail("forbidden");
    this.kingdoms.delete(code);
    for (const [t, inv] of this.invites) if (inv.kingdom === code) this.invites.delete(t);
    return { ok: true };
  }

  ofAccount(id: number) {
    const out: any[] = [];
    for (const k of this.kingdoms.values()) {
      if (k.members.has(id)) out.push({ code: k.code, name: k.name, role: k.members.get(id), owner: k.owner === id, members: k.members.size });
    }
    out.sort((a, b) => a.name.localeCompare(b.name, undefined, { numeric: true, sensitivity: "base" }));
    return out;
  }

  /** An invite for `code` made by an admin; "" is an access invite (0 is the server itself). */
  makeInvite(code: string, by: number): Result {
    if (code !== "") {
      if (!this.isAdmin(code, by)) return fail("forbidden");
      let open = 0;
      for (const inv of this.invites.values()) if (inv.kingdom === code && !inv.link && this.usable(inv)) open++;
      if (open >= this.rules.max_open_invites) return fail("limit");
    }
    let today = 0;
    for (const inv of this.invites.values()) if (inv.by === by && !inv.link && inv.made > this.clock() - 86400) today++;
    if (by !== 0 && today >= this.rules.invites_per_day) return fail("limit");
    let token = code === "" ? newToken() : newInviteCode();
    while (this.invites.has(token)) token = newInviteCode();
    const uses = code !== "" ? this.rules.invite_uses : this.rules.access_uses;
    const days = code !== "" ? this.rules.invite_days : this.rules.access_days;
    const inv: Invite = { token, kingdom: code, by, made: this.clock(), expires: this.clock() + days * 86400, uses };
    this.invites.set(token, inv);
    return { ok: true, token, expires: inv.expires, uses };
  }

  /** The Kingdom's friend link: one standing code any member may share, used as often as the Kingdom has room. Showing it renews its
   *  days; an admin ends it with `revokeInvite` (the next ask makes a new one). */
  friendLink(code: string, by: number): Result {
    if (this.roleOf(code, by) === "") return fail("forbidden");
    const until = this.clock() + this.rules.friend_link_days * 86400;
    for (const inv of this.invites.values()) {
      if (inv.kingdom === code && inv.link && this.usable(inv)) {
        inv.expires = until;
        return { ok: true, token: inv.token, expires: until };
      }
    }
    let token = newInviteCode();
    while (this.invites.has(token)) token = newInviteCode();
    this.invites.set(token, { token, kingdom: code, by, made: this.clock(), expires: until, uses: 1, link: true });
    return { ok: true, token, expires: until };
  }

  static showCode(code: string): string {
    return code.length === 8 ? code.slice(0, 4) + "-" + code.slice(4) : code;
  }

  /** The stored key for what a player typed: access tokens as they are, Kingdom codes in capitals without dashes. */
  findKey(typed: string): string {
    typed = typed.trim();
    if (this.invites.has(typed)) return typed;
    return typed.toUpperCase().replaceAll("-", "").replaceAll(" ", "");
  }

  private usable(inv: Invite): boolean {
    return inv.uses > 0 && inv.expires >= this.clock();
  }

  inviteInfo(token: string): Doc {
    const inv = this.invites.get(this.findKey(token));
    if (!inv || !this.usable(inv)) return { valid: false };
    const k = this.kingdoms.get(inv.kingdom);
    if (inv.kingdom !== "" && !k) return { valid: false };
    return { valid: true, type: inv.kingdom === "" ? "access" : "kingdom", kingdom: inv.kingdom, kingdom_name: k?.name ?? "", by: inv.by };
  }

  hasRoom(code: string): boolean {
    const k = this.kingdoms.get(code);
    return !!k && k.members.size < this.rules.max_members;
  }

  openInvites(code: string, by: number) {
    if (!this.isAdmin(code, by)) return [];
    return [...this.invites.values()].filter((i) => i.kingdom === code && this.usable(i)).map((i) => ({ token: i.token, expires: i.expires, uses: i.uses, link: !!i.link }));
  }

  openAccess() {
    return [...this.invites.values()]
      .filter((i) => i.kingdom === "" && this.usable(i))
      .map((i) => ({ token: i.token, expires: i.expires, uses: i.uses }))
      .sort((a, b) => a.expires - b.expires);
  }

  revokeInvite(token: string, by: number): Result {
    token = this.findKey(token);
    const inv = this.invites.get(token);
    if (!inv || !this.isAdmin(inv.kingdom, by)) return fail("forbidden");
    this.invites.delete(token);
    return { ok: true };
  }

  revokeAccess(token: string): Result {
    const inv = this.invites.get(token);
    if (!inv || inv.kingdom !== "") return fail("forbidden");
    this.invites.delete(token);
    return { ok: true };
  }

  redeem(token: string, id: number): Result {
    token = this.findKey(token);
    const inv = this.invites.get(token);
    if (!inv || !this.usable(inv)) return fail("bad_invite");
    const code = inv.kingdom;
    if (code !== "") {
      const k = this.kingdoms.get(code);
      if (!k) return fail("bad_invite");
      if (k.members.has(id)) return { ok: true, kingdom: code };
      if (inv.link && k.removed?.includes(id)) return fail("removed");
      if (k.members.size >= this.rules.max_members) return fail("full");
      k.members.set(id, PLAYER);
      if (k.removed) { k.removed = k.removed.filter((r) => r !== id); if (!k.removed.length) delete k.removed; }
    }
    if (!inv.link) inv.uses -= 1;
    if (inv.uses <= 0) this.invites.delete(token);
    return { ok: true, kingdom: code };
  }

  members(code: string) {
    const k = this.kingdoms.get(code);
    if (!k) return [];
    return [...k.members].map(([id, role]) => ({ id, role, owner: k.owner === id }));
  }

  kick(code: string, by: number, target: number): Result {
    if (!this.isAdmin(code, by) || this.roleOf(code, target) === "") return fail("forbidden");
    if (this.isOwner(code, target) || target === by) return fail("forbidden");
    if (this.roleOf(code, target) === ADMIN && !this.isOwner(code, by)) return fail("forbidden");
    const k = this.kingdoms.get(code)!;
    k.members.delete(target);
    k.removed = [...(k.removed ?? []).filter((r) => r !== target), target];
    return { ok: true };
  }

  setRole(code: string, by: number, target: number, role: string): Result {
    if (!this.isOwner(code, by) || this.roleOf(code, target) === "" || this.isOwner(code, target)) return fail("forbidden");
    if (role !== ADMIN && role !== PLAYER) return fail("invalid");
    this.kingdoms.get(code)!.members.set(target, role);
    return { ok: true };
  }

  leave(code: string, id: number): Result {
    if (this.roleOf(code, id) === "" || this.isOwner(code, id)) return fail("forbidden");
    this.kingdoms.get(code)!.members.delete(id);
    return { ok: true };
  }

  removeAccount(id: number): string[] {
    const left: string[] = [];
    for (const k of this.kingdoms.values()) if (k.members.delete(id)) left.push(k.code);
    for (const [t, inv] of this.invites) if (inv.by === id) this.invites.delete(t);
    return left;
  }

  postTime(code: string, week: number, name: string, ticks: number, size: number): boolean {
    if (!this.kingdoms.has(code) || ticks <= 0 || name === "") return false;
    let board = this.boards.get(code);
    if (!board || board.week !== week) board = { week, times: [] };
    const times = board.times;
    const k = times.findIndex((t) => t.name === name);
    if (k >= 0) {
      if (times[k].ticks <= ticks) {
        this.boards.set(code, board);
        return true;
      }
      times.splice(k, 1);
    }
    times.push({ name, ticks });
    times.sort((a, b) => a.ticks - b.ticks || (a.name < b.name ? -1 : a.name > b.name ? 1 : 0));
    if (times.length > size) times.length = size;
    this.boards.set(code, board);
    return times.some((t) => t.name === name);
  }

  timesOf(code: string, week: number) {
    const b = this.boards.get(code);
    return b && b.week === week ? b.times.map((t) => ({ ...t })) : [];
  }

  toDict(): Doc {
    return {
      kingdoms: [...this.kingdoms.values()].map((k) => ({ ...k, members: Object.fromEntries(k.members), removed: k.removed ?? [] })),
      invites: [...this.invites.values()],
      boards: [...this.boards].map(([code, b]) => ({ code, week: b.week, times: b.times })),
    };
  }

  loadDict(data: Doc): void {
    this.kingdoms.clear();
    this.invites.clear();
    this.boards.clear();
    for (const row of data.boards ?? []) {
      this.boards.set(String(row.code), { week: Number(row.week), times: (row.times ?? []).map((t: any) => ({ name: String(t.name), ticks: Number(t.ticks) })) });
    }
    for (const k of data.kingdoms ?? []) {
      const members = new Map<number, string>();
      for (const id of Object.keys(k.members)) members.set(Number(id), String(k.members[id]));
      this.kingdoms.set(String(k.code), { code: String(k.code), name: String(k.name), owner: Number(k.owner), members, created: Number(k.created ?? 0), ...(Array.isArray(k.removed) && k.removed.length ? { removed: k.removed.map(Number).filter((n: number) => Number.isFinite(n)) } : {}) });
    }
    for (const inv of data.invites ?? []) {
      this.invites.set(String(inv.token), {
        token: String(inv.token), kingdom: String(inv.kingdom), by: Number(inv.by),
        made: Number(inv.made), expires: Number(inv.expires), uses: Number(inv.uses), ...(inv.link ? { link: true } : {}),
      });
    }
  }
}

export { cleanCode };
