// The walkable courtyard as the Online Kingdom's room (kingdom.html). When the browser holds an Online sign-in and a Kingdom, this joins the
// Kingdom's room over its own socket: my position goes out through WorldLink's presence (the same 20 Hz state the menu page sends), the
// friends in the room come back as figures with name plates, and the Gatekeeper starts a descent for everyone standing in the gate hall (the
// owner-decides netcode of online.html). Without a token, a Kingdom or a server it stays silent and the courtyard is the solo courtyard.
// scripts/game/online_courtyard.gd is the Godot original (replicas of friends, the gate that gathers a party).
import * as G from "../gd/runtime";
import { DungeonRun } from "../game/dungeon_run";
import { OnlineAccount, OnlineRoom } from "../online/client";
import { DEFAULT_URL, KINGDOM_KEY, TOKEN_KEY } from "../online/session";
import { RtcPeerLink } from "../../netcode/src/peerLink";
import { RunView } from "../online/run_view";
import { lookOf } from "../client/look";
import { CombatSim } from "../sim/combat_sim";
import type { FighterLook } from "../view/snapshot";
import { namePlate, FOOT } from "../client/sign_art";
import type { FighterView, PropView } from "../client/contract";
import type { Register } from "../client/signs_view";
import type { Save } from "../client/local_save";

/** Ms between two tries to win the room back, then the courtyard stays solo. */
const RETRY_MS = [3000, 8000, 20000, 45000];
/** How much of the way to a friend's newest position the figure walks each tick (the room sends 20 a second). */
const FOLLOW = 0.3;

interface Replica { x: number; y: number; code: string; view: { parts: FighterView["parts"]; weapon?: FighterView["weapon"]; size?: number; radius?: number }; name: string; moving: boolean; facing: number }

const store = (): Storage | null => { try { return typeof localStorage === "undefined" ? null : localStorage; } catch { return null; } };

export interface RoomOptions {
  url: string; token: string; code?: string; wsFactory?: any; direct?: boolean;
  /** The player's save: its sheet is what the friends see, and a run pays into it. */
  save: () => Save;
  /** Tests make the retry wait short. */
  retryMs?: number[];
}

/** A friend's figure, built the way the player's own is (Courtyard: the sheet's preset goes into a sim fighter and the look is read from it), so the
 *  gear and the weapon on the figure are the ones the friend's sheet wears. */
export function friendLook(sheet: any): FighterLook {
  const preset = sheet.to_preset(G.res("res://data/training_catalog.tres").presets, G.res("res://data/fighters/player.tres"));
  const sim = new CombatSim(G.res("res://data/sim_config.tres").$duplicate(), 1);
  sim.add_fighter(preset, new G.V2i(0, 0), 2);
  return lookOf(sim, 0);
}

export class CourtyardRoom {
  room: OnlineRoom | null = null;
  /** "" while it works; else why the courtyard is solo (signed_out, no_kingdom, offline). */
  problem = "";
  kingdom = "";
  /** Lines for the page to show (a refused gate, a lost room). */
  say: (text: string) => void = () => {};
  /** Where the plates' pictures are registered (the page gives the renderer's assets). */
  register: Register = null;
  /** Called when a run starts or ends, so the page can hide and restore the courtyard behind it. */
  onRun: (on: boolean) => void = () => {};
  private account: OnlineAccount;
  private replicas = new Map<number, Replica>();
  private closed = false;
  private codeSent = "";
  private watch: ReturnType<typeof setInterval> | null = null;
  private view: RunView | null = null;
  private starting = false;
  /** Tests have no screen: a run starts in the room but nothing is drawn. */
  viewless = false;
  private refused = 0;

  constructor(private opts: RoomOptions) {
    this.account = new OnlineAccount({ url: opts.url, wsFactory: opts.wsFactory });
  }

  /** The room of this browser's sign-in: null when nobody is signed in to Online here. */
  static fromBrowser(save: () => Save, search = typeof location === "undefined" ? "" : location.search): CourtyardRoom | null {
    const token = store()?.getItem(TOKEN_KEY);
    if (!token) return null;
    const q = new URLSearchParams(search);
    return new CourtyardRoom({ url: q.get("kf_server") ?? DEFAULT_URL, token, code: store()?.getItem(KINGDOM_KEY) ?? "", direct: q.get("direct") !== "0", save });
  }

  /** Finds the Kingdom (the one entered last, else the first) and enters its room. Never throws: any failure leaves the courtyard solo. */
  async start(): Promise<boolean> {
    try {
      const a = await this.account.resume(this.opts.token);
      if (!a.ok) { this.problem = String(a.error ?? "") === "offline" ? "offline" : "signed_out"; return this.retry(); }
      const list: any = await this.account.ask({ op: "kingdoms" });
      if (!list.ok) { this.problem = "offline"; return this.retry(); }
      const rows: any[] = list.kingdoms ?? [];
      const row = rows.find((k) => String(k.code) === this.opts.code) ?? rows[0];
      if (!row) { this.problem = "no_kingdom"; return false; }
      this.kingdom = String(row.code);
      return await this.enter();
    } catch { this.problem = "offline"; return this.retry(); }
  }

  private async enter(): Promise<boolean> {
    const sheet = this.opts.save().sheet;
    const room = new OnlineRoom({ url: this.opts.url, wsFactory: this.opts.wsFactory, makeLink: this.opts.direct === false ? undefined : () => new RtcPeerLink() }, sheet, 0);
    try { await room.enter(this.kingdom, this.account.token); } catch (e) {
      room.close();
      const msg = String((e as Error)?.message ?? "");
      // A refusal is final (retrying changes nothing); a lost connection is tried again.
      if (/not in that Kingdom|Sign in again/.test(msg)) return this.giveUp(msg, "signed_out");
      this.problem = "offline"; return this.retry();
    }
    if (this.closed) { room.close(); return false; }
    this.room?.close();
    this.room = room; this.problem = ""; this.refused = 0; this.codeSent = String(sheet.to_code());
    this.replicas.clear();
    room.startPump();
    if (!this.watch) this.watch = setInterval(() => this.poll(), 250);
    return true;
  }

  private attempts = 0;
  /** Stops for good (a refusal, another window took the room) and says why. */
  private giveUp(text: string, problem: string): false {
    this.problem = problem; this.attempts = Number.MAX_SAFE_INTEGER; this.say(text); return false;
  }
  private retry(): boolean {
    const waits = this.opts.retryMs ?? RETRY_MS;
    // The player's own browser keeps trying at the longest wait for ever (a phone in a tunnel, a server being replaced for minutes): the courtyard
    // stayed solo after the last of four tries (76 seconds) until the page was reloaded. A refusal (`giveUp`) and a test's own list still end it.
    const endless = this.opts.retryMs === undefined && waits.length > 0 && this.attempts !== Number.MAX_SAFE_INTEGER;
    if (this.closed || (this.attempts >= waits.length && !endless)) return false;
    const wait = waits[Math.min(this.attempts++, waits.length - 1)];
    setTimeout(() => { if (!this.closed) void this.start(); }, wait);
    return false;
  }

  /** The room's pulse (4 a second): the link's end, a refused gate, a run that started, my sheet changing. */
  private poll(): void {
    const r = this.room;
    if (!r || this.closed) return;
    // (A run's picture on screen is no reason to wait: its loop leaves by itself once this has a new room, and says "Trying to get back" until then.)
    if (r.lost()) {
      const why = (r as any).transport?.ws?.closeReason ?? "";
      if (why === "replaced" || why === "removed") {
        this.room = null; r.close(); this.replicas.clear();
        this.giveUp(why === "replaced" ? "This account entered the Kingdom from another window, so this one was closed." : "You are no longer in this Kingdom.", "signed_out");
        return;
      }
      this.room = null; r.close(); this.replicas.clear(); this.attempts = 0; this.problem = "offline"; this.say("The Kingdom's room was lost."); void this.start(); return; }
    while (this.refused < r.refusals.length) this.say(r.refusals[this.refused++]);
    if ((r.descent || r.duel) && !this.view && !this.starting && !this.viewless) void this.startRun(r);
    if (!r.descent && !r.duel) {
      const code = String(this.opts.save().sheet.to_code());
      if (code !== this.codeSent && r.link) { this.codeSent = code; r.link.update_sheet(this.opts.save().sheet); }
    }
  }

  /** In the room and not alone. */
  get connected(): boolean { return !!this.room?.link && !this.room.lost(); }
  /** Friends in the room right now. */
  friends(): number { return this.connected ? this.room!.link.remotes.$size() : 0; }
  /** A run of the room is on (the courtyard is paused behind it). */
  running(): boolean { return !!this.view || this.starting; }

  /** Once a tick while the character walks the courtyard: where I stand goes out, the friends' figures walk to where they are. */
  sync(sc: { sim: any; friends: (() => { fighters: FighterView[]; props: PropView[] }) | null }): void {
    const r = this.room;
    if (!sc.friends) sc.friends = () => this.figures();
    if (!r?.link || this.running() || this.closed) return;
    const me = sc.sim.fighters[0];
    r.link.set_position(new G.V2i(me.pos.x, me.pos.y), Math.max(0, me.facing));
    const live = new Set<number>();
    for (const id of r.link.remotes.keys()) {
      const rem = r.link.remotes.get(id);
      if (!rem?.pos || !rem.sheet) continue;
      // A friend who is down a dungeon, out in the Open World or in a Survive run is not in the courtyard: no figure of them stands at the gate.
      if (r.link.delving?.has?.(id)) continue;
      live.add(Number(id));
      let rp = this.replicas.get(Number(id));
      if (!rp || rp.code !== String(rem.code)) rp = this.replica(Number(id), rem, rp);
      const dx = rem.pos.x - rp.x, dy = rem.pos.y - rp.y;
      const far = Math.abs(dx) + Math.abs(dy) > 60000;
      rp.moving = Math.abs(dx) + Math.abs(dy) > 400;
      rp.x = far ? rem.pos.x : rp.x + Math.trunc(dx * FOLLOW);
      rp.y = far ? rem.pos.y : rp.y + Math.trunc(dy * FOLLOW);
      rp.facing = Math.max(0, Number(rem.facing));
    }
    for (const id of [...this.replicas.keys()]) if (!live.has(id)) this.replicas.delete(id);
  }

  private replica(id: number, rem: any, old?: Replica): Replica {
    const look = friendLook(rem.sheet);
    const rp: Replica = { x: old?.x ?? rem.pos.x, y: old?.y ?? rem.pos.y, code: String(rem.code), view: look, name: String(rem.sheet.name || "Friend"), moving: false, facing: 0 };
    this.replicas.set(id, rp);
    return rp;
  }

  /** The friends as figures with a name plate each, for the courtyard's snapshot. */
  figures(): { fighters: FighterView[]; props: PropView[] } {
    const fighters: FighterView[] = [], props: PropView[] = [];
    for (const [id, rp] of this.replicas) {
      fighters.push({ id: 5000 + id, x: rp.x, y: rp.y, z: 0, facing: rp.facing, faction: "ally", name: rp.name, parts: rp.view.parts, weapon: rp.view.weapon, size: rp.view.size ?? 1,
        radius: rp.view.radius ?? 14, moving: rp.moving, speed: 140, hp: 1, maxHp: 1, flags: {} });
      const plate = `sign/name_w_${rp.name}`;
      if (this.register && !this.register.has(plate)) this.register.add(plate, namePlate(rp.name, false));
      props.push({ id: 5500 + id, x: rp.x, y: rp.y + 2, texture: plate, anchor: [0.5, FOOT] });
    }
    return { fighters, props };
  }

  /** The Gatekeeper's order: the party in the gate hall goes down this floor (theme 0 to 5, floor 1 to 3) or this Depth of the Deep (theme -1). */
  descend(theme: number, floor: number): boolean {
    const r = this.room;
    if (!r?.link || this.running()) return false;
    // Friends are already down a dungeon from this gate with a free place: the Gatekeeper sends this player after them (a second dungeon cannot be started,
    // and a friend who came late or lost the connection had no way to the party from the courtyard).
    const open = this.openDungeon();
    if (open >= 0) { r.link.request_join(open); return true; }
    const sheet = this.opts.save().sheet;
    const mine = Math.max(1, Math.min(Number(DungeonRun.max_level(false)), Number(sheet.level)));
    if (theme < 0) {
      const deep = G.res("res://data/dungeons/deep_config.tres");
      r.link.request_descent(0, 1, Number(deep.monster_level(floor)), 0, false);
    } else {
      const t = DungeonRun.THEMES[theme];
      r.link.request_descent(theme, Number(t.level_of_floor(floor)), mine, 0, false);
    }
    return true;
  }

  /** The id of a dungeon party out from the gate with a place free (not the Survive, Open World or siege parties), or -1. */
  private openDungeon(): number {
    const link = this.room?.link;
    if (!link?.runs) return -1;
    let best = -1;
    for (const [id, r] of link.runs.entries()) {
      const theme = Number(r.get("theme")), free = Number(r.get("free"));
      if (free > 0 && theme >= 0 && theme < 100 && (best < 0 || Number(id) < best)) best = Number(id);
    }
    return best;
  }

  private async startRun(r: OnlineRoom): Promise<void> {
    this.starting = true;
    this.onRun(true);
    const save = () => this.opts.save();
    let v: RunView | null = null;
    try {
      const made = new RunView(r, () => save(), () => this.room);
      v = made;
      made.onExit = () => {
        made.stop(); this.view = null;
        if (this.room) { this.room.descent = null; this.room.duel = null; this.room.hook(); this.room.startPump(); this.codeSent = ""; }
        this.onRun(false);
      };
      await made.start(); this.view = made;
    } catch (e) {
      // The picture could not start: the run is left, or the next pulse would start a new view for ever.
      console.error(e);
      try { v?.stop(); } catch { /* it never got so far */ }
      try { r.leaveDescent(); } catch { /* the link is gone */ }
      r.duel = null; r.hook(); r.startPump();
      this.onRun(false);
      this.say("The game could not start on this device.");
    }
    this.starting = false;
  }

  stop(): void {
    this.closed = true;
    if (this.watch) clearInterval(this.watch);
    this.watch = null;
    this.view?.stop();
    this.room?.close();
    this.room = null;
  }
}
