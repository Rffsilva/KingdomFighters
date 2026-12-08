import type { WsFactory, WsLike } from "./wsHubTransport.js";

export type Answer = { ok: boolean; error?: string; message?: string; [k: string]: unknown };

/** Why a server error code happened, in words for the player (scripts/net/account_session.gd error_text). */
export function errorText(code: string): string {
  const t: Record<string, string> = {
    unreachable: "Could not reach the game server.",
    refused: "The game server refused the request.",
    bad_token: "Your sign-in ended. Sign in again.",
    not_invited: "Kingdom Fighters is in a private test. You need an invite link from a friend's Kingdom to make an account.",
    bad_login: "That email and password don't match.",
    locked: "Too many tries. Wait ten minutes, or reset your password.",
    bad_email: "That doesn't look like an email address.",
    email_taken: "That email already has an account. Sign in instead.",
    stale: "Your characters changed on another device. Taking the newer copy.",
    too_big: "Your characters and chest are too big for the server to keep.",
    invalid_vault: "The server could not read your characters.",
    weak_password: "The password needs at least 8 characters.",
    bad_recovery: "That recovery key or code is wrong or has expired.",
    bad_confirmation: "That confirmation link is wrong or has expired. Ask for a new mail on your Kingdoms page.",
    no_mail: "This server can't send mail. Use your recovery key.",
    disabled: "This account has been disabled.",
    owns_kingdom: "You own a Kingdom. Delete it first, or ask the server owner to remove your account.",
    forbidden: "You are not allowed to do that.",
    limit: "That is more than the limit allows.",
    invalid_name: "Type a name.",
    invalid: "That is not allowed.",
    bad_invite: "That invite has expired, was already used, or is not for this.",
    full: "That Kingdom is full.",
    removed: "You were removed from this Kingdom. Ask an admin for an invite.",
    not_found: "That could not be found. It may be gone already.",
    bank_full: "The Bank is full. Make room first.",
    armory_full: "The Armory is full. Make room first.",
    too_many: "That is too many at once.",
    empty: "There is nothing to do there.",
    invalid_run: "That run could not be counted.",
    server_error: "The game server had a problem. Try again in a moment.",
    unknown_op: "This game server does not know that request. Reload the page to update.",
  };
  return t[code] ?? `Something went wrong (${code}).`;
}

/**
 * The client's side of the server's accounts (scripts/net/account_client.gd): one request, one answer, each over its own
 * websocket ("S|"+JSON). A connection that fails before it opens is tried again every RETRY_MS for up to `wakeMs`,
 * because the hosted server sleeps when empty and takes a while to start (0: a failed connection is final).
 */
export class AccountClient {
  static wakeMs = 30000;
  static readonly RETRY_MS = 2000;
  static readonly TIMEOUT_MS = 10000;
  private open = 0;

  constructor(public url: string, private factory: WsFactory = (u) => new WebSocket(u) as unknown as WsLike) {}

  busy(): boolean { return this.open > 0; }

  request(op: Record<string, unknown>, now: () => number = Date.now): Promise<Answer> {
    this.open += 1;
    const text = "S|" + JSON.stringify(op);
    const first = now();
    return new Promise<Answer>((resolve) => {
      let finished = false;
      const finish = (a: Answer, ws?: WsLike) => {
        if (finished) return;
        finished = true;
        this.open -= 1;
        try { ws?.close(); } catch { /* closed */ }
        resolve(a);
      };
      const attempt = () => {
        let ws: WsLike;
        let sent = false;
        try { ws = this.factory(this.url); } catch { finish({ ok: false, error: "unreachable" }); return; }
        let over = false;
        const fail = () => {
          if (over || finished) return;
          over = true;
          if (!sent && now() - first + AccountClient.RETRY_MS < AccountClient.wakeMs) {
            try { ws.close(); } catch { /* closed */ }
            setTimeout(attempt, AccountClient.RETRY_MS);
          } else finish({ ok: false, error: "unreachable" }, ws);
        };
        const timer = setTimeout(fail, AccountClient.TIMEOUT_MS);
        ws.onopen = () => { sent = true; ws.send(text); };
        ws.onmessage = (ev) => {
          const m = String(ev.data);
          if (m.startsWith("S|")) {
            try { const a = JSON.parse(m.slice(2)); if (a && typeof a === "object") { clearTimeout(timer); finish(a as Answer, ws); } } catch { /* wait */ }
          } else if (m.startsWith("G|ERR|")) { clearTimeout(timer); finish({ ok: false, error: "refused", message: m.slice(6) }, ws); }
        };
        ws.onclose = () => { clearTimeout(timer); fail(); };
        ws.onerror = () => {};
      };
      attempt();
    });
  }
}
