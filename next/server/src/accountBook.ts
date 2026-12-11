import type { Doc } from "./store.js";
import { newToken } from "./codes.js";

export type Account = {
  id: number;
  email: string;
  password: any;
  recovery: any;
  name: string;
  owner: boolean;
  disabled: boolean;
  created: number;
  confirmed: boolean;
  confirm: any;
  /** Made from a friend link with a name only: no email or password until the player keeps it (`claim`). */
  guest?: boolean;
};

export type Session = { account: number; expires: number };

/** Accounts and their sign-ins (scripts/server/account_book.gd). Plain data, saved as a document. */
export class AccountBook {
  accounts = new Map<number, Account>();
  private byEmail = new Map<string, number>();
  sessions = new Map<string, Session>();
  nextId = 1;
  clock: () => number = () => Math.floor(Date.now() / 1000);

  isEmpty(): boolean {
    return this.accounts.size === 0;
  }

  static cleanEmail(text: string): string {
    return text.trim().toLowerCase();
  }

  static isEmail(text: string, maxLength: number): boolean {
    if (text.length > maxLength || text.includes(" ")) return false;
    const at = text.indexOf("@");
    return at > 0 && at === text.lastIndexOf("@") && text.indexOf(".", at) > at + 1 && !text.endsWith(".");
  }

  byId(id: number): Account | undefined {
    return this.accounts.get(id);
  }
  findEmail(email: string): Account | undefined {
    const id = this.byEmail.get(AccountBook.cleanEmail(email));
    return id === undefined ? undefined : this.accounts.get(id);
  }

  create(email: string, name: string, password: any, recovery: any = {}): Account {
    email = AccountBook.cleanEmail(email);
    const account: Account = {
      id: this.nextId, email, password, recovery, name,
      owner: this.accounts.size === 0, disabled: false, created: this.clock(), confirmed: false, confirm: {},
    };
    this.accounts.set(account.id, account);
    this.byEmail.set(email, account.id);
    this.nextId += 1;
    return account;
  }

  /** A guest: a name and a sign-in token kept by the browser, nothing else. */
  createGuest(name: string): Account {
    const account: Account = {
      id: this.nextId, email: "", password: {}, recovery: {}, name,
      owner: false, disabled: false, created: this.clock(), confirmed: false, confirm: {}, guest: true,
    };
    this.accounts.set(account.id, account);
    this.nextId += 1;
    return account;
  }

  /** A guest keeps the account: it gains an email, a password and a recovery key; its sign-ins stay open. */
  claim(accountId: number, email: string, password: any, recovery: any): void {
    const a = this.accounts.get(accountId);
    if (!a || !a.guest) return;
    a.email = AccountBook.cleanEmail(email);
    a.password = password;
    a.recovery = recovery;
    delete a.guest;
    this.byEmail.set(a.email, a.id);
  }

  setPassword(accountId: number, password: any, recovery: any = null): void {
    const a = this.accounts.get(accountId);
    if (!a) return;
    a.password = password;
    if (recovery && Object.keys(recovery).length) a.recovery = recovery;
    this.dropSessions(accountId);
  }

  private dropSessions(accountId: number): void {
    for (const [t, s] of this.sessions) if (s.account === accountId) this.sessions.delete(t);
  }

  openSession(accountId: number, sessionDays: number): string {
    const token = newToken();
    this.sessions.set(token, { account: accountId, expires: this.clock() + sessionDays * 86400 });
    return token;
  }

  /** The account a token signs in (a use renews it), or undefined when unknown, expired or disabled. */
  accountFor(token: string, sessionDays: number): Account | undefined {
    const s = this.sessions.get(token);
    if (!s) return undefined;
    if (s.expires < this.clock()) {
      this.sessions.delete(token);
      return undefined;
    }
    const a = this.accounts.get(s.account);
    if (!a || a.disabled) return undefined;
    s.expires = this.clock() + sessionDays * 86400;
    return a;
  }

  closeSession(token: string): void {
    this.sessions.delete(token);
  }

  enable(id: number): void {
    const a = this.accounts.get(id);
    if (a) a.disabled = false;
  }

  handOver(from: number, to: number): void {
    const a = this.accounts.get(from);
    const b = this.accounts.get(to);
    if (a && b) {
      a.owner = false;
      b.owner = true;
      b.disabled = false;
    }
  }

  disable(id: number): void {
    const a = this.accounts.get(id);
    if (!a) return;
    a.disabled = true;
    this.dropSessions(id);
  }

  remove(id: number): void {
    const a = this.accounts.get(id);
    if (!a) return;
    if (a.email !== "") this.byEmail.delete(a.email);
    this.accounts.delete(id);
    this.dropSessions(id);
  }

  toDict(): Doc {
    return { accounts: [...this.accounts.values()], sessions: Object.fromEntries(this.sessions), next_id: this.nextId };
  }

  loadDict(data: Doc): void {
    this.accounts.clear();
    this.byEmail.clear();
    this.sessions.clear();
    for (const a of data.accounts ?? []) {
      const id = Number(a.id);
      this.accounts.set(id, {
        id, email: String(a.email), password: a.password ?? {}, recovery: a.recovery ?? {}, name: String(a.name),
        owner: !!a.owner, disabled: !!a.disabled, created: Number(a.created ?? 0),
        confirmed: !!a.confirmed, confirm: a.confirm ?? {}, ...(a.guest ? { guest: true } : {}),
      });
      if (String(a.email) !== "") this.byEmail.set(String(a.email), id);
    }
    const saved = data.sessions ?? {};
    for (const token of Object.keys(saved)) {
      this.sessions.set(token, { account: Number(saved[token].account), expires: Number(saved[token].expires) });
    }
    this.nextId = Number(data.next_id ?? this.accounts.size + 1);
  }
}
