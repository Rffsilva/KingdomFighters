// The Open World's life that is only seen (world_alive.gd): frogs that hop away, dragonflies, crows that scatter, rats, pigs and chickens, and the camp folk who work at their
// camp's job (a ladle, a hammer, dice, a spade, a candle, a drum, a musician's box) and run to their tent when the player comes near, coming out again once he has been gone a while.
// View only, made from the map's seed with the view's own random stream; nothing here is sim state, nothing is hit or targeted. A cap keeps the web build fast.
import type { DungeonRng } from "../sim/dungeon_rng";
import type { FighterView, PropView } from "../client/contract";
import { Pen, darken, lighten } from "./world_ops";
import { figure } from "./civilians";
import { Y_SCALE } from "../client/style";
import * as G from "../gd/runtime";

const CAP = 60, ACTIVE_PX = 1500, FLEE_PX = 500, BACK_PX = 750, BACK_TICKS = 150, CROWS_MAX = 8;
export const MUSIC_PX = 1400, MUSIC_GAIN = 1.8;
const TAU = Math.PI * 2;
type Pt = [number, number];
export interface Thing { kind: string; home: Pt; pos: Pt; state: string; t: number; seed: number; hide: Pt | null; away: number; face: number; job?: string; kid?: boolean; lag?: number; pen?: Pt; target?: Pt; from?: Pt; who?: string; prop?: string }

export class WorldLife {
  readonly things: Thing[] = [];
  private active: number[] = [];

  constructor(private map: any, private rng: DungeonRng, private col: (k: string) => number) {
    if (String(map.region.theme) === "crypt") this.critters();
    if (map.region.civilians) this.civilians();
    this.folk();
  }

  private blocked(x: number, y: number): boolean {
    for (const o of this.map.obstacles) { const r = o.get("rect"); if (x >= r.position.x - 30 && x < r.position.x + r.size.x + 30 && y >= r.position.y - 30 && y < r.position.y + r.size.y + 30) return true; }
    const m = this.map, places: any[] = [m.gate, m.mast, m.spring, m.crypt_gate, m.region_gate, m.hoard_gate];
    for (const c of m.camps) { places.push(c.get("center"), c.get("chest")); }
    return places.some((q) => Math.abs(q.x - x) < 260 && Math.abs(q.y - y) < 260);
  }
  private spot(kinds: string[], tries = 60): Pt | null {
    const h = this.map.half_px;
    for (let i = 0; i < tries; i++) {
      const x = this.rng.range_int(-h + 150, h - 150), y = this.rng.range_int(-h + 150, h - 150);
      if (kinds.includes(String(this.map.ground_at(new G.V2i(x, y)))) && !this.blocked(x, y)) return [x, y];
    }
    return null;
  }
  private add(kind: string, pos: Pt, extra: Partial<Thing> = {}): void {
    this.things.push({ kind, home: [...pos], pos: [...pos], state: "idle", t: 0, seed: this.rng.next_int() & 0xffff, hide: null, away: 0, face: 1, ...extra });
  }

  private critters(): void {
    for (let i = 0; i < 36; i++) { const p = this.spot(["water", "reeds", "mud"]); if (p) this.add("frog", p); }
    for (let i = 0; i < 22; i++) { const p = this.spot(["water", "reeds"]); if (p) this.add("fly", p); }
    let crows = 0;
    for (const o of this.map.obstacles) {
      const k = String(o.get("kind")), r = o.get("rect");
      if ((k === "wagon" || k === "crates") && crows < CROWS_MAX) { this.add("crow", [r.position.x + r.size.x / 2, r.position.y + 6]); crows++; }
    }
    for (let i = 0; i < 10; i++) { const p = this.spot(["midden", "mud", "rocks"]); if (p) this.add("rat", p); }
    for (let i = 0; i < 3; i++) { const p = this.spot(["moss"]); if (p) this.add("chicken", p); }
  }

  private tentOf(campId: number): Pt {
    for (const d of this.map.decor) if (d.get("camp") === campId && String(d.get("kind")) === "tent") return [d.get("pos").x, d.get("pos").y];
    const c = this.map.camps[campId].get("center"); return [c.x, c.y];
  }

  private civilians(): void {
    const ember = String(this.map.region.theme) === "ember_forge";
    const J = (id: number, purpose: string) => {
      const c = this.map.camps[id].get("center"), tent = this.tentOf(id), g = (dx: number, dy: number, job: string) => this.add("goblin", [c.x + dx, c.y + dy], { job, hide: tent });
      const two = (y: number, job: string, x0 = -40, dx = 80) => { for (let k = 0; k < 2; k++) g(x0 + k * dx, y, job); };
      switch (purpose) {
        case "cook": case "warband": case "stew_pit": g(60, 20, "stir"); g(-100, -20, "play"); break;
        case "gambling": for (let k = 0; k < 3; k++) g(-50 + k * 50, 50, "dice"); break;
        case "smithy": case "gallows": g(-40, 20, "hammer"); break;
        case "scale_forge": g(-40, 20, "hammer"); break;
        case "bomb_shed": g(70, 40, "fuse"); break;
        case "pig_pen": for (let k = 0; k < (ember ? 0 : 3); k++) this.add("pig", [c.x - 60 + k * 55, c.y - 10 + (k % 2) * 40], { pen: [c.x, c.y] }); g(100, 40, "sit"); break;
        case "ossuary": g(60, 20, "play"); g(-90, 30, "dig"); break;
        case "vigil": case "reliquary": case "sun_shrine": two(40, "pray"); break;
        case "charnel": g(-60, 30, "dig"); g(50, 30, "dig"); break;
        case "toll_bridge": case "blood_pit": two(50, "dice"); break;
        case "hoard_cairn": two(50, "dice"); break;
        case "quarry": g(-60, 30, "hammer"); g(50, 30, "hammer"); break;
        case "moss_farm": g(-60, 30, "dig"); g(70, 40, "sit"); break;
        case "bone_den": case "frost_cave": case "hatchery": g(-50, 30, purpose === "hatchery" ? "play" : "sit"); break;
        case "war_forge": g(-40, 20, "hammer"); g(70, 30, "fuse"); break;
        case "drum_hall": g(70, 30, "drum"); break;
        case "wolf_pen": g(100, 40, "sit"); break;
      }
    };
    this.map.camps.forEach((camp: any, id: number) => J(id, String(camp.get("purpose"))));
    const o = this.map.outpost;
    this.add("goblin", [o.x - 250, o.y + 120], { job: "hoop", hide: [o.x - 300, o.y + 60], kid: true });
    this.add("goblin", [o.x - 230, o.y + 140], { job: "hoop", hide: [o.x - 300, o.y + 60], kid: true, lag: 40 });
    this.add("goblin", [o.x + 260, o.y + 100], { job: "wash", hide: [o.x + 320, o.y + 40] });
    this.add("goblin", [o.x + 200, o.y - 200], { job: "drum", hide: [o.x + 260, o.y - 240] });
  }

  /** The Kingdom's folk who keep the outpost with the Quartermaster: a farrier at his anvil, a healer at a cot, a farmer at a hay bale. */
  private folk(): void {
    if (this.map.arena) return;
    const o = this.map.outpost;
    for (const [who, dx, dy, prop] of [["folk_farrier", -200, 110, "anvil"], ["folk_healer", -20, 165, "cot"], ["folk_farmer", 250, 160, "hay"]] as [string, number, number, string][]) this.add("folk", [o.x + dx, o.y + dy], { who, prop });
  }

  /** Moves the life near the player (px) at sim tick `tick`. Returns the speech-free state; the music heard goes to `musicHeard`. */
  update(px: number, py: number, tick: number): void {
    const near: [number, number][] = [];
    this.things.forEach((t, i) => { const d = Math.hypot(t.pos[0] - px, t.pos[1] - py); if (d < ACTIVE_PX) near.push([d, i]); });
    near.sort((a, b) => a[0] - b[0]);
    this.active = near.slice(0, CAP).map((n) => n[1]);
    for (const i of this.active) this.step(this.things[i], px, py, tick);
  }

  private step(t: Thing, px: number, py: number, tick: number): void {
    const d = Math.hypot(t.pos[0] - px, t.pos[1] - py);
    t.t++;
    const lerp = (a: Pt, b: Pt, k: number): Pt => [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k];
    switch (t.kind) {
      case "frog":
        if (t.state === "idle" && d < 220) { const l = d || 1; t.target = [t.pos[0] + ((t.pos[0] - px) / l) * 150, t.pos[1] + ((t.pos[1] - py) / l) * 150]; t.state = "hop"; t.t = 0; t.from = [...t.pos]; }
        else if (t.state === "hop") { t.pos = lerp(t.from!, t.target!, Math.min(t.t / 24, 1)); if (t.t >= 24) { t.state = "idle"; t.home = [...t.pos]; } }
        else if (t.t % 240 === t.seed % 240 && d < 600) { t.state = "croak"; t.t = 0; }
        else if (t.state === "croak" && t.t > 20) t.state = "idle";
        break;
      case "fly": { const a = tick * 0.03 + t.seed; t.pos = [t.home[0] + Math.cos(a) * 60, t.home[1] + Math.sin(a * 2) * 30]; break; }
      case "crow":
        if (t.state === "idle" && d < 320) { t.state = "fly"; t.t = 0; t.face = t.pos[0] > px ? 1 : -1; }
        else if (t.state === "fly") { t.pos = [t.pos[0] + t.face * 5, t.pos[1] - 1.2]; if (t.t > 120) { t.state = "away"; t.t = 0; } }
        else if (t.state === "away" && t.t > 700) { t.pos = [...t.home]; t.state = "idle"; }
        break;
      case "rat":
        if (t.state === "idle" && (d < 240 || t.t % 300 === t.seed % 300)) {
          let dx = Math.cos(t.seed), dy = Math.sin(t.seed);
          if (d < 240) { dx = t.pos[0] - px; dy = t.pos[1] - py; }
          const l = Math.hypot(dx, dy) || 1; t.target = [t.pos[0] + (dx / l) * 110, t.pos[1] + (dy / l) * 110]; t.from = [...t.pos]; t.state = "dart"; t.t = 0;
        } else if (t.state === "dart") { t.pos = lerp(t.from!, t.target!, Math.min(t.t / 20, 1)); if (t.t >= 20) { t.state = "idle"; t.t = 0; } }
        break;
      case "pig": { const a = tick * 0.01 + t.seed; t.pos = [t.home[0] + Math.sin(a) * 40, t.home[1] + Math.cos(a * 1.3) * 22]; t.face = Math.cos(a) > 0 ? 1 : -1; break; }
      case "chicken":
        if (t.t % 200 === t.seed % 200) t.target = [t.home[0] + ((t.seed * 7) % 121) - 60, t.home[1] + ((t.seed * 13) % 61) - 30];
        if (t.target) t.pos = lerp(t.pos, t.target, 0.02);
        break;
      case "goblin": this.stepGoblin(t, d, tick); break;
    }
  }

  private stepGoblin(t: Thing, d: number, tick: number): void {
    if (t.state === "idle") {
      if (t.job === "hoop") { const a = (tick - (t.lag ?? 0)) * 0.03; t.pos = [t.home[0] + Math.cos(a) * 90, t.home[1] + Math.sin(a) * 40]; t.face = -Math.sin(a) > 0 ? 1 : -1; }
      if (d < FLEE_PX && t.hide) { t.state = "flee"; t.t = 0; }
    } else if (t.state === "flee") {
      const dx = t.hide![0] - t.pos[0], dy = t.hide![1] - t.pos[1], l = Math.hypot(dx, dy);
      if (l < 12) { t.state = "hidden"; t.away = 0; } else { t.pos = [t.pos[0] + (dx / l) * 4.5, t.pos[1] + (dy / l) * 4.5]; t.face = dx > 0 ? 1 : -1; }
    } else if (t.state === "hidden") {
      t.away = d > BACK_PX ? t.away + 1 : 0;
      if (t.away > BACK_TICKS) t.state = "back";
    } else if (t.state === "back") {
      const dx = t.home[0] - t.pos[0], dy = t.home[1] - t.pos[1], l = Math.hypot(dx, dy);
      if (l < 8) t.state = "idle"; else t.pos = [t.pos[0] + (dx / l) * 2, t.pos[1] + (dy / l) * 2];
    }
  }

  /** How loud the nearest musician still playing is heard at the player (0 none, 1 full): SoundScore.heard times the gain. */
  musicHeard(px: number, py: number, heard: (d: number, r: number) => number): number {
    let best = 0;
    for (const t of this.things) if (t.kind === "goblin" && t.job === "play" && t.state === "idle") best = Math.max(best, heard(Math.hypot(t.pos[0] - px, t.pos[1] - py), MUSIC_PX));
    return Math.min(best * MUSIC_GAIN, 1);
  }

  /** The folk's figures (the race's body, legs and head), hidden ones left out. */
  figures(race: string, tick: number): FighterView[] {
    const out: FighterView[] = [];
    this.active.forEach((i) => {
      const t = this.things[i];
      if (t.kind !== "goblin" || t.state === "hidden") return;
      const run = t.state === "flee" || t.state === "back" || t.job === "hoop";
      const f = figure(race, 3000 + i, t.pos[0], t.pos[1], !!t.kid, t.face > 0 ? 0 : 4, run);
      f.z = Math.abs(Math.sin(tick * (run ? 0.5 : 0.07) + t.seed)) * (run ? 4 : 1);
      out.push(f);
    });
    return out;
  }

  /** What they carry and the small animals, as vectors at their feet (ids 80000 +). */
  props(tick: number): PropView[] {
    const out: PropView[] = [];
    for (const i of this.active) {
      const t = this.things[i], pen = new Pen(this.col, tick);
      if (!this.draw(pen, t, tick)) continue;
      out.push({ id: 80000 + i, x: t.pos[0] * 100, y: t.pos[1] * 100, texture: "", ops: pen.ops, shadow: t.kind === "pig", shadowR: 22, shadowH: 14 });
    }
    return out;
  }

  private draw(p: Pen, t: Thing, tick: number): boolean {
    const c = p.c, frame = tick;
    switch (t.kind) {
      case "frog": {
        const lift = t.state === "hop" ? Math.sin(Math.min(t.t / 24, 1) * Math.PI) * 22 : 0;
        p.ell(0, -6 - lift, 7, 5 + (t.state === "croak" ? 1.5 : 0), lighten(c("goblin"), 0.1));
        p.circ(-3, -11 - lift, 2, c("bone")); p.circ(3, -11 - lift, 2, c("bone")); return true;
      }
      case "fly": { const flap = Math.sin(frame * 0.9 + t.seed) * 3; p.seg([-5, -30], [5, -30], c("ink"), 2); p.seg([0, -30], [-4, -34 + flap], c("bone"), 2, 0.7); p.seg([0, -30], [4, -34 - flap], c("bone"), 2, 0.7); return true; }
      case "crow": {
        const lift = 24 + (t.state === "fly" ? t.t * 0.5 : 0), y = t.state === "idle" ? -34 : -lift;
        p.ell(0, y, 8, 6, c("ink"));
        if (t.state === "fly" || t.state === "away") { const w = Math.sin(frame * 0.5) * 8; p.poly([[-3, y], [-16, y - 6 - w], [-2, y - 3]], c("ink"), false); p.poly([[3, y], [16, y - 6 + w], [2, y - 3]], c("ink"), false); }
        else p.poly([[6, y], [12, y + 1], [6, y + 2]], c("fire"), false);
        return true;
      }
      case "rat": p.ell(0, -4, 7, 3.5, c("hide_dark")); p.seg([-7, -4], [-14, -2 + Math.sin(frame * 0.4) * 2], c("hide_dark"), 1.5); return true;
      case "chicken": p.ell(0, -9, 8, 7, c("bone")); p.poly([[7, -12], [13, -10], [7, -9]], c("fire"), false); return true;
      case "pig": {
        const f = t.face;
        p.ell(0, -14, 20, 13, 0xd99a8c); p.ell(f * 18, -16, 8, 7, 0xe0a399); p.circ(f * 24, -15, 2, p.ink); p.seg([-f * 20, -16], [-f * 26, -20], 0xcc8080, 2);
        return true;
      }
      case "goblin": return t.state !== "hidden" && this.tool(p, t, tick);
      case "folk": this.folkProp(p, t); return true;
    }
    return false;
  }

  /** The tool of a worker's job (WorldAlive._draw_goblin). */
  private tool(p: Pen, t: Thing, frame: number): boolean {
    const c = p.c, bob = Math.abs(Math.sin(frame * 0.07 + t.seed));
    switch (t.job) {
      case "stir": { const a = frame * 0.15; p.seg([8, -18], [24 + Math.cos(a) * 6, -4 + Math.sin(a) * 3], c("wood"), 3); return true; }
      case "hammer": { const sw = Math.sin(frame * 0.2) * 0.5 + 0.5; p.seg([8, -22], [22, -40 + sw * 30], c("wood"), 3); p.ell(22, -40 + sw * 30, 6, 4, c("iron")); return true; }
      case "drum": p.box(16, 0, 22, 16, 8, c("wood"), c("hide")); if (Math.trunc(frame / 12) % 3 !== 2) p.seg([8, -22], [14, -18 + (Math.trunc(frame / 12) % 2) * 5], c("bone"), 2); return true;
      case "wash": p.ell(14, -3, 14, 6, c("water")); p.seg([6, -16], [14, -4 + Math.sin(frame * 0.2) * 2], c("goblin"), 3); return true;
      case "hoop": p.arc(t.face * 22, -10, 8, 0, TAU, c("rust"), 2, 1, 10); return true;
      case "dice": if ((Math.trunc(frame / 40) + t.seed) % 4 === 0) { p.seg([8, -24], [16, -44 - bob], c("goblin"), 3); return true; } return false;
      case "dig": { const sw = Math.sin(frame * 0.12) * 0.5 + 0.5; p.seg([8, -20], [20, -2 + sw * 6], c("wood"), 3); p.ell(22, sw * 6, 6, 3, c("iron")); return true; }
      case "pray": p.seg([10, -14], [10, -22], c("bone"), 3); p.circ(10 + Math.sin(frame * 0.2 + t.seed), -26, 2.5, c("fire")); return true;
      case "fuse": if (Math.trunc(frame / 3) % 3 === 0) { p.circ(12, -8, 2.5, c("fire")); return true; } return false;
      case "play": return this.musician(p, t, frame);
    }
    return false;
  }

  /** A musician at work (only while it sits and plays): the land's instrument and the notes it sends up (the trolls sing: only notes). */
  private musician(p: Pen, t: Thing, frame: number): boolean {
    if (t.state !== "idle") return false;
    const c = p.c, sway = Math.sin(frame * 0.09 + t.seed), race = String(this.map.region.civilian_figure);
    if (race === "skeleton") { p.box(18, 0, 26, 12, 10, c("wood"), c("hide")); for (let k = 0; k < 3; k++) p.ell(9 + k * 9, -12, 3.5, 2, c("bone")); p.seg([6, -22], [18 + sway * 8, -13], c("bone"), 2); }
    else if (race !== "troll") { p.ell(12, -14, 7, 9, c("wood")); p.seg([12, -20], [20, -42], c("wood"), 3); p.seg([-2 + sway * 6, -20], [24 + sway * 6, -12], c("bone"), 2); }
    const EVERY = 40;
    for (let k = 0; k < 3; k++) {
      const age = ((((frame + t.seed * 7 + k * EVERY) % (EVERY * 3)) + EVERY * 3) % (EVERY * 3)) / (EVERY * 3);
      const x = 18 + Math.sin(age * 6 + k) * 8, y = -52 - age * 46, a = (1 - age) * 0.85;
      p.circ(x, y, 3, c("bone"), a); p.seg([x + 2.5, y], [x + 2.5, y - 9], c("bone"), 1.5, a);
    }
    return true;
  }

  private folkProp(p: Pen, t: Thing): void {
    const c = p.c;
    if (t.prop === "anvil") { p.box(30, 10, 16, 10, 12, c("wood_dark"), c("wood")); p.box(30, -2, 26, 10, 8, c("iron"), lighten(c("iron"), 0.25)); }
    else if (t.prop === "cot") { p.box(-44, 14, 54, 20, 10, c("wood_dark"), c("bone")); p.ell(-62, 0, 7, 5, lighten(c("bone"), 0.2)); }
    else if (t.prop === "hay") p.box(36, -6, 34, 20, 18, darken(c("gold"), 0.35), darken(c("gold"), 0.15));
  }
}

export { Y_SCALE };
