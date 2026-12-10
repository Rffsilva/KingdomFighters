import { EventEmitter } from "node:events";
import type { ServerRules } from "./rules.js";
import { DEFAULT_RULES } from "./rules.js";
import { type DocStore, type Doc } from "./store.js";
import { AccountBook, type Account } from "./accountBook.js";
import { KingdomBook, fail, type Result } from "./kingdomBook.js";
import * as Pw from "./passwords.js";
import { newRecoveryKey, cleanSecret, newInviteCode } from "./codes.js";
import { type Mailer, NoMailer } from "./mailer.js";
import { type RealmEngine, NoRealm, type RealmContext } from "./realm.js";
import * as Vault from "./vault.js";

export const RUN_KINDS = ["dungeon", "survivor"];

type Tries = { count: number; until: number };

/**
 * Accounts, Kingdoms, invite links, the cloud save (vault) and what players can ask of them
 * (scripts/server/server_state.gd). `handle` takes one request, an object with an "op" (and a
 * sign-in "token" for everything but logging in) and answers {ok: true, ...} or {ok: false, error}.
 * Events: "membership_ended" (kingdom, accountId; 0 = Kingdom gone), "account_disabled" (accountId).
 */
export class ServerState extends EventEmitter {
  rules: ServerRules;
  accounts = new AccountBook();
  kingdoms: KingdomBook;
  mailer: Mailer = new NoMailer();
  realmEngine: RealmEngine = new NoRealm();
  codec: Vault.VaultCodec = Vault.defaultCodec;
  /** Whether an account is in a Kingdom's room right now. */
  isOnline: (account: number, kingdom: string) => boolean = () => false;

  private vaults = new Map<number, Doc>();
  private banks = new Map<string, Doc>();
  private failures = new Map<string, Tries>();
  private addressFailures = new Map<string, Tries>();
  /** When each address made its guest accounts (seconds), for the daily limit. */
  private guestsMade = new Map<string, number[]>();
  private resets = new Map<string, { code: any; until: number; sent: number }>();

  constructor(public store: DocStore, rules: ServerRules = DEFAULT_RULES) {
    super();
    this.rules = rules;
    this.kingdoms = new KingdomBook(rules);
    this.accounts.loadDict(store.read("accounts"));
    this.kingdoms.loadDict(store.read("kingdoms"));
  }

  now(): number {
    return this.kingdoms.clock();
  }

  /** Both books share one clock (tests replace it). */
  setClock(clock: () => number): void {
    this.kingdoms.clock = clock;
    this.accounts.clock = clock;
  }

  /** The one-time link that creates the first account, or "" when accounts exist. */
  ensureBootstrap(): string {
    if (!this.accounts.isEmpty()) return "";
    for (const inv of this.kingdoms.invites.values()) {
      if (inv.kingdom === "" && inv.by === 0 && inv.uses > 0 && inv.expires >= this.now()) return inv.token;
    }
    const made = this.kingdoms.makeInvite("", 0);
    this.save();
    return made.token;
  }

  save(): void {
    this.store.write("accounts", this.accounts.toDict());
    this.store.write("kingdoms", this.kingdoms.toDict());
  }

  // ---- the vault (the cloud save) ----

  vault(accountId: number): Doc {
    let v = this.vaults.get(accountId);
    if (!v) {
      const saved = this.store.read(`vault_${accountId}`);
      v = saved.rev !== undefined ? saved : Vault.emptyVault(this.codec);
      // A saved vault that lost a part (an older or cut-off write) must not make every later ask of it throw.
      const isObj = (x: unknown) => !!x && typeof x === "object" && !Array.isArray(x);
      if (!isObj(v.roster)) v.roster = this.codec.cleanRoster({});
      if (!isObj(v.chest)) v.chest = this.codec.cleanChest({});
      if (!Number.isFinite(Number(v.rev))) v.rev = 0;
      this.codec.tuckSpares(v);
      this.vaults.set(accountId, v);
    }
    return v;
  }

  /** The character in `slot` of the account's vault, or null (what a room's referee reads). */
  characterOf(accountId: number, slot: number): Doc | null {
    const slots = this.vault(accountId).roster?.slots ?? [];
    const s = slots[slot];
    return slot >= 0 && s && typeof s === "object" ? s : null;
  }

  /** Changes an account's vault on the server's own say; the new revision is saved. */
  grant<T>(accountId: number, change: (vault: Doc) => T): T | null {
    if (!this.accounts.accounts.has(accountId)) return null;
    const cur = this.vault(accountId);
    this.store.write(`vault_${accountId}_before`, { rev: cur.rev, roster: cur.roster, chest: cur.chest });
    const answer = change(cur);
    cur.rev = Number(cur.rev) + 1;
    this.store.write(`vault_${accountId}`, cur);
    return answer;
  }

  bank(code: string): { pieces: Doc[] } {
    let b = this.banks.get(code);
    if (!b) {
      const saved = this.store.read(`bank_${code}`);
      b = Array.isArray(saved.pieces) ? (saved as any) : { pieces: [] };
      this.banks.set(code, b!);
    }
    return b as { pieces: Doc[] };
  }

  bankMove(code: string, accountId: number, putting: boolean, piece: unknown): Result {
    if (this.kingdoms.roleOf(code, accountId) === "") return fail("forbidden");
    const wanted = this.codec.cleanPiece(piece);
    if (!wanted) return fail("invalid");
    const held = this.bank(code).pieces;
    const armory: Doc[] = this.vault(accountId).chest?.pieces ?? [];
    const from = putting ? armory : held;
    const to = putting ? held : armory;
    const key = Vault.stable(wanted);
    const at = from.findIndex((p) => p && typeof p === "object" && Vault.stable(p) === key);
    if (at < 0) return fail("not_found");
    if (putting ? to.length >= this.codec.kingdomCapacity + this.realmEngine.bankSlots(code) : !this.codec.armoryHasRoom(to.length)) {
      return fail(putting ? "bank_full" : "armory_full");
    }
    this.grant(accountId, (vault) => {
      vault.chest.pieces = armory;
      to.push(from[at]);
      from.splice(at, 1);
    });
    this.store.write(`bank_${code}`, this.bank(code));
    return { ok: true, pieces: held };
  }

  /** A deleted Kingdom's bank goes to its owner's Armory (nothing is lost) and its documents end with it. */
  private returnBank(code: string, ownerId: number): void {
    const held = this.bank(code).pieces;
    if (held.length > 0) {
      const pieces = held.slice();
      this.grant(ownerId, (vault) => {
        const armory: Doc[] = vault.chest.pieces ?? [];
        armory.push(...pieces);
        vault.chest.pieces = armory;
      });
      held.length = 0;
    }
    this.store.write(`bank_${code}`, this.bank(code));
    this.realmEngine.forget(code);
    this.store.write(`realm_${code}`, {});
    this.banks.delete(code);
  }

  deleteAccount(targetId: number, deleteOwned = false, bankHeir = 0): Result {
    const account = this.accounts.accounts.get(targetId);
    if (!account || account.owner) return fail("forbidden");
    const owned = [...this.kingdoms.kingdoms.values()].filter((k) => k.owner === targetId).map((k) => k.code);
    if (owned.length && !deleteOwned) return fail("owns_kingdom");
    for (const code of owned) {
      this.kingdoms.delete(code, targetId);
      this.returnBank(code, bankHeir);
      this.emit("membership_ended", code, 0);
    }
    const left = this.kingdoms.removeAccount(targetId);
    this.accounts.remove(targetId);
    this.vaults.delete(targetId);
    this.store.remove(`vault_${targetId}`);
    this.store.remove(`vault_${targetId}_before`);
    this.store.remove(`runs_${targetId}`);
    this.failures.delete(account.email);
    this.resets.delete(account.email);
    this.emit("account_disabled", targetId);
    for (const code of left) this.emit("membership_ended", code, targetId);
    this.save();
    return { ok: true };
  }

  /** Removes guest accounts nobody can reach any more: a guest signs in only with the token its browser keeps, so once every sign-in of
   *  it has run out (`session_days` unused) or was closed, the account, its membership and its save are dead weight. A guest that owns a
   *  Kingdom stays. Returns how many were removed. */
  sweepGuests(): number {
    const now = this.now();
    const live = new Set<number>();
    for (const s of this.accounts.sessions.values()) if (s.expires >= now) live.add(s.account);
    let removed = 0;
    for (const a of [...this.accounts.accounts.values()]) {
      if (!a.guest || a.owner || live.has(a.id)) continue;
      if (this.deleteAccount(a.id).ok) removed++;
    }
    return removed;
  }

  sendFeedback(account: Account, op: Doc): Result {
    const text = String(op.text ?? "").trim().slice(0, this.rules.feedback_text_max);
    if (!text) return fail("empty");
    const held: Doc[] = this.store.read("feedback").notes ?? [];
    const mine = held.filter((n) => Number(n.account ?? 0) === account.id).length;
    if (mine >= this.rules.feedback_per_account) return fail("too_many");
    held.push({ account: account.id, name: account.name, at: this.now(), where: String(op.where ?? "").trim().slice(0, this.rules.feedback_where_max), text });
    while (held.length > this.rules.feedback_max) held.shift();
    this.store.write("feedback", { notes: held });
    return { ok: true };
  }

  // ---- requests ----

  private view(a: Account): Doc {
    return { id: a.id, name: a.name, owner: a.owner, confirmed: !!a.confirmed, mail: this.mailer.enabled(), guest: !!a.guest };
  }

  async handle(op: Doc): Promise<Result> {
    const name = String(op.op ?? "");
    switch (name) {
      case "register": return this.register(op);
      case "login": return this.login(op);
      case "recover": return this.recover(op);
      case "forgot": return this.forgot(op);
      case "reset": return this.reset(op);
      case "confirm": return this.confirm(op);
      case "guest": return this.guest(op);
      case "invite_info": {
        const info = this.kingdoms.inviteInfo(String(op.invite ?? ""));
        return { ...info, ...(info.valid ? { by_name: this.accounts.accounts.get(Number(info.by))?.name ?? "" } : {}), ok: true };
      }
    }
    const account = this.accounts.accountFor(String(op.token ?? ""), this.rules.session_days);
    if (!account) return fail("bad_token");
    return this.signedIn(name, op, account);
  }

  private text(op: Doc, key: string): string {
    return String(op[key] ?? "");
  }

  private locked(email: string, from = ""): boolean {
    const now = this.now();
    return (this.failures.get(email)?.until ?? 0) > now || (from !== "" && (this.addressFailures.get(from)?.until ?? 0) > now);
  }

  private wrong(email: string, from = ""): void {
    this.failures.set(email, this.countWrong(this.failures.get(email) ?? { count: 0, until: 0 }, this.rules.login_tries));
    if (from !== "") this.addressFailures.set(from, this.countWrong(this.addressFailures.get(from) ?? { count: 0, until: 0 }, this.rules.address_tries));
  }

  private countWrong(t: Tries, limit: number): Tries {
    t.count += 1;
    if (t.count >= limit) return { count: 0, until: this.now() + this.rules.login_lock_seconds };
    return t;
  }

  private register(op: Doc): Result {
    const invite = this.text(op, "invite");
    const info = this.kingdoms.inviteInfo(invite);
    if (!info.valid) return fail("not_invited");
    if (info.type === "kingdom" && !this.kingdoms.hasRoom(info.kingdom)) return fail("full");
    const email = AccountBook.cleanEmail(this.text(op, "email"));
    if (!AccountBook.isEmail(email, this.rules.email_max)) return fail("bad_email");
    if (this.accounts.findEmail(email)) return fail("email_taken");
    const name = this.kingdoms.cleanName(this.text(op, "name"));
    if (!name) return fail("invalid_name");
    const password = this.text(op, "password");
    if (password.length < this.rules.password_min) return fail("weak_password");
    const key = newRecoveryKey();
    const account = this.accounts.create(email, info.type === "kingdom" ? this.freeName(info.kingdom, name) : name, Pw.make(password, this.rules.password_rounds), Pw.make(cleanSecret(key), this.rules.password_rounds));
    this.kingdoms.redeem(invite, account.id);
    const token = this.accounts.openSession(account.id, this.rules.session_days);
    this.sendConfirmation(account);
    this.save();
    const answer: Result = { ok: true, token, account: this.view(account), recovery_key: key };
    if (info.type === "kingdom") {
      answer.kingdom = info.kingdom;
      answer.kingdom_name = info.kingdom_name;
    }
    return answer;
  }

  /** A new member's name when a member of that Kingdom already has it (letters' case aside): "Gus 2", "Gus 3". Two plates reading "Ann" in the room,
   *  one of them a stranger from a link, could not be told apart (names are the only identity a friend sees). */
  private freeName(kingdom: string, name: string): string {
    const taken = new Set(this.kingdoms.members(kingdom).map((m) => (this.accounts.byId(m.id)?.name ?? "").toLowerCase()));
    if (!taken.has(name.toLowerCase())) return name;
    for (let n = 2; n < 1000; n++) {
      const tail = ` ${n}`;
      const t = name.slice(0, Math.max(1, this.rules.name_max - tail.length)).trimEnd() + tail;
      if (!taken.has(t.toLowerCase())) return t;
    }
    return name;
  }

  /** A friend link opened by someone with no account: a guest account with a name only, already a member of the link's Kingdom. One
   *  click to play; the player can keep the account later (`claim`). Only a Kingdom's invite opens it, so the private test's gate holds. */
  private guest(op: Doc): Result {
    const invite = this.text(op, "invite");
    const info = this.kingdoms.inviteInfo(invite);
    if (!info.valid || info.type !== "kingdom") return fail("not_invited");
    if (!this.kingdoms.hasRoom(info.kingdom)) return fail("full");
    const name = this.kingdoms.cleanName(this.text(op, "name"));
    if (!name) return fail("invalid_name");
    const from = this.text(op, "_from");
    const now = this.now();
    if (from !== "") {
      const made = (this.guestsMade.get(from) ?? []).filter((t) => t > now - 86400);
      if (made.length >= this.rules.guests_per_address) return fail("limit");
      made.push(now);
      this.guestsMade.set(from, made);
    }
    const account = this.accounts.createGuest(this.freeName(info.kingdom, name));
    this.kingdoms.redeem(invite, account.id);
    const token = this.accounts.openSession(account.id, this.rules.session_days);
    this.save();
    return { ok: true, token, account: this.view(account), kingdom: info.kingdom, kingdom_name: info.kingdom_name };
  }

  /** A guest keeps the account: an email and a password, and the recovery key in return. */
  private claim(account: Account, op: Doc): Result {
    if (!account.guest) return fail("invalid");
    const email = AccountBook.cleanEmail(this.text(op, "email"));
    if (!AccountBook.isEmail(email, this.rules.email_max)) return fail("bad_email");
    if (this.accounts.findEmail(email)) return fail("email_taken");
    const password = this.text(op, "password");
    if (password.length < this.rules.password_min) return fail("weak_password");
    const key = newRecoveryKey();
    this.accounts.claim(account.id, email, Pw.make(password, this.rules.password_rounds), Pw.make(cleanSecret(key), this.rules.password_rounds));
    this.sendConfirmation(account);
    this.save();
    return { ok: true, account: this.view(account), recovery_key: key };
  }

  /** Mails the link that confirms the account's email; false when nothing was sent. */
  private sendConfirmation(account: Account): boolean {
    if (!this.mailer.enabled() || account.confirmed || account.email === "") return false;
    const now = this.now();
    const earlier = account.confirm ?? {};
    if (earlier.sent !== undefined && Number(earlier.sent) + this.rules.reset_resend_seconds > now) return false;
    const code = newRecoveryKey().replaceAll("-", "").slice(0, 8);
    account.confirm = { code: Pw.make(code, this.rules.password_rounds), until: now + this.rules.confirm_hours * 3600, sent: now };
    void this.mailer.send(account.email, "Confirm your Kingdom Fighters email",
      `Hello ${account.name},\n\nOpen this link to confirm your email:\n${this.rules.web_url}?confirm=${account.id}-${code}\nIt works for ${this.rules.confirm_hours} hours. If you did not make an account, ignore this mail.\n`);
    return true;
  }

  private confirm(op: Doc): Result {
    const parts = this.text(op, "link").split("-");
    const account = parts.length === 2 ? this.accounts.accounts.get(parseInt(parts[0]) || 0) : undefined;
    const from = this.text(op, "_from");
    const key = account?.email ?? "";
    if (this.locked(key, from)) return fail("locked");
    const pending = account?.confirm ?? {};
    if (!account || Object.keys(pending).length === 0 || Number(pending.until) < this.now() || !Pw.check(cleanSecret(parts[1]), pending.code)) {
      this.wrong(key, from);
      return fail("bad_confirmation");
    }
    account.confirmed = true;
    account.confirm = {};
    this.save();
    return { ok: true };
  }

  private recover(op: Doc): Result {
    const email = AccountBook.cleanEmail(this.text(op, "email"));
    const from = this.text(op, "_from");
    if (this.locked(email, from)) return fail("locked");
    const account = this.accounts.findEmail(email);
    if (!account || !Pw.check(cleanSecret(this.text(op, "key")), account.recovery)) {
      this.wrong(email, from);
      return fail("bad_recovery");
    }
    return this.newPassword(account, this.text(op, "password"));
  }

  private newPassword(account: Account, password: string): Result {
    if (password.length < this.rules.password_min) return fail("weak_password");
    if (account.disabled) return fail("disabled");
    const key = newRecoveryKey();
    this.accounts.setPassword(account.id, Pw.make(password, this.rules.password_rounds), Pw.make(cleanSecret(key), this.rules.password_rounds));
    this.failures.delete(account.email);
    this.resets.delete(account.email);
    const token = this.accounts.openSession(account.id, this.rules.session_days);
    this.save();
    return { ok: true, token, account: this.view(account), recovery_key: key };
  }

  /** Mails a reset code; the answer is the same whether or not the address has an account. */
  private async forgot(op: Doc): Promise<Result> {
    if (!this.mailer.enabled()) return fail("no_mail");
    const email = AccountBook.cleanEmail(this.text(op, "email"));
    const account = this.accounts.findEmail(email);
    const now = this.now();
    const earlier = this.resets.get(email);
    if (!account || account.disabled || (earlier && earlier.sent + this.rules.reset_resend_seconds > now)) return { ok: true };
    const code = newRecoveryKey().replaceAll("-", "").slice(0, 8);
    this.resets.set(email, { code: Pw.make(code, this.rules.password_rounds), until: now + this.rules.reset_minutes * 60, sent: now });
    void this.mailer.send(email, "Your Kingdom Fighters reset code",
      `Hello ${account.name},\n\nYour reset code is ${code}\nIt works for ${this.rules.reset_minutes} minutes. If you did not ask for it, ignore this mail.\n`);
    return { ok: true };
  }

  private reset(op: Doc): Result {
    const email = AccountBook.cleanEmail(this.text(op, "email"));
    const from = this.text(op, "_from");
    if (this.locked(email, from)) return fail("locked");
    const account = this.accounts.findEmail(email);
    const pending = this.resets.get(email);
    if (!account || !pending || pending.until < this.now() || !Pw.check(cleanSecret(this.text(op, "code")), pending.code)) {
      this.wrong(email, from);
      return fail("bad_recovery");
    }
    return this.newPassword(account, this.text(op, "password"));
  }

  private login(op: Doc): Result {
    if (this.text(op, "token") !== "") {
      const resumed = this.accounts.accountFor(this.text(op, "token"), this.rules.session_days);
      if (!resumed) return fail("bad_token");
      return { ok: true, account: this.view(resumed), token: this.text(op, "token") };
    }
    const email = AccountBook.cleanEmail(this.text(op, "email"));
    const from = this.text(op, "_from");
    if (this.locked(email, from)) return fail("locked");
    const account = this.accounts.findEmail(email);
    if (!account || !Pw.check(this.text(op, "password"), account.password)) {
      this.wrong(email, from);
      return fail("bad_login");
    }
    if (account.disabled) return fail("disabled");
    this.failures.delete(email);
    const token = this.accounts.openSession(account.id, this.rules.session_days);
    this.save();
    return { ok: true, token, account: this.view(account) };
  }

  private signedIn(name: string, op: Doc, account: Account): Result {
    const id = account.id;
    const code = String(op.kingdom ?? "");
    const owner = account.owner;
    switch (name) {
      case "resume":
        return { ok: true, account: this.view(account) };
      case "claim": return this.claim(account, op);
      case "friend_link": {
        const r = this.kingdoms.friendLink(code, id);
        if (r.ok) this.save();
        return r;
      }
      case "change_password": {
        if (account.guest || !Pw.check(this.text(op, "old"), account.password)) return fail("bad_login");
        if (this.text(op, "new").length < this.rules.password_min) return fail("weak_password");
        this.accounts.setPassword(id, Pw.make(this.text(op, "new"), this.rules.password_rounds));
        const token = this.accounts.openSession(id, this.rules.session_days);
        this.save();
        return { ok: true, token };
      }
      case "vault_get": {
        const v = this.vault(id);
        return { ok: true, rev: v.rev, roster: v.roster, chest: v.chest, settings: v.settings ?? {}, account: id };
      }
      case "vault_put": return this.vaultPut(id, op);
      case "run_get": {
        const held = this.store.read(`runs_${id}`);
        const runs: Doc = {};
        for (const k of RUN_KINDS) runs[k] = String(held[k] ?? "");
        return { ok: true, runs };
      }
      case "run_put": {
        const kind = this.text(op, "kind");
        const text = op.text ?? "";
        if (!RUN_KINDS.includes(kind) || typeof text !== "string") return fail("invalid_run");
        if (text.length > this.rules.run_max_bytes) return fail("too_big");
        const kept = this.store.read(`runs_${id}`);
        if (text === "") delete kept[kind];
        else kept[kind] = text;
        this.store.write(`runs_${id}`, kept);
        return { ok: true };
      }
      case "bank_get":
        if (this.kingdoms.roleOf(code, id) === "") return fail("forbidden");
        return { ok: true, pieces: this.bank(code).pieces };
      case "bank_put":
      case "bank_take":
        return this.bankMove(code, id, name === "bank_put", op.piece);
      case "send_confirmation":
        if (!this.mailer.enabled()) return fail("no_mail");
        if (this.sendConfirmation(account)) this.save();
        return { ok: true };
      case "send_feedback":
        return this.sendFeedback(account, op);
      case "feedback_list":
        if (!owner) return fail("forbidden");
        return { ok: true, notes: this.store.read("feedback").notes ?? [] };
      case "logout":
        this.accounts.closeSession(String(op.token));
        this.save();
        return { ok: true };
      case "join": {
        if (this.kingdoms.inviteInfo(this.text(op, "invite")).type !== "kingdom") return fail("bad_invite");
        const r = this.kingdoms.redeem(this.text(op, "invite"), id);
        if (r.ok) this.save();
        return r;
      }
      case "make_access": {
        if (!owner) return fail("forbidden");
        const r = this.kingdoms.makeInvite("", id);
        if (r.ok) this.save();
        return r;
      }
      case "access_invites":
        return owner ? { ok: true, invites: this.kingdoms.openAccess() } : fail("forbidden");
      case "revoke_access": {
        if (!owner) return fail("forbidden");
        const r = this.kingdoms.revokeAccess(this.text(op, "invite"));
        if (r.ok) this.save();
        return r;
      }
      case "accounts":
        if (!owner) return fail("forbidden");
        return { ok: true, accounts: [...this.accounts.accounts.values()].map((a) => ({ id: a.id, name: a.name, email: a.email, owner: a.owner, disabled: a.disabled })) };
      case "kingdoms":
        return { ok: true, kingdoms: this.kingdoms.ofAccount(id) };
      case "create_kingdom": {
        const r = this.kingdoms.create(id, String(op.name ?? ""));
        if (r.ok) this.save();
        return r;
      }
      case "delete_kingdom": {
        const r = this.kingdoms.delete(code, id);
        if (r.ok) {
          this.returnBank(code, id);
          this.emit("membership_ended", code, 0);
          this.save();
        }
        return r;
      }
      case "members": {
        if (this.kingdoms.roleOf(code, id) === "") return fail("forbidden");
        const members = this.kingdoms.members(code).map((m) => ({
          id: m.id, name: this.accounts.accounts.get(m.id)?.name ?? "?", role: m.role, owner: m.owner, online: this.isOnline(m.id, code),
        }));
        return { ok: true, members };
      }
      case "make_invite": {
        if (code === "") return fail("forbidden");
        const r = this.kingdoms.makeInvite(code, id);
        if (r.ok) this.save();
        return r;
      }
      case "invites":
        return { ok: true, invites: this.kingdoms.openInvites(code, id) };
      case "revoke_invite": {
        const r = this.kingdoms.revokeInvite(String(op.invite ?? ""), id);
        if (r.ok) this.save();
        return r;
      }
      case "kick": {
        const target = Math.trunc(Number(op.account ?? 0));
        const r = this.kingdoms.kick(code, id, target);
        if (r.ok) {
          this.emit("membership_ended", code, target);
          this.save();
        }
        return r;
      }
      case "set_role": {
        const r = this.kingdoms.setRole(code, id, Math.trunc(Number(op.account ?? 0)), String(op.role ?? ""));
        if (r.ok) this.save();
        return r;
      }
      case "leave": {
        const r = this.kingdoms.leave(code, id);
        if (r.ok) {
          this.emit("membership_ended", code, id);
          this.save();
        }
        return r;
      }
      case "disable": {
        if (!owner) return fail("forbidden");
        const target = Math.trunc(Number(op.account ?? 0));
        if (target === id || !this.accounts.accounts.has(target)) return fail("forbidden");
        this.accounts.disable(target);
        this.emit("account_disabled", target);
        this.save();
        return { ok: true };
      }
      case "enable": {
        if (!owner) return fail("forbidden");
        const back = Math.trunc(Number(op.account ?? 0));
        if (!this.accounts.accounts.has(back)) return fail("forbidden");
        this.accounts.enable(back);
        this.save();
        return { ok: true };
      }
      case "delete_account":
        if (!Pw.check(this.text(op, "password"), account.password)) return fail("bad_login");
        return this.deleteAccount(id);
      case "temp_password": {
        if (!owner) return fail("forbidden");
        const needy = this.accounts.accounts.get(Math.trunc(Number(op.account ?? 0)));
        if (!needy || needy.id === id) return fail("forbidden");
        const temp = newInviteCode();
        this.accounts.setPassword(needy.id, Pw.make(temp, this.rules.password_rounds));
        this.failures.delete(needy.email);
        this.resets.delete(needy.email);
        this.emit("account_disabled", needy.id);
        this.save();
        return { ok: true, password: temp };
      }
      case "remove_account": {
        if (!owner) return fail("forbidden");
        const doomed = Math.trunc(Number(op.account ?? 0));
        if (doomed === id) return fail("forbidden");
        return this.deleteAccount(doomed, true, id);
      }
      case "hand_over": {
        if (!owner) return fail("forbidden");
        const next = Math.trunc(Number(op.account ?? 0));
        if (next === id || !this.accounts.accounts.has(next)) return fail("forbidden");
        this.accounts.handOver(id, next);
        this.save();
        return { ok: true };
      }
    }
    if (this.realmEngine.ops.has(name)) {
      if (this.kingdoms.roleOf(code, id) === "") return fail("forbidden");
      return this.realmEngine.op(name, op, this.realmContext(code, account));
    }
    return fail("unknown_op");
  }

  private realmContext(code: string, account: Account): RealmContext {
    return {
      code, account, now: this.now(), isAdmin: this.kingdoms.isAdmin(code, account.id),
      grant: (id, change) => this.grant(id, change), vault: (id) => this.vault(id),
    };
  }

  private vaultPut(id: number, op: Doc): Result {
    const cur = this.vault(id);
    const rosterIn = op.roster ?? cur.roster;
    const chestIn = op.chest ?? cur.chest;
    const isObj = (v: unknown) => !!v && typeof v === "object" && !Array.isArray(v);
    if (!isObj(rosterIn) || !isObj(chestIn)) return fail("invalid_vault");
    if (Math.trunc(Number(op.rev ?? -1)) !== Number(cur.rev)) {
      return { ok: false, error: "stale", rev: cur.rev, roster: cur.roster, chest: cur.chest, settings: cur.settings ?? {} };
    }
    if (!Vault.fits(rosterIn, chestIn)) return fail("too_big");
    // The copy before this one stays too, for a client that wiped it.
    this.store.write(`vault_${id}_before`, { rev: cur.rev, roster: cur.roster, chest: cur.chest, settings: cur.settings ?? {} });
    const heldChest = cur.chest;
    cur.roster = this.codec.cleanRoster(rosterIn);
    cur.chest = Vault.keepTrades(heldChest, this.codec.cleanChest(chestIn), this.rules.vault_check);
    if (op.settings !== undefined) cur.settings = Vault.cleanSettings(op.settings, cur.settings ?? {});
    this.codec.tuckSpares(cur);
    cur.rev = Number(cur.rev) + 1;
    this.store.write(`vault_${id}`, cur);
    return { ok: true, rev: cur.rev };
  }
}
