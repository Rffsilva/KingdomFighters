// The Online Kingdom as the courtyard sees it (docs/design/shared-castle.md): when the browser holds an Online sign-in, the castle shows
// the Kingdom every member shares, read from the server every `pollMs`, and what this player does in the courtyard and in fights is
// told to it (yard work, deeds), so the friends see it. Without a sign-in the castle shows the device's own Kingdom. The game still pays
// the player locally (local first): this only makes the shared Kingdom see the same work.
import * as G from "../gd/runtime";
import { AccountClient, type Answer } from "../../netcode/src/accountClient";
import { KingdomState } from "../sim/kingdom_state";

/** The Online menu's keys (src/online/session.ts TOKEN_KEY and KINGDOM_KEY; a test keeps them the same) and the hosted server. */
export const TOKEN_KEY = "kf.online.token.v1", CODE_KEY = "kf.next.kingdom.code", SERVER_URL = "wss://api.kingdomfighters.dev";
export const POLL_MS = 30000;

const store = (): Storage | null => { try { return typeof localStorage === "undefined" ? null : localStorage; } catch { return null; } };

export interface SharedOptions { url: string; token: string; code?: string; wsFactory?: any; pollMs?: number }

export class SharedKingdom {
  /** The shared Kingdom as the server last answered it, null until the first answer. */
  realm: any = null;
  /** This player's member key in it, the Kingdom's code and name. */
  member = ""; code = ""; name = "";
  /** "" while it works, else why it does not ("signed_out", "no_kingdom", "offline"). */
  problem = "";
  /** Raised on every answer that carried the realm. */
  onChange: () => void = () => {};
  private client: AccountClient;
  private timer: ReturnType<typeof setInterval> | null = null;
  private chain: Promise<unknown> = Promise.resolve();

  constructor(private opts: SharedOptions) {
    this.client = new AccountClient(opts.url, opts.wsFactory);
    this.code = opts.code ?? "";
  }

  /** The feed for this browser: null when nobody is signed in to Online here. */
  static fromBrowser(search = typeof location === "undefined" ? "" : location.search): SharedKingdom | null {
    const token = store()?.getItem(TOKEN_KEY);
    if (!token) return null;
    return new SharedKingdom({ url: new URLSearchParams(search).get("kf_server") ?? SERVER_URL, token, code: store()?.getItem(CODE_KEY) ?? "" });
  }

  private ask(op: Record<string, unknown>): Promise<Answer> {
    // One at a time, in order: a work report and the poll never cross.
    const next = this.chain.then(() => this.client.request({ token: this.opts.token, ...op })).catch(() => ({ ok: false, error: "offline" }) as Answer);
    this.chain = next;
    return next;
  }

  private take(a: any): boolean {
    if (!a?.ok) { this.problem = String(a?.error ?? "offline") === "offline" ? "offline" : this.problem; return false; }
    if (a.realm) {
      this.realm = KingdomState.from_dict(G.fromPlain(a.realm));
      this.member = String(a.member ?? this.member);
      this.problem = "";
      this.onChange();
    }
    return true;
  }

  /** Finds the Kingdom (the last one entered Online, else the first the account is in) and reads it; then keeps reading. */
  async start(): Promise<boolean> {
    const ok = await this.find();
    // Also after a failed first try: a connection that was down at the page's start is tried again by the poll.
    if (!this.timer && (this.opts.pollMs ?? POLL_MS) > 0) this.timer = setInterval(() => void this.poll(), this.opts.pollMs ?? POLL_MS);
    return ok;
  }

  private async find(): Promise<boolean> {
    const list: any = await this.ask({ op: "kingdoms" });
    if (!list.ok) { this.problem = String(list.error ?? "") === "offline" ? "offline" : "signed_out"; return false; }
    const rows: any[] = list.kingdoms ?? [];
    const row = rows.find((k) => String(k.code) === this.code) ?? rows[0];
    if (!row) { this.problem = "no_kingdom"; return false; }
    this.code = String(row.code); this.name = String(row.name ?? "");
    return this.poll();
  }

  async poll(): Promise<boolean> {
    if (!this.code) return this.problem === "offline" ? this.find() : false;
    return this.take(await this.ask({ op: "realm_get", kingdom: this.code }));
  }

  /** Strokes worked at a yard in the courtyard, told to the shared Kingdom (the server pays them into it under this member's name). */
  async work(yard: string, strokes: number, clean: number): Promise<boolean> {
    if (!this.code || strokes <= 0) return false;
    return this.take(await this.ask({ op: "realm_work", kingdom: this.code, yard, strokes, clean }));
  }

  /** Renown this member earned out in the world or from quests, paid into the shared Kingdom (`realm_renown`). */
  async renown(amount: number): Promise<boolean> {
    if (!this.code || amount <= 0) return false;
    return this.take(await this.ask({ op: "realm_renown", kingdom: this.code, amount: Math.trunc(amount) }));
  }

  /** A deed for the castle to show (KingdomState.DEED_KINDS: boss, god, deep ...). */
  async deed(kind: string, what: string): Promise<boolean> {
    if (!this.code || !what) return false;
    return this.take(await this.ask({ op: "realm_deed", kingdom: this.code, kind, what }));
  }

  stop(): void { if (this.timer) clearInterval(this.timer); this.timer = null; }
}

/** Writes a deed of the saved character: on the device's Kingdom always, and on the Online Kingdom when this browser is signed in (best effort). */
export function reportDeed(save: { sheet: any; chest: any }, kind: string, what: string, shared: SharedKingdom | null = null, at = Math.floor(Date.now() / 1000)): void {
  if (!what) return;
  try { save.chest.realm.note_deed(String(save.sheet.name || "You"), kind, what, at); } catch (e) { console.warn("the deed was not written", e); }
  const feed = shared ?? SharedKingdom.fromBrowser();
  if (!feed) return;
  void (async () => { if (feed.code || (await feed.start())) await feed.deed(kind, what); if (!shared) feed.stop(); })();
}
