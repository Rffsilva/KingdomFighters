// Keeps the browser save's roster (the five characters and the chest) in step with the signed-in account's vault on the game server,
// the way Godot's VaultSync does (scripts/game/vault_sync.gd): the server counts revisions; this device remembers the revision and the
// content it last agreed on (`kf.next.vault.v1`), so
// - the server is ahead and this device did not change: the server's copy replaces the local one;
// - the server is ahead and this device changed too (or never synced): the two are brought together by VaultMerge, a slot only one side
//   has is kept, two different characters in one slot ask the player which to keep;
// - the server is where this device left it: a changed save is sent (debounced);
// - a send that finds the server ahead (another device saved first) is answered with the server's copy, which replaces the local one.
// Signed out or offline: the save stays local, nothing is reported as an error. Local first: the game never waits for the server.
import * as G from "../gd/runtime";
import { AccountClient, type Answer } from "../../netcode/src/accountClient";
import type { WsFactory } from "../../netcode/src/wsHubTransport";
import { VaultMerge } from "../game/vault_merge";
import { exportSettings, importSettings } from "./vault_settings";
import { firstPad } from "../client/pads";
import { SLOTS, SAVE_KEY, emptyDoc, onRosterWritten, readRoster, store, writeRoster, type RosterDoc } from "../client/roster";

/** Same values as session.ts (kept here so the title screen need not load the online client). */
export const TOKEN_KEY = "kf.online.token.v1";
export const DEFAULT_URL = "wss://api.kingdomfighters.dev";
export const STATE_KEY = "kf.next.vault.v1";
/** The account id the local roster was last synced with, and the key a put-away roster of an account is kept under. */
export const OWNER_KEY = "kf.next.vault.owner.v1";
export const awayKey = (account: string): string => `${SAVE_KEY}.of.${account}`;

/** A different account signed in on this browser: the local roster is put away under its own account's key (never deleted), the new account's
 *  own put-away roster comes back (or an empty one starts), so the two accounts' characters never merge. A roster never synced with an
 *  account (offline play before the first sign-in) stays and merges as a first meeting. Returns true when the local roster changed. */
export function switchAccount(account: string): boolean {
  const s = store();
  if (!s || !account) return false;
  let changed = false;
  try {
    const owner = s.getItem(OWNER_KEY);
    if (owner && owner !== account) {
      const raw = s.getItem(SAVE_KEY);
      if (raw) s.setItem(awayKey(owner), raw);
      const back = s.getItem(awayKey(account));
      if (back) s.setItem(SAVE_KEY, back); else s.removeItem(SAVE_KEY);
      s.removeItem(STATE_KEY);
      changed = true;
    }
    s.setItem(OWNER_KEY, account);
  } catch { /* no room: the sync goes on as before */ }
  return changed;
}

export type Side = "device" | "account" | "combine";
/** The player's choices: a slot number or "chest" to the side to keep. */
export type Choices = Record<string, Side>;
export type Chooser = (plan: any) => Promise<Choices>;

export interface SyncOptions {
  url: string;
  token: string;
  wsFactory?: WsFactory;
  /** How long after a save the push waits (ms). */
  debounceMs?: number;
  /** Asked when two different characters share a slot; the browser shows a choice screen. */
  chooser?: Chooser;
  /** How long after a failed try the next one waits (ms). */
  retryMs?: number;
  /** The server's copy replaced what this device held (a page that already read the save should read it again). */
  onReplaced?: () => void;
}

interface State { tok: string; url: string; rev: number; roster: string; chest: string; /** Hash of the settings last agreed on (undefined in a state saved before settings travelled). */ settings?: string }

function hash(text: string): string {
  let h = 0x811c9dc5;
  for (let i = 0; i < text.length; i++) { h ^= text.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; }
  return `${text.length}:${h.toString(16)}`;
}
const rosterText = (d: RosterDoc): string => JSON.stringify({ slots: d.slots });
const chestText = (d: RosterDoc): string => JSON.stringify(d.chest ?? {});
const plain = (v: any): any => G.toPlain(v);
/** The settings in one fixed form (lists sorted), so this device's and the server's copies compare. */
const canon = (d: any): string => {
  const p = d?.progress && typeof d.progress === "object" ? d.progress : {};
  return JSON.stringify({ auto_flags: Number(d?.auto_flags ?? 0), progress: Object.fromEntries(Object.keys(p).sort().map((k) => [k, Array.isArray(p[k]) ? [...p[k]].map(String).sort() : p[k]])) });
};
const settingsHash = (d: any = exportSettings()): string => hash(canon(d));

export class VaultSync {
  /** A line about how the saves stand ("" when signed out). */
  status = "";
  /** True once the server has been asked and the two agree (or are being sent). */
  ready = false;
  /** The merge waits for the player's choice. */
  waiting = false;
  onChange: () => void = () => {};
  /** A page that redraws itself on `onChange` (the title screen) sets this; others reload once when the server's copy replaced theirs. */
  redraws = false;
  private client: AccountClient;
  private busy = false;
  private again = false;
  private timer: ReturnType<typeof setTimeout> | null = null;
  private stopped = false;
  private unhook: () => void = () => {};

  constructor(private opts: SyncOptions) {
    this.client = new AccountClient(opts.url, opts.wsFactory);
    this.unhook = onRosterWritten(() => this.saved());
  }

  private say(text: string): void { if (text !== this.status) { this.status = text; this.onChange(); } }
  private state(): State {
    try {
      const s = JSON.parse(store()?.getItem(STATE_KEY) ?? "null");
      if (s && s.tok === hash(this.opts.token) && s.url === this.opts.url) return s;
    } catch { /* unreadable: a first sync */ }
    return { tok: hash(this.opts.token), url: this.opts.url, rev: 0, roster: "", chest: "" };
  }
  private remember(rev: number, doc: RosterDoc, serverSettings?: any): void {
    try { store()?.setItem(STATE_KEY, JSON.stringify({ tok: hash(this.opts.token), url: this.opts.url, rev, roster: hash(rosterText(doc)), chest: hash(chestText(doc)), settings: serverSettings === undefined ? settingsHash() : settingsHash(serverSettings) })); } catch { /* full */ }
  }
  private changed(doc: RosterDoc, st: State): boolean { return hash(rosterText(doc)) !== st.roster || hash(chestText(doc)) !== st.chest; }
  /** The combat options or the progress differ from what was last agreed on (a state from before they travelled counts as agreed). */
  private settingsChanged(st: State): boolean { return st.settings !== undefined && settingsHash() !== st.settings; }

  stop(): void { this.stopped = true; this.unhook(); if (this.timer) clearTimeout(this.timer); if (this.retry) clearTimeout(this.retry); }

  /** Asks the server for its copy and brings the two together; resolves when this device and the account agree (or the server is out of reach). */
  async pull(): Promise<void> {
    if (this.busy) { this.again = true; return; }
    this.busy = true;
    try {
      const a: Answer = await this.client.request({ op: "vault_get", token: this.opts.token });
      if (this.stopped) return;
      if (!a.ok) { this.failed(a); return; }
      await this.meet(a);
    } finally { this.busy = false; }
    if (this.again) { this.again = false; await this.pull(); }
  }

  private async meet(a: Answer): Promise<void> {
    if (a.account !== undefined && switchAccount(String(a.account))) this.opts.onReplaced?.();
    const rev = Number(a.rev ?? 0);
    const server: RosterDoc = { slots: this.slotsOf(a.roster), chest: this.objOf(a.chest), active: 0 };
    const local = readRoster() ?? emptyDoc();
    const st = this.state();
    if (rev > st.rev) {
      // The account's settings come in first: its combat options win, its progress joins this device's.
      const settingsIn = importSettings(a.settings);
      if (!this.changed(local, st)) { this.replace(local, server, rev, settingsIn, a.settings ?? {}); this.ready = true; this.say("Your characters are kept on your account."); return; }
      await this.mergeIn(a, local, server, rev);
      return;
    }
    this.ready = true;
    if (this.changed(local, st) || this.settingsChanged(st) || rev < st.rev) await this.push(rev); // the server is behind (lost its data): the local copy goes up
    else this.say("Your characters are kept on your account.");
  }

  /** Brings the account's copy and this device's together (a slot only one side has is kept; two different characters in one slot ask the player), then sends what is left. */
  private async mergeIn(a: Answer, local: RosterDoc, server: RosterDoc, rev: number, depth = 0): Promise<void> {
      const plan = VaultMerge.plan(G.fromPlain({ slots: local.slots }), G.fromPlain({ slots: server.slots }), G.fromPlain(local.chest ?? {}), G.fromPlain(server.chest ?? {}));
      let choices: Choices = {};
      if (plan.get("conflicts").length > 0) {
        this.waiting = true; this.say("Your device and your account differ. Choose which characters to keep.");
        choices = this.opts.chooser ? await this.opts.chooser(plan) : {};
        this.waiting = false;
      }
      const dict = new G.GDDict();
      for (const [k, v] of Object.entries(choices)) dict.set(/^\d+$/.test(k) ? Number(k) : k, v);
      const merged = plain(VaultMerge.apply_(plan, dict));
      const next: RosterDoc = { slots: this.slotsOf(merged.roster), chest: this.objOf(merged.chest), active: local.active };
      writeRoster(next, false);
      this.remember(rev, server, a.settings ?? {}); // agreed on the server's revision; the merged content is what is left to send
      this.opts.onReplaced?.();
      this.ready = true;
      if (this.changed(next, this.state()) || this.settingsChanged(this.state())) await this.push(rev, depth + 1); else this.say("Your characters are kept on your account.");
  }

  /** The server's copy becomes the local one (the active slot stays where it was, or moves to a character that is left). */
  private replace(local: RosterDoc, server: RosterDoc, rev: number, settingsIn = false, serverSettings?: any): void {
    const next: RosterDoc = { slots: server.slots, chest: server.chest, active: local.active };
    if (!next.slots[next.active]) { const i = next.slots.findIndex((s) => s); if (i >= 0) next.active = i; }
    const differs = rosterText(local) !== rosterText(next) || chestText(local) !== chestText(next);
    writeRoster(next, false);
    this.remember(rev, next, serverSettings);
    if (differs || settingsIn) this.opts.onReplaced?.();
  }

  private saved(): void {
    if (this.stopped) return;
    if (this.timer) clearTimeout(this.timer);
    this.timer = setTimeout(() => { this.timer = null; void this.flush(); }, this.opts.debounceMs ?? 1500);
  }

  /** Sends a changed save now (when the first pull is done). */
  async flush(): Promise<void> {
    if (this.timer) { clearTimeout(this.timer); this.timer = null; }
    if (!this.ready || this.waiting || this.stopped) return;
    if (this.busy) { this.timer = setTimeout(() => { this.timer = null; void this.flush(); }, 200); return; }
    const doc = readRoster() ?? emptyDoc();
    if (!this.changed(doc, this.state()) && !this.settingsChanged(this.state())) return;
    this.busy = true;
    try { await this.push(); } finally { this.busy = false; }
    // A pull asked for while this send ran was put off: it runs now.
    if (this.again) { this.again = false; await this.pull(); }
  }

  private async push(base?: number, depth = 0): Promise<void> {
    const doc = readRoster() ?? emptyDoc();
    const rev = base ?? this.state().rev;
    const roster = { slots: doc.slots }, chest = doc.chest ?? {};
    const a = await this.client.request({ op: "vault_put", token: this.opts.token, rev, roster, chest, settings: exportSettings() });
    if (this.stopped) return;
    if (a.ok) { this.remember(Number(a.rev), doc); this.say("Your characters are kept on your account."); return; }
    if (a.error === "stale") {
      // Another device saved first: its copy comes in and this device's characters it does not have stay (the same merge as a first meeting).
      const server: RosterDoc = { slots: this.slotsOf(a.roster), chest: this.objOf(a.chest), active: doc.active };
      if (depth >= 3) { this.replace(doc, server, Number(a.rev), importSettings(a.settings), a.settings ?? {}); this.say("Another device saved first. Your characters were brought together."); return; }
      importSettings(a.settings);
      await this.mergeIn(a, doc, server, Number(a.rev), depth);
      this.say("Another device saved first. Your characters were brought together.");
      return;
    }
    this.failed(a);
  }

  private failed(a: Answer): void {
    const error = String(a.error ?? "");
    if (error === "bad_token") { this.ready = false; this.say("Your sign-in ended. Sign in again to keep your characters on your account."); return; }
    if (error === "unknown_op") { this.say("The server is an older version and can't keep your characters yet. They are saved on this device."); return; }
    this.say("The server can't be reached. Your characters are saved on this device and will follow.");
    this.tryAgain();
  }

  private retry: ReturnType<typeof setTimeout> | null = null;
  /** The server was out of reach: ask again in a while (and at once when the browser says it is back online), so "will follow" is true. */
  private tryAgain(): void {
    if (this.retry || this.stopped) return;
    this.retry = setTimeout(() => { this.retry = null; if (this.stopped) return; if (this.ready) void this.flush(); else void this.pull(); }, this.opts.retryMs ?? 20000);
  }
  /** The browser is back online: the next try is now. */
  online(): void {
    if (this.retry) { clearTimeout(this.retry); this.retry = null; }
    if (this.stopped || this.waiting) return;
    if (this.ready) void this.flush(); else void this.pull();
  }

  private slotsOf(roster: any): (Record<string, any> | null)[] {
    const saved = Array.isArray(roster?.slots) ? roster.slots : [];
    return Array.from({ length: SLOTS }, (_, i) => (saved[i] && typeof saved[i] === "object" && !Array.isArray(saved[i]) ? saved[i] : null));
  }
  private objOf(v: any): Record<string, any> | null { return v && typeof v === "object" && !Array.isArray(v) && Object.keys(v).length ? v : null; }
}

// ---- the browser's own sync: starts itself where a token is stored ----

let running: VaultSync | null = null;
/** The browser's sync, or null (signed out, or not in a browser). */
export const vaultSync = (): VaultSync | null => running;

/** Starts keeping the roster on the account when a sign-in token is stored; safe to call again. Needs the game data (a merge reads characters). */
export function startVaultSync(opts: Partial<SyncOptions> = {}): VaultSync | null {
  if (running || typeof window === "undefined") return running;
  const token = store()?.getItem(TOKEN_KEY);
  if (!token) return null;
  const url = new URLSearchParams(location.search).get("kf_server") ?? DEFAULT_URL;
  running = new VaultSync({ url, token, chooser: browserChooser, onReplaced: reloadPage, ...opts });
  void running.pull();
  document.addEventListener("visibilitychange", () => { if (document.visibilityState === "hidden") void running?.flush(); });
  window.addEventListener("online", () => running?.online());
  return running;
}

/** Stops the browser's sync (signing out): no more retries with a dead token; a later sign-in can start it again. */
export function stopVaultSync(): void {
  running?.stop();
  running = null;
}

/** A page that had read the save before the server's copy came in reads it again (once, not in a loop). Pages that watch `onChange` redraw instead. */
function reloadPage(): void {
  if (running?.redraws) return;
  try {
    const last = Number(sessionStorage.getItem("kf.next.vault.reload") ?? 0);
    if (Date.now() - last < 30000) return;
    sessionStorage.setItem("kf.next.vault.reload", String(Date.now()));
  } catch { return; }
  location.reload();
}

/** The choice screen: per conflicting character (and the chest), keep this device's or the account's copy. */
function browserChooser(plan: any): Promise<Choices> {
  return new Promise((resolve) => {
    const choices: Choices = {};
    const wrap = document.createElement("div");
    Object.assign(wrap.style, { position: "fixed", inset: "0", zIndex: "1000", background: "#000c", display: "grid", placeItems: "center", font: "16px Inter,system-ui,sans-serif", color: "#ecdfc4" });
    const box = document.createElement("div");
    Object.assign(box.style, { background: "#1a1520", border: "2px solid #8c6a2c", borderRadius: "8px", padding: "18px 22px", maxWidth: "min(640px,94vw)", maxHeight: "90vh", overflow: "auto" });
    box.innerHTML = '<h2 style="margin:0 0 6px;font:600 20px Cinzel,serif;color:#e8b84a">Your device and your account differ</h2><p style="margin:0 0 12px;opacity:.75">Pick the copy to keep for each character.</p>';
    const btns: HTMLButtonElement[] = [];
    const row = (key: string, label: string, device: string, account: string, newer: string) => {
      const r = document.createElement("div");
      r.style.cssText = "margin:10px 0;padding-top:8px;border-top:1px solid #463e52";
      r.innerHTML = `<b style="font-family:Cinzel,serif">${label}</b>`;
      choices[key] = newer as Side;
      const mk = (side: Side, text: string) => {
        const b = document.createElement("button");
        b.type = "button"; b.dataset.f = `vault-${key}-${side}`;
        b.style.cssText = "display:block;width:100%;margin:6px 0 0;padding:9px 12px;text-align:left;background:#29232e;color:inherit;border:2px solid #1a1418;border-radius:6px;cursor:pointer;font:inherit";
        const paint = () => { b.style.borderColor = choices[key] === side ? "#e8b84a" : "#1a1418"; b.style.background = choices[key] === side ? "#3a3040" : "#29232e"; };
        b.textContent = text; paint();
        b.onclick = () => { choices[key] = side; btns.forEach((x) => x.dispatchEvent(new Event("paint"))); };
        b.addEventListener("paint", paint);
        btns.push(b); r.append(b);
      };
      mk("device", `This device: ${device}${newer === "device" ? " (newer)" : ""}`);
      mk("account", `The account: ${account}${newer === "account" ? " (newer)" : ""}`);
      box.append(r);
    };
    for (const slot of plan.get("slots")) {
      if (slot.get("kind") !== "conflict") continue;
      const d = slot.get("device"), a = slot.get("account");
      row(String(slot.get("slot")), `Slot ${Number(slot.get("slot")) + 1}`, `${VaultMerge.describe(d)}, ${VaultMerge.when(d)}`, `${VaultMerge.describe(a)}, ${VaultMerge.when(a)}`, String(slot.get("newer")));
    }
    const chest = plan.get("chest");
    if (chest.get("kind") === "conflict") row("chest", "Chest", VaultMerge.describe_chest(chest.get("device")), VaultMerge.describe_chest(chest.get("account")), String(chest.get("newer")));
    const ok = document.createElement("button");
    ok.type = "button"; ok.dataset.f = "vault-done"; ok.textContent = "Keep these";
    ok.style.cssText = "margin-top:14px;width:100%;padding:12px;background:#8c6a2c;color:#fff;border:2px solid #1a1418;border-radius:6px;cursor:pointer;font:600 18px Cinzel,serif";
    // The menus behind the card are set aside while it is open: a pad's d-pad moves the focus of the menu under it (the shared menu navigation), never this card's buttons.
    const behind = Array.from(document.body.children).filter((e) => e !== wrap && !e.hasAttribute("inert")) as HTMLElement[];
    for (const e of behind) e.setAttribute("inert", "");
    let raf = 0;
    const done = () => { cancelAnimationFrame(raf); removeEventListener("keydown", keys, true); for (const e of behind) e.removeAttribute("inert"); wrap.remove(); };
    ok.onclick = () => { done(); resolve(choices); };
    btns.push(ok); box.append(ok); wrap.append(box); document.body.append(wrap);
    // Arrows (or a pad's d-pad, which the browser maps to the same keys on most layouts) step through the choices; Enter picks.
    const keys = (e: KeyboardEvent) => {
      const i = btns.indexOf(document.activeElement as HTMLButtonElement);
      const k = e.key.length === 1 ? e.key.toLowerCase() : e.key; // Caps Lock or Shift makes "A" of "a"
      const step = ["ArrowDown", "ArrowRight", "s", "d"].includes(k) ? 1 : ["ArrowUp", "ArrowLeft", "w", "a"].includes(k) ? -1 : 0;
      if (step) { e.preventDefault(); e.stopPropagation(); btns[(i + step + btns.length) % btns.length].focus(); }
    };
    addEventListener("keydown", keys, true);
    btns[0].focus();
    // The pad: the d-pad or the left stick steps through the choices (once a push, not every frame), A picks.
    const held = { dir: 0, a: false };
    const pad = () => {
      raf = requestAnimationFrame(pad);
      const p = firstPad();
      if (!p) return;
      const ay = p.axes[1] ?? 0, ax = p.axes[0] ?? 0;
      const dir = p.buttons[13]?.pressed || p.buttons[15]?.pressed || ay > 0.6 || ax > 0.6 ? 1 : p.buttons[12]?.pressed || p.buttons[14]?.pressed || ay < -0.6 || ax < -0.6 ? -1 : 0;
      if (dir !== 0 && held.dir === 0) { const i = btns.indexOf(document.activeElement as HTMLButtonElement); btns[(i + dir + btns.length) % btns.length].focus(); }
      held.dir = dir;
      // A is the menu navigation's click on the focused choice where that is running; on a page without it this is the only one (a second click on the same choice changes nothing).
      const a = !!p.buttons[0]?.pressed;
      if (a && !held.a) (document.activeElement as HTMLElement | null)?.click?.();
      held.a = a;
    };
    raf = requestAnimationFrame(pad);
  });
}
