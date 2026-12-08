// Skill staging (skill_staging.gd, super_stages.gd, impact_fx.gd draw_gather / draw_releases, stages/*): what a Skill draws on the world while it is
// cast. One run per caster follows the snapshot's `runs`: a before (the cast mark on the floor, the aura, a Super's gather ring), a peak (the
// stage: the whole look of the Skill) and an after (what is left once it is done), then the Super's release, the sky wash of a big Super and the
// aftermath decal on the floor.
//
// The Godot game has ~120 stage scripts (stages/group_*.gd: look -> file, Skill -> look). Here every Skill that has a stage keeps its look name
// (`stage_map.json`, written by tools/export_stage_map.py); a look is drawn by the PAINTER of its kind (`kindOf`: found by the look's words, else
// its group's base kind), in the colors and size of the Skill (element or archetype accent, rung, reach), with its group's flourish (might: rocks
// and dust, arcane: runes, hunt: feathers and arrows, faith: light rays, wild: leaves). The five core stages (hourglass, constellation, tempest,
// quarry, new_moon) have a painter of their own. View only: nothing here touches the sim.
import { ownStage } from "./stage_looks";
import { Graphics } from "pixi.js";
import { STYLE, Y_SCALE } from "./style";
import { ARCHETYPE_ACCENTS, elementColors } from "./palette";
import { TAU, arcRing, arcScreen, bolt, chip, clamp, crackStar, facet, flame, floorCrack, floorWash, ground, hash, inked, lerp, lighten, mix, rock, rune, spike, star4, wedge } from "./gfx";
import type { ImpactLook } from "./impact_look";
import type { SkillRunView } from "./contract";
import stageMap from "./stage_map.json";

export type Group = "core" | "might" | "arcane" | "hunt" | "faith" | "wild";
export type Kind = "nova" | "spin" | "charge" | "crater" | "fissure" | "rain" | "beam" | "orbit" | "aura" | "slash" | "pillar" | "volley" | "grab" | "vortex"
  | "hourglass" | "constellation" | "tempest" | "quarry" | "new_moon";

const SKILL_LOOK = stageMap.skills as Record<string, string>;
const LOOK_GROUP = stageMap.groups as Record<string, Group>;

/** The painters' own looks (the five core stages), then the words of a look name and the base kind of each group. */
const OWN: Record<string, Kind> = { hourglass: "hourglass", constellation: "constellation", tempest: "tempest", quarry: "quarry", new_moon: "new_moon" };
const WORDS: [RegExp, Kind][] = [
  [/clock/, "hourglass"], [/eclipse/, "new_moon"],
  [/charge|rush|dash|march|blink|step|lunge/, "charge"],
  [/maelstrom|spin|wheel/, "spin"], [/vortex|blackhole/, "vortex"],
  [/meteor|skyfall|rain|rockfall|heavens|weather|thunder|descend|blaze|fire/, "rain"],
  [/crater|slam|stomp|godhand|strike/, "crater"], [/fissure|lane|wave/, "fissure"],
  [/beam|ray|lance|aimed|shot|bolt|breath|hurl|throw|glob/, "beam"],
  [/orbit|summon|beast/, "orbit"],
  [/aura|mantle|buff|form|stance|grow|blessing|wings|ascen|divine|emblem/, "aura"],
  [/slash|crescent|execution|flurry|shadows/, "slash"],
  [/volley|salvo/, "volley"], [/grab|grapple|bind/, "grab"],
  [/pillar|grove|thorn|trap|frost|bell/, "pillar"],
  [/nova|burst|roar|ring|field|zone|sanctum|seal|litany|mirror|imperial/, "nova"],
];
const GROUP_BASE: Record<Group, Kind> = { core: "nova", might: "crater", arcane: "nova", hunt: "volley", faith: "pillar", wild: "aura" };

/** The painter kind of a stage look, and whether the look has a painter of its own (not just its kind's). */
export function kindOf(look: string): { kind: Kind; own: boolean; group: Group } {
  const group = LOOK_GROUP[look] ?? "core";
  if (OWN[look]) return { kind: OWN[look], own: true, group };
  const name = look.replace(/^(might|arcane|hunt|faith|wild)_/, "").replace(/^sp_/, "");
  for (const [re, k] of WORDS) if (re.test(name)) return { kind: k, own: false, group };
  return { kind: GROUP_BASE[group], own: false, group };
}

/** Looks of every Skill that has a stage in the old game (the Hal feature and the test count them). */
export const STAGE_LOOKS: string[] = Object.keys(LOOK_GROUP);

export interface Ctx {
  f: Graphics; a: Graphics; r: SkillRunView;
  /** The caster's feet (effect space), the focus where the Skill lands, the ground direction and the screen direction of the aim. */
  cx: number; cy: number; fx: number; fy: number; ux: number; uy: number; ang: number;
  c: [number, number]; R: number; rung: number; group: Group;
  /** 0..1 through the startup (before), the active frames (peak) and the after; `ph` names the phase. */
  b: number; p: number; q: number; ph: "before" | "peak" | "after";
  al: number; t: number; tk: number; seed: number; n: (k: number) => number; reduced: boolean;
}

interface Run {
  sr: SkillRunView; look: string; kind: Kind; group: Group; age: number; ended: number; released: boolean; placed: boolean;
  serial: number; fx: number; fy: number;
}
interface Release { x: number; y: number; rung: number; c: [number, number]; age: number; staged: boolean; cap: number }

const AFTER_SECONDS = [0, 0, 0.7, 1.0, 1.5];
const RELEASE_LIFE = 20 / 60, TELL_NEAR = 56, GATHER_REACH = 120, GATHER_END = 14, GATHER_TURN = 1.6, RISE_ROCKS = 8, RISE_HEIGHT = 56, RELEASE_REACH = 150;
const CAST_RADIUS = [0, 0, 70, 96, 124], CAST_ALPHA = [0, 0, 0.9, 0.95, 1], CAST_START = 0.55;
const SKY_IN = 8 / 60, SKY_OUT = 14 / 60, SKY_HOLD = 1.5, SKY_WASH = 0.32;
const MAX_RUNS = 8;

export class SkillStages {
  readonly floor = new Graphics();
  readonly air = new Graphics();
  reduced = false;
  /** The sky moment: its color and how far on it is (0..1); the renderer paints the wash over the dimmed world. */
  sky = { a: 0, c: [0, 0] as [number, number] };
  private skyRun: { id: number; serial: number; age: number; out: number; c: [number, number] } | null = null;
  private runs = new Map<number, Run>();
  private releases: Release[] = [];
  private clock = 0;
  /** What was staged, for the Hal feature and the tests: stage looks and painter kinds drawn, casts, gathers, releases, aftermaths. */
  made = { own: new Set<string>(), looks: new Set<string>(), kinds: new Set<Kind>(), casts: 0, releases: 0, aftermaths: 0, skyWashes: 0 };

  constructor(private look: ImpactLook) {}

  private cnt(n: number): number { return this.reduced ? Math.max(1, n >> 1) : n; }

  /** Follows this snapshot's runs and draws every one. `dt` is in seconds. */
  sync(srs: readonly SkillRunView[], dt: number): void {
    this.clock += dt;
    const seen = new Set<number>();
    for (const sr of srs) {
      seen.add(sr.id);
      let run = this.runs.get(sr.id);
      const continues = run && run.ended < 0 && (run.serial === sr.serial || (sr.look !== "" && sr.look === run.look));
      if (!continues) {
        if (run && run.ended < 0) this.end(run);
        if (this.runs.size >= MAX_RUNS) continue;
        const k = sr.look ? kindOf(sr.look) : null;
        run = { sr, look: sr.look, kind: k?.kind ?? "nova", group: k?.group ?? "core", age: 0, ended: -1, released: false, placed: false, serial: sr.serial, fx: 0, fy: 0 };
        this.runs.set(sr.id, run);
        this.made.casts++;
        if (sr.look) { this.made.looks.add(sr.look); this.made.kinds.add(run.kind); }
      }
      run!.sr = sr; run!.serial = sr.serial; run!.age += dt;
      if (!run!.released && sr.tick >= sr.startup) {
        run!.released = true;
        if (sr.isSuper) {
          this.releases.push({ x: sr.x / 100, y: (sr.y / 100) * Y_SCALE, rung: sr.rung, c: sr.colors, age: 0, staged: !!sr.look, cap: sr.area || sr.shot ? Math.max(sr.reach, TELL_NEAR) : TELL_NEAR });
          if (this.releases.length > 6) this.releases.shift();
          this.made.releases++;
        }
        if (sr.sky && !this.reduced) this.skyRun = { id: sr.id, serial: sr.serial, age: 0, out: -1, c: sr.colors };
      }
    }
    for (const [id, run] of this.runs) if (!seen.has(id) && run.ended < 0) this.end(run);
    this.stepSky(dt, srs);
    for (const rl of this.releases) rl.age += dt;
    this.releases = this.releases.filter((r) => r.age < RELEASE_LIFE);
    this.draw(dt);
  }

  /** A run ends: it starts its after, and a Skill of rung 3 and up lays its aftermath decal where it struck. */
  private end(run: Run): void {
    run.ended = 0;
    const sr = run.sr;
    if (sr.rung < 3 || this.reduced) return;
    if (sr.shot && !sr.area) return; // a projectile's aftermath is its hits' scars
    const fx = sr.area ? sr.x / 100 : sr.x / 100 + Math.cos(sr.angle) * Math.min(sr.reach, 150) * 0.6;
    const fy = sr.area ? (sr.y / 100) * Y_SCALE : (sr.y / 100) * Y_SCALE + Math.sin(sr.angle) * Math.min(sr.reach, 150) * 0.6 * Y_SCALE;
    const poison = /poison|venom/.test(sr.aid);
    this.look.addAftermath(fx, fy, poison ? "poison" : sr.element, sr.rung, sr.angle);
    this.made.aftermaths++;
  }

  private stepSky(dt: number, srs: readonly SkillRunView[]): void {
    const s = this.skyRun;
    if (!s) { this.sky.a = 0; return; }
    s.age += dt;
    if (s.out < 0) {
      const live = srs.some((r) => r.id === s.id && r.serial === s.serial);
      if (!live || s.age >= SKY_HOLD) s.out = 0;
    } else { s.out += dt; if (s.out >= SKY_OUT) { this.skyRun = null; this.sky.a = 0; return; } }
    const inn = clamp(s.age / SKY_IN, 0, 1);
    const env = s.out < 0 ? inn * inn * (3 - 2 * inn) : Math.min(inn, Math.pow(1 - clamp(s.out / SKY_OUT, 0, 1), 2));
    this.sky.a = SKY_WASH * env; this.sky.c = s.c;
    if (this.sky.a > 0.01) this.made.skyWashes++;
  }

  private draw(dt: number): void {
    const f = this.floor, a = this.air;
    f.clear(); a.clear();
    for (const [id, run] of this.runs) {
      const sr = run.sr;
      if (run.ended >= 0) {
        run.ended += dt;
        if (run.ended >= AFTER_SECONDS[clamp(sr.rung, 1, 5) - 1] || this.reduced) { this.runs.delete(id); continue; }
      }
      this.drawRun(f, a, run);
    }
    for (const rl of this.releases) this.drawRelease(f, a, rl);
  }

  private drawRun(f: Graphics, a: Graphics, run: Run): void {
    const sr = run.sr, rung = clamp(sr.rung, 1, 5), t = run.age, tk = t * 60;
    const cx = sr.x / 100, cy = (sr.y / 100) * Y_SCALE;
    const ended = run.ended >= 0;
    const life = AFTER_SECONDS[rung - 1] || 0.001;
    const q = ended ? clamp(run.ended / life, 0, 1) : 0;
    const startup = Math.max(1, sr.startup);
    const ph: Ctx["ph"] = ended ? "after" : sr.tick < sr.startup ? "before" : "peak";
    const b = clamp((sr.tick + 1) / startup, 0, 1);
    const p = ended ? 1 : clamp((sr.tick - sr.startup) / Math.max(1, sr.active), 0, 1);
    const ux = Math.cos(sr.angle), uy = Math.sin(sr.angle) * Y_SCALE;
    const al = Math.min(1, t * 9) * (ended ? 1 - q : 1);
    if (!run.placed) {
      run.placed = true;
      const lead = sr.area ? 0 : Math.min(sr.reach, 150) * 0.6;
      run.fx = cx + Math.cos(sr.angle) * lead; run.fy = cy + Math.sin(sr.angle) * lead * Y_SCALE;
    }
    const ctx: Ctx = {
      f, a, r: sr, cx, cy, fx: run.fx, fy: run.fy, ux, uy, ang: sr.angle, c: sr.colors, R: Math.max(40, sr.reach), rung, group: run.group,
      b, p, q, ph, al, t, tk, seed: (sr.serial * 7) % 97, n: (k) => this.cnt(k), reduced: this.reduced,
    };
    const own = run.look ? ownStage(sr.aid) : undefined;
    if (own) {
      own(ctx); this.made.own.add(sr.aid);
    } else if (run.look) {
      PAINTERS[run.kind](ctx);
      deco(ctx);
    } else if (!ended && (sr.isSpecial || sr.isSuper)) {
      castFloor(ctx); castAura(ctx);
      if (sr.rush && ph === "peak") rushStreak(ctx);
    }
    if (sr.isSuper && ph === "before") this.gather(f, a, ctx, run);
  }

  /** While a Super starts: facets pulled in to the chest, a ring closing on the floor, rocks rising for a big one. */
  private gather(f: Graphics, a: Graphics, c: Ctx, run: Run): void {
    const p = c.b, big = c.rung >= 5, col = c.c, pull = p * p;
    const reach = Math.min(GATHER_REACH * (big ? 1.25 : 1), run.sr.area || run.sr.shot ? Math.max(run.sr.reach, TELL_NEAR) : TELL_NEAR);
    const r = lerp(reach, GATHER_END, pull), n = this.cnt(big ? 20 : 14);
    floorWash(f, c.cx, c.cy, r * 0.9, col[0], 0.25 * p);
    arcRing(f, c.cx, c.cy, r * 0.9, STYLE.ink, 0.6, 5); arcRing(f, c.cx, c.cy, r * 0.9, col[0], 0.9, 2.5);
    const chest: [number, number] = [c.cx, c.cy - 47];
    if (big) for (let k = 0, m = this.cnt(RISE_ROCKS); k < m; k++) {
      const ang = (TAU * (k + 0.5 * hash(k, 131))) / RISE_ROCKS, d = (52 + 26 * hash(k, 133)) * Math.min(reach / GATHER_REACH, 1);
      const [rx, ry] = ground(c.cx, c.cy, Math.cos(ang) * d, Math.sin(ang) * d), lift = RISE_HEIGHT * p * (0.6 + 0.6 * hash(k, 135)) + Math.sin(c.tk * 0.3 + k) * 2, rr = 4 + 3 * hash(k, 137);
      f.ellipse(rx, ry, rr, rr * Y_SCALE).fill({ color: STYLE.ink, alpha: 0.3 });
      rock(a, rx, ry - lift, rr, c.tk * 0.08 + k, col, 1, k);
    }
    for (let k = 0; k < n; k++) {
      const ang = (TAU * k) / n + GATHER_TURN * p + hash(k, 139) * 0.3, dx = Math.cos(ang), dy = Math.sin(ang) * 0.6, rk = r * (0.85 + 0.3 * hash(k, 139 + 2));
      const px = chest[0] + dx * rk, py = chest[1] + dy * rk, long = (12 + 8 * hash(k, 143)) * (1 + pull), sx = -dy * 4.5, sy = dx * 4.5;
      inked(a, [px - dx * long, py - dy * long, px + sx, py + sy, px + dx * long * 0.4, py + dy * long * 0.4, px - sx, py - sy], k % 3 === 0 ? col[1] : col[0], 0.5 + 0.5 * p, 1.5);
    }
    facet(a, chest[0], chest[1], 4 + 10 * pull, col[1], 0.35 + 0.5 * pull);
  }

  /** The release: the facets thrown back out on the first active frame, a ring on the floor, a big Super's rocks blown away. */
  private drawRelease(f: Graphics, a: Graphics, rl: Release): void {
    const t = rl.age / RELEASE_LIFE, alpha = (1 - t) * (rl.staged ? 0.5 : 1), big = rl.rung >= 5, col = rl.c;
    const ease = 1 - Math.pow(1 - t, 3), reach = Math.min(RELEASE_REACH * (big ? 1.3 : 1), rl.cap), spread = reach / RELEASE_REACH;
    arcRing(f, rl.x, rl.y, reach * ease, STYLE.ink, 0.7 * alpha, 7 * alpha + 1);
    arcRing(f, rl.x, rl.y, reach * ease, col[1], alpha, 3 * alpha + 1);
    const chest: [number, number] = [rl.x, rl.y - 47], n = this.cnt(big ? 20 : 14);
    for (let k = 0; k < n; k++) {
      const ang = (TAU * k) / n + hash(k, 151) * 0.4, dx = Math.cos(ang), dy = Math.sin(ang) * 0.6, d = GATHER_END + reach * 0.8 * ease;
      const px = chest[0] + dx * d, py = chest[1] + dy * d, long = 12 * alpha + 3, sx = -dy * 2.5, sy = dx * 2.5;
      inked(a, [px + dx * long, py + dy * long, px + sx, py + sy, px - dx * long * 0.3, py - dy * long * 0.3, px - sx, py - sy], col[k % 2], alpha, 1.5);
    }
    if (big) for (let k = 0, m = this.cnt(RISE_ROCKS); k < m; k++) {
      const ang = (TAU * (k + 0.5 * hash(k, 131))) / RISE_ROCKS, out = (52 + 26 * hash(k, 133) + 120 * ease) * Math.min(spread, 1);
      const [rx, ry] = ground(rl.x, rl.y, Math.cos(ang) * out, Math.sin(ang) * out);
      rock(a, rx, ry - RISE_HEIGHT * (0.6 + 0.6 * hash(k, 135)) * (1 - t * t), 4 + 3 * hash(k, 137), t * 8 + k, col, alpha, k);
    }
  }
}

// --- the cast mark and aura of a Skill without a stage (skill_staging.gd draw_cast_floor, draw_cast_aura) ---

function castFloor(c: Ctx): void {
  const r = c.r, rung = c.rung;
  const radius0 = CAST_RADIUS[rung - 1];
  if (radius0 <= 0 || r.startup <= 1 || c.ph !== "before") return;
  const al = CAST_ALPHA[rung - 1] * clamp(c.b * 3, 0, 1), rad = radius0 * (CAST_START + (1 - CAST_START) * c.b), g = c.f, col = c.c, seed = r.serial % 97;
  switch (r.arch) {
    case "barbarian": case "gladiator": case "crusader": {
      floorWash(g, c.cx, c.cy, rad * 0.8, STYLE.ink, 0.6 * al);
      const dust = rad * (0.6 + 0.5 * c.b);
      arcRing(g, c.cx, c.cy, dust, STYLE.ink, 0.55 * al, 9); arcRing(g, c.cx, c.cy, dust, col[0], 0.9 * al, 5); arcRing(g, c.cx, c.cy, dust, STYLE.bone, 0.6 * al, 2);
      crackStar(g, c.cx, c.cy, rad * (0.6 + 0.7 * c.b), seed, col, al, c.n(7));
      for (let n = 0; n < c.n(6); n++) { const ang = (TAU * (n + hash(n + seed, 31))) / 6, [px, py] = ground(c.cx, c.cy, Math.cos(ang) * dust, Math.sin(ang) * dust); facet(c.a, px, py - 4 * c.b, 4 + 3 * hash(n, seed), STYLE.bone, 0.7 * al); }
      break;
    }
    case "ranger": case "assassin": case "monk": {
      for (let k = 0; k < c.n(6); k++) { const ang = (TAU * k) / 6 + c.tk * 0.02, d0 = rad * (1.1 - 0.4 * c.b), d1 = rad * 0.35; const [x0, y0] = ground(c.cx, c.cy, Math.cos(ang) * d0, Math.sin(ang) * d0), [x1, y1] = ground(c.cx, c.cy, Math.cos(ang) * d1, Math.sin(ang) * d1); g.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: col[1], width: 2, alpha: 0.6 * al }); }
      arcRing(g, c.cx, c.cy, rad * 0.9, col[0], 0.8 * al, 2.5);
      arcRing(g, c.cx, c.cy, rad * 0.35, col[1], al, 1.5);
      break;
    }
    default: // wizard, scholar, cleric, druid: a glyph circle, double ring, two triangles and ticks, turning slowly
      floorWash(g, c.cx, c.cy, rad, col[0], 0.25 * al);
      arcRing(g, c.cx, c.cy, rad, STYLE.ink, 0.7 * al, 5); arcRing(g, c.cx, c.cy, rad, col[0], al, 2.5); arcRing(g, c.cx, c.cy, rad * 0.78, col[1], 0.8 * al, 1.5);
      for (let k = 0; k < 2; k++) {
        const pts: number[] = [];
        for (let n = 0; n < 4; n++) { const ang = c.tk * 0.02 + (TAU * n) / 3 + (Math.PI / 3) * k; pts.push(c.cx + Math.cos(ang) * rad * 0.74, c.cy + Math.sin(ang) * rad * 0.74 * Y_SCALE); }
        g.poly(pts, false).stroke({ color: col[1], width: 2, alpha: 0.85 * al });
      }
      for (let n = 0; n < 12; n++) { const ang = -c.tk * 0.03 + (TAU * n) / 12; g.moveTo(c.cx + Math.cos(ang) * rad * 0.82, c.cy + Math.sin(ang) * rad * 0.82 * Y_SCALE).lineTo(c.cx + Math.cos(ang) * rad * 0.94, c.cy + Math.sin(ang) * rad * 0.94 * Y_SCALE).stroke({ color: col[1], width: 2, alpha: al }); }
  }
}

function castAura(c: Ctx): void {
  const r = c.r, a = c.a, col = c.c, tk = c.tk, head = 95, scale = CAST_RADIUS[c.rung - 1] / 70;
  if (scale <= 0 || r.startup <= 1 || c.ph !== "before") return;
  const al = CAST_ALPHA[c.rung - 1] * clamp(c.b * 3, 0, 1), cx = c.cx, cy = c.cy, chestY = cy - head * 0.55;
  const rise = (k: number, per: number, s: number) => (tk / per + hash(k, s)) % 1;
  switch (r.arch) {
    case "barbarian": for (let n = 0; n < c.n(6); n++) { const u = rise(n, 20, 13); facet(a, cx + (hash(n, 15) - 0.5) * 50 * scale, cy - head * u, 3 * scale * (1 - u), STYLE.bone, 0.6 * al * (1 - u)); } break;
    case "wizard": for (let n = 0; n < c.n(6); n++) { const ang = tk * 0.12 + (TAU * n) / 6, u = (tk / 40 + n / 6) % 1; facet(a, cx + Math.cos(ang) * 26 * scale, cy + Math.sin(ang) * 8 - head * u, 3, col[1], al); } break;
    case "cleric": {
      const top = cy - head - 10;
      a.moveTo(cx, cy).lineTo(cx, top - 40 * scale).stroke({ color: col[1], width: 38 * scale, alpha: 0.3 * al });
      a.ellipse(cx, top, 21 * scale, 21 * scale * 0.35).stroke({ color: STYLE.ink, width: 8, alpha: 0.6 * al });
      a.ellipse(cx, top, 21 * scale, 21 * scale * 0.35).stroke({ color: STYLE.grace, width: 5, alpha: al });
      a.ellipse(cx, top, 21 * scale, 21 * scale * 0.35).stroke({ color: STYLE.gracePale, width: 2, alpha: al });
      break;
    }
    case "gladiator": { const face = r.angle; arcScreen(a, cx, chestY, 30 * scale, face + 2, face + 2 + 2.2 * c.b, col[0], 0.7 * al, 4); break; }
    case "crusader": { const fire = elementColors("fire"); for (let n = 0; n < c.n(7); n++) { const u = rise(n, 25, 17); facet(a, cx + (hash(n, 19) - 0.5) * 44 * scale + Math.sin(tk * 0.1 + n) * 4, cy - head * 1.2 * u, 2.5 * (1 - u * 0.5), fire[1], al * (1 - u)); } break; }
    case "druid": for (let n = 0; n < c.n(6); n++) { const u = rise(n, 45, 21); facet(a, cx + (hash(n, 23) - 0.5) * 60 * scale + Math.sin(tk * 0.05 + n) * 8, cy - head * u, 3, col[1], al * (1 - u)); } break;
    case "assassin": { const ice = elementColors("ice"); for (let n = 0; n < 4; n++) { const ang = -tk * 0.15 + (TAU * n) / 4, px = cx + Math.cos(ang) * 26 * scale, py = chestY + Math.sin(ang) * 10, dx = Math.cos(ang + Math.PI / 2) * 7, dy = Math.sin(ang + Math.PI / 2) * 7; inked(a, [px + dx, py + dy, px - dy * 0.35, py + dx * 0.35, px - dx * 0.4, py - dy * 0.4], ice[1], al, 1.2); } break; }
    case "scholar": for (let n = 0; n < 5; n++) { const ang = tk * 0.04 + (TAU * n) / 5, px = cx + Math.cos(ang) * 42 * scale, py = chestY + Math.sin(ang) * 14 - 8, w = 8; const gl = [px - w, py - w, px + w, py - w * 0.2, px - w * 0.4, py + w * 0.4, px + w * 0.6, py + w]; a.poly(gl, false).stroke({ color: STYLE.ink, width: 6, alpha: 0.7 * al }); a.poly(gl, false).stroke({ color: col[1], width: 3, alpha: al }); } break;
    case "monk": { const bl = elementColors("lightning"); for (let n = 0; n < 2; n++) { const ang = TAU * hash(Math.floor(tk / 2) + n * 5, 29), x0 = cx + Math.cos(ang) * 10, y0 = chestY + Math.sin(ang) * 10; bolt(a, x0, y0, x0 + Math.cos(ang) * 26 * scale, y0 + Math.sin(ang) * 26 * scale, bl[1], 2, al, Math.floor(tk) + n); } break; }
    default: break;
  }
}

/** A rushing Skill's streaks (skill_staging.gd `_draw_rush_streak`): lines trailing the caster along its way. */
function rushStreak(c: Ctx): void {
  const g = c.a;
  for (let k = 0; k < 5; k++) {
    const off = (k - 2) * 7, sx = c.cx - c.uy * 0 + -c.uy * off * 0.8, sy = c.cy - 25 + c.ux * off * 0.5, len = (70 + 25 * hash(k, 9)) * (1 - 0.3 * c.p);
    g.moveTo(sx, sy).lineTo(sx - c.ux * len, sy - c.uy * len).stroke({ color: STYLE.ink, width: 3, alpha: 0.5 });
    g.moveTo(sx, sy).lineTo(sx - c.ux * len, sy - c.uy * len).stroke({ color: k % 2 ? c.c[1] : c.c[0], width: 1.6, alpha: 0.9 });
  }
}

// --- the group's flourish ---

function deco(c: Ctx): void {
  if (c.ph === "before" && c.b < 0.2) return;
  const g = c.a, n = c.n(c.rung >= 5 ? 8 : 5), live = c.ph === "after" ? 1 - c.q : c.ph === "peak" ? 1 : c.b * 0.6;
  const R = Math.min(c.R, 200) * 0.7;
  for (let k = 0; k < n; k++) {
    const ang = TAU * hash(k + c.seed, 201), d = R * (0.2 + 0.8 * hash(k + c.seed, 203)), life = (c.tk / 55 + hash(k, 205)) % 1;
    const [px, py] = ground(c.fx, c.fy, Math.cos(ang) * d, Math.sin(ang) * d);
    switch (c.group) {
      case "might": chip(g, px, py - life * 28, 3 * (1 - life * 0.4), c.tk * 0.1 + k, mix(STYLE.stoneLight, c.c[0], 0.4), live * (1 - life)); break;
      case "arcane": facet(g, px, py - life * 50, 2.2 + hash(k, 207) * 1.5, c.c[1], live * (1 - life) * 0.9); break;
      case "hunt": { const dx = Math.cos(c.ang), dy = Math.sin(c.ang) * Y_SCALE; g.moveTo(px - dx * 10, py - life * 20 - dy * 10).lineTo(px + dx * 10, py - life * 20 + dy * 10).stroke({ color: c.c[1], width: 1.6, alpha: live * (1 - life) }); break; }
      case "faith": star4(g, px, py - life * 40, 5 * (1 - life), 0.15, 0, c.c[1], live * (1 - life), 0); break;
      case "wild": { const sw = Math.sin(c.tk * 0.1 + k) * 5; inked(g, [px + sw, py - life * 36, px + sw + 4, py - life * 36 + 3, px + sw, py - life * 36 + 8, px + sw - 4, py - life * 36 + 3], c.c[k % 2], live * (1 - life), 1); break; }
      default: break;
    }
  }
}

// --- the painters (one per kind) ---

const dir = (c: Ctx): [number, number] => [c.ux, c.uy];
/** A pillar of light from the sky (screen), `h` tall. */
function column(g: Graphics, x: number, y: number, w: number, h: number, c: readonly [number, number], al: number): void {
  g.moveTo(x, y).lineTo(x, y - h).stroke({ color: c[0], width: w * 1.4, alpha: 0.4 * al });
  g.moveTo(x, y).lineTo(x, y - h).stroke({ color: c[1], width: w * 0.5, alpha: al });
}

const PAINTERS: Record<Kind, (c: Ctx) => void> = {
  // a ring wave out of the caster (or the focus): imperial, litany, burst, roar, sanctum, zone, field
  nova(c) {
    const { f, a, al, R, c: col } = c, rune_ = c.group === "arcane" || c.group === "core";
    if (c.ph === "before") { const r = R * (1 - 0.7 * c.b); arcRing(f, c.fx, c.fy, r, col[0], 0.7 * c.b * al, 2.5); if (rune_) rune(f, c.fx, c.fy, R * 0.5 * c.b, col, c.b * al, c.tk); return; }
    const k = c.ph === "after" ? 1 : c.p, rr = R * (0.15 + 0.85 * Math.sqrt(k)), fade = c.ph === "after" ? al * 0.5 : al;
    floorWash(f, c.fx, c.fy, rr, col[0], 0.22 * fade);
    arcRing(f, c.fx, c.fy, rr, STYLE.ink, 0.7 * fade, 9 * (1 - k * 0.5) + 2); arcRing(f, c.fx, c.fy, rr, col[0], fade, 5 * (1 - k * 0.5) + 1); arcRing(f, c.fx, c.fy, rr * 0.92, col[1], fade, 1.5);
    if (rune_) rune(f, c.fx, c.fy, R * 0.6, col, 0.6 * fade, c.tk);
    if (c.group === "faith") for (let i = 0; i < c.n(10); i++) { const ang = (TAU * i) / 10 + c.tk * 0.01; const [x1, y1] = ground(c.fx, c.fy, Math.cos(ang) * rr, Math.sin(ang) * rr); f.moveTo(c.fx, c.fy).lineTo(x1, y1).stroke({ color: col[1], width: 2, alpha: 0.4 * fade }); }
    if (c.ph === "peak") for (let i = 0; i < c.n(8); i++) { const ang = (TAU * i) / 8 + c.seed; const [px, py] = ground(c.fx, c.fy, Math.cos(ang) * rr, Math.sin(ang) * rr); chip(a, px, py - 8 * Math.sin(k * Math.PI), 3, ang + c.tk * 0.1, col[i % 2], 1 - k * 0.6); }
  },
  // spiral arcs whirling round the caster: maelstrom, spin, wheel
  spin(c) {
    const { f, a, al, R, c: col } = c, k = c.ph === "before" ? c.b * 0.4 : c.ph === "after" ? 1 : 0.4 + c.p * 0.6;
    if (c.ph === "before") { arcRing(f, c.cx, c.cy, R * (1 - c.b * 0.6), col[0], 0.6 * c.b, 3); }
    const fade = c.ph === "after" ? al * 0.5 : al;
    floorWash(f, c.cx, c.cy, R * 0.6 * k, col[0], 0.2 * fade);
    for (let j = 0; j < 3; j++) {
      const pts: number[] = [];
      for (let i = 0; i <= 24; i++) { const u = i / 24, an = c.tk * 0.12 * (c.ph === "after" ? 0.4 : 1) + j * 2.1 + u * 1.4 * Math.PI, rr = R * (0.2 + 0.8 * u) * Math.min(1, k * 1.4); pts.push(c.cx + Math.cos(an) * rr, c.cy + Math.sin(an) * rr * Y_SCALE - 22 * (1 - u)); }
      (j ? a : a).poly(pts, false).stroke({ color: STYLE.ink, width: 6, alpha: 0.5 * fade });
      a.poly(pts, false).stroke({ color: j ? col[0] : col[1], width: 3, alpha: 0.85 * fade });
    }
    arcRing(f, c.cx, c.cy, R * Math.min(1, k * 1.4), col[0], 0.5 * fade, 2);
  },
  // a lane of speed: charge, rush, march, dash, blink
  charge(c) {
    const { f, a, al, c: col } = c, L = Math.min(c.R, 220) + 60, [ux, uy] = dir(c);
    if (c.ph === "before") {
      arcRing(f, c.cx, c.cy, 30 * (1 - c.b * 0.4) + 18, col[0], 0.7 * c.b * al, 3);
      for (let i = 0; i < c.n(5); i++) { const x = c.cx + ux * (24 + i * 14) * c.b, y = c.cy + uy * (24 + i * 14) * c.b; chip(a, x, y - 4, 3, i, col[1], 0.7 * c.b); }
      return;
    }
    const k = c.ph === "after" ? 1 : c.p, fade = c.ph === "after" ? al * 0.6 : al;
    const hx = c.ph === "peak" ? c.cx : c.fx, hy = c.ph === "peak" ? c.cy : c.fy;
    for (let i = 0; i < 6; i++) {
      const off = (i - 2.5) * 6, sx = hx - uy * off * 0.8, sy = hy - 22 + ux * off * 0.5, len = L * (0.5 + 0.5 * hash(i, 9)) * Math.min(1, 0.4 + k);
      wedge(a, sx - ux * len, sy - uy * len, sx, sy, 5 * (1 - 0.3 * (i % 3)), i % 2 ? col[0] : col[1], 0.75 * fade, 1.2);
    }
    for (let i = 0; i < c.n(7); i++) { const u = (i + 1) / 8, [px, py] = ground(hx, hy, -c.ux * L * u * 0.8 + (hash(i, 3) - 0.5) * 24, -Math.sin(c.ang) * L * u * 0.8 + (hash(i, 4) - 0.5) * 24); facet(f, px, py - 4 * (1 - u), 6 * (1 - u * 0.5), mix(STYLE.stoneLight, STYLE.bone, 0.4), 0.45 * fade * (1 - u)); }
    if (c.ph === "peak") arcRing(f, hx + ux * 10, hy + uy * 10, 26 + 30 * k, col[1], 0.7 * (1 - k), 3);
  },
  // a slam: crater, cracks, rocks thrown, a shock ring
  crater(c) {
    const { f, a, al, c: col } = c, r0 = Math.min(c.R, 160);
    if (c.ph === "before") {
      arcRing(f, c.fx, c.fy, r0 * (1 - 0.5 * c.b), col[0], 0.7 * c.b, 3); crackStar(f, c.fx, c.fy, r0 * 0.4 * c.b, c.seed, col, 0.6 * c.b, 3);
      for (let k = 0; k < c.n(6); k++) { const ang = (TAU * k) / 6 + c.seed, [px, py] = ground(c.fx, c.fy, Math.cos(ang) * r0 * 0.6, Math.sin(ang) * r0 * 0.6); rock(a, px, py - 34 * c.b * (0.6 + 0.5 * hash(k, 5)), 4 + 2 * hash(k, 6), c.tk * 0.06 + k, col, 0.9 * c.b, k); }
      return;
    }
    const k = c.ph === "after" ? 1 : c.p, fade = c.ph === "after" ? al * 0.55 : al, rr = r0 * (0.3 + 0.7 * Math.sqrt(k));
    floorWash(f, c.fx, c.fy, rr * 0.85, STYLE.ink, 0.5 * fade);
    arcRing(f, c.fx, c.fy, rr, STYLE.ink, 0.75 * fade, 8 * (1 - k * 0.5) + 2); arcRing(f, c.fx, c.fy, rr, col[0], fade, 4 * (1 - k * 0.5) + 1);
    crackStar(f, c.fx, c.fy, rr * 1.15, c.seed, col, fade, c.n(7));
    if (c.ph === "peak") for (let i = 0; i < c.n(9); i++) {
      const ang = (TAU * (i + 0.5 * hash(i, 11))) / 9, out = rr * (0.4 + 0.7 * hash(i, 12)) * k, lift = 70 * (0.5 + 0.7 * hash(i, 13)) * 4 * k * (1 - k);
      const [px, py] = ground(c.fx, c.fy, Math.cos(ang) * out, Math.sin(ang) * out);
      a.ellipse(px, py, 4, 4 * Y_SCALE).fill({ color: STYLE.ink, alpha: 0.3 * (1 - k)}); rock(a, px, py - lift, 4 + 3 * hash(i, 14), k * 9 + i, col, 1 - k * 0.5, i);
    }
  },
  // a crack running out along the aim: fissure, lane, wave
  fissure(c) {
    const { f, a, al, c: col } = c, L = Math.min(Math.max(c.R, 180), 340), k = c.ph === "before" ? 0.15 * c.b : c.ph === "after" ? 1 : 0.15 + 0.85 * c.p, fade = c.ph === "after" ? al * 0.6 : al;
    const mid: number[] = [], widths: number[] = [], n = 10;
    for (let i = 0; i <= n; i++) { const u = (i / n) * k, jag = (hash(i + c.seed, 15) - 0.5) * 26; mid.push(c.cx + c.ux * L * u - Math.sin(c.ang) * jag, c.cy + (Math.sin(c.ang) * L * u + c.ux * jag) * Y_SCALE); widths.push(6 * (1 - i / n) + 1.2); }
    floorCrack(f, mid, widths, c.seed, col, fade);
    f.poly(mid, false).stroke({ color: col[1], width: 2, alpha: 0.7 * fade * (c.ph === "peak" ? 1 - c.p * 0.7 : 0.3) });
    if (c.ph === "peak") for (let i = 0; i < c.n(8); i++) { const u = (i + 1) / 9 * k, x = c.cx + c.ux * L * u, y = c.cy + c.uy * L * u; chip(a, x + (hash(i, 7) - 0.5) * 14, y - 12 * Math.sin((c.p * 3 + i * 0.3) % 1 * Math.PI), 3, i + c.tk * 0.2, col[i % 2], 0.9); }
  },
  // things falling onto an area: meteors, rocks, arrows, light, bolts
  rain(c) {
    const { f, a, al, c: col } = c, R = Math.min(c.R, 220), n = c.n(c.rung >= 5 ? 16 : 10);
    if (c.ph === "before") { arcRing(f, c.fx, c.fy, R * (1 - 0.15 * c.b), col[0], 0.6 * c.b, 2.5); floorWash(f, c.fx, c.fy, R, col[0], 0.12 * c.b); return; }
    const k = c.ph === "after" ? 1 : c.p;
    floorWash(f, c.fx, c.fy, R, col[0], 0.14 * al);
    arcRing(f, c.fx, c.fy, R, col[0], 0.5 * al, 2);
    for (let i = 0; i < n; i++) {
      const ang = TAU * hash(i + c.seed, 17), d = R * 0.9 * Math.sqrt(hash(i + c.seed, 19)), [lx, ly] = ground(c.fx, c.fy, Math.cos(ang) * d, Math.sin(ang) * d);
      const ph = c.ph === "after" ? 2 : k * 1.8 - (i / n) * 0.8;
      if (ph < 0) continue;
      if (ph <= 1) {
        const hh = 190 * (1 - ph), x = lx + (1 - ph) * 40, y = ly - hh;
        switch (c.group) {
          case "hunt": a.moveTo(x, y).lineTo(x - 5, y - 18).stroke({ color: col[1], width: 2, alpha: al }); break;
          case "faith": column(a, lx, ly, 9 * (1 - ph * 0.5), 210 * Math.min(1, ph * 3), col, al * (1 - ph * 0.6)); break;
          case "wild": bolt(a, lx, ly - 220, lx, ly, col[1], 3, al, i + Math.floor(c.tk / 3)); break;
          case "arcane": a.circle(x, y, 7).fill({ color: col[0], alpha: 0.9 * al }); a.circle(x, y, 4).fill({ color: col[1], alpha: al }); a.moveTo(x, y).lineTo(x + 20, y - 36).stroke({ color: col[0], width: 4, alpha: 0.5 * al }); break;
          default: rock(a, x, y, 6 + hash(i, 21) * 4, c.tk * 0.2 + i, col, al, i); flame(a, x, y - 4, 10, col, 0.6 * al, i, c.t);
        }
      } else if (ph < 1.35) {
        const u = (ph - 1) / 0.35; arcRing(f, lx, ly, 6 + 24 * u, col[1], 1 - u, 3); facet(a, lx, ly - 6, 7 * (1 - u), col[1], 0.8 * (1 - u));
      }
    }
  },
  // a beam out of the hand along the aim: beam, ray, lance, bolt, breath, hurl
  beam(c) {
    const { a, al, c: col } = c, hx = c.cx + c.ux * 14, hy = c.cy - 45 + c.uy * 8, L = Math.min(Math.max(c.R, 160), 420), w = 5 + 2.2 * c.rung;
    if (c.ph === "before") {
      facet(a, hx, hy, (4 + 12 * c.b) * (1 + c.rung * 0.1), col[0], 0.5 + 0.4 * c.b); facet(a, hx, hy, 2 + 6 * c.b, col[1], 0.9);
      for (let i = 0; i < c.n(6); i++) { const ang = c.tk * 0.15 + (TAU * i) / 6, d = 36 * (1 - c.b) + 8; facet(a, hx + Math.cos(ang) * d, hy + Math.sin(ang) * d * 0.6, 2.2, col[1], 0.8 * c.b); }
      return;
    }
    const k = c.ph === "after" ? 1 : c.p, fade = c.ph === "after" ? al * 0.7 * (1 - c.q) : al * (1 - k * 0.3), len = L * Math.min(1, (c.ph === "peak" ? 0.25 + k * 3 : 1)), pulse = 1 + 0.15 * Math.sin(c.tk * 1.2);
    const ex = hx + c.ux * len, ey = hy + c.uy * len, wid = w * pulse * (c.ph === "after" ? 1 - c.q : 1);
    a.moveTo(hx, hy).lineTo(ex, ey).stroke({ color: STYLE.ink, width: wid * 2.6, alpha: 0.5 * fade, cap: "round" });
    a.moveTo(hx, hy).lineTo(ex, ey).stroke({ color: col[0], width: wid * 2, alpha: 0.75 * fade, cap: "round" });
    a.moveTo(hx, hy).lineTo(ex, ey).stroke({ color: col[1], width: wid * 0.8, alpha: fade, cap: "round" });
    facet(a, hx, hy, wid * 1.6, col[1], fade); facet(a, ex, ey, wid * 1.4, col[1], 0.8 * fade);
    c.f.moveTo(c.cx, c.cy).lineTo(c.cx + c.ux * len, c.cy + c.uy * len).stroke({ color: col[0], width: wid * 1.2, alpha: 0.2 * fade });
  },
  // orbs circling the caster: orbit, summon, beast
  orbit(c) {
    const { a, f, al, c: col } = c, n = c.n(3 + c.rung), r = Math.min(70, 36 + c.R * 0.15) * (c.ph === "before" ? c.b : c.ph === "after" ? 1 + c.q : 1);
    const fade = c.ph === "after" ? al : al * (c.ph === "before" ? c.b : 1);
    arcRing(f, c.cx, c.cy, r, col[0], 0.35 * fade, 2);
    for (let i = 0; i < n; i++) {
      const base = c.tk * 0.09 + (TAU * i) / n;
      for (let j = 5; j >= 0; j--) { const an = base - j * 0.12; facet(a, c.cx + Math.cos(an) * r, c.cy - 40 + Math.sin(an) * r * 0.55, (5 - j * 0.6) * (0.7 + c.rung * 0.08), j ? col[0] : col[1], fade * (1 - j * 0.15)); }
    }
  },
  // a column of light, a ring closing round the feet, motes rising: mantle, aura, form, buff, wings, ascension
  aura(c) {
    const { a, f, al, c: col } = c, up = c.ph === "before" ? c.b : 1, fade = c.ph === "after" ? al : al * up, r = 30 + c.rung * 6;
    floorWash(f, c.cx, c.cy, r * 1.5, col[0], 0.22 * fade);
    arcRing(f, c.cx, c.cy, r * (c.ph === "before" ? 2 - c.b : 1 + 0.05 * Math.sin(c.tk * 0.2)), STYLE.ink, 0.6 * fade, 5);
    arcRing(f, c.cx, c.cy, r * (c.ph === "before" ? 2 - c.b : 1 + 0.05 * Math.sin(c.tk * 0.2)), col[0], fade, 2.5);
    column(a, c.cx, c.cy, 18 + c.rung * 3, 120 * up + 40, col, 0.35 * fade);
    if (c.group === "faith" || /wing/.test(c.r.look)) for (const s of [-1, 1]) { const sp = 18 + 14 * up; a.poly([c.cx + s * 6, c.cy - 58, c.cx + s * (sp + 26), c.cy - 92 - 8 * Math.sin(c.tk * 0.1), c.cx + s * (sp + 40), c.cy - 56, c.cx + s * 12, c.cy - 40]).fill({ color: col[1], alpha: 0.45 * fade }).stroke({ color: col[0], width: 2, alpha: 0.8 * fade }); }
    for (let i = 0; i < c.n(10); i++) { const u = (c.tk / 50 + hash(i, 31)) % 1, an = TAU * hash(i, 33) + c.tk * 0.03; facet(a, c.cx + Math.cos(an) * r * 0.9, c.cy - 110 * u, 2.6 * (1 - u * 0.5), col[1], fade * (1 - u)); }
  },
  // wide crescents across the front: slash, crescent, execution, flurry
  slash(c) {
    const { a, f, al, c: col } = c, ang = c.ang, reach = Math.min(Math.max(c.R, 90), 180), k = c.ph === "before" ? 0 : c.ph === "after" ? 1 : c.p, fade = c.ph === "after" ? al * 0.6 : al;
    if (c.ph === "before") { arcScreen(a, c.cx, c.cy - 40, 24 + 18 * c.b, ang + 1.9, ang + 1.9 + 1.4 * c.b, col[0], 0.7 * c.b, 4); return; }
    const n = c.rung >= 4 ? 3 : 2;
    for (let s = 0; s < n; s++) {
      const sweep = 1.1 + 0.4 * Math.min(k * 5, 1), tilt = (s - (n - 1) / 2) * 0.5, rad = reach * (1 - 0.15 * s) * (0.6 + 0.4 * Math.min(1, k * 4)), ox = c.cx + c.ux * reach * 0.35, oy = c.cy - 36 + c.uy * reach * 0.35;
      const prog = clamp((k * 3 - s * 0.5) / 1, 0, 1), a0 = ang + Math.PI * 0.5 + tilt - sweep, a1 = a0 + 2 * sweep * Math.max(prog, 0.05);
      if (prog <= 0 && c.ph === "peak") continue;
      arcScreen(a, ox - c.ux * 12, oy - c.uy * 12, rad, a0, a1, STYLE.ink, 0.8 * fade, 11 - 3 * s); arcScreen(a, ox - c.ux * 12, oy - c.uy * 12, rad, a0, a1, col[s % 2], fade, 6 - 2 * s); arcScreen(a, ox - c.ux * 12, oy - c.uy * 12, rad, a0, a1, STYLE.flash, fade, 1.5);
    }
    if ((c.ph as string) !== "before") crackStar(f, c.fx, c.fy, reach * 0.55, c.seed, col, 0.5 * fade * (c.ph === "after" ? 1 : k), 3);
  },
  // spikes and pillars out of the floor: pillar, grove, thorn, frost, trap
  pillar(c) {
    const { a, f, al, c: col } = c, R = Math.min(c.R, 170), n = c.n(c.rung >= 4 ? 12 : 8);
    if (c.ph === "before") { arcRing(f, c.fx, c.fy, R * (1 - 0.2 * c.b), col[0], 0.6 * c.b, 2.5); rune(f, c.fx, c.fy, R * 0.45 * c.b, col, 0.5 * c.b, c.tk); return; }
    const k = c.ph === "after" ? 1 : c.p, rise = c.ph === "after" ? 1 - c.q : Math.min(1, k * 3), fade = c.ph === "after" ? al : 1;
    floorWash(f, c.fx, c.fy, R, col[0], 0.14 * fade);
    const base = c.group === "wild" ? mix(STYLE.stoneDark, col[0], 0.6) : c.group === "might" ? mix(STYLE.stoneLight, col[0], 0.3) : col[0];
    const list: [number, number, number][] = [];
    for (let i = 0; i < n; i++) { const ang = TAU * hash(i + c.seed, 41), d = R * Math.sqrt(hash(i + c.seed, 43)), [px, py] = ground(c.fx, c.fy, Math.cos(ang) * d, Math.sin(ang) * d); list.push([py, px, i]); }
    list.sort((p, q) => p[0] - q[0]);
    for (const [py, px, i] of list) {
      const h = (44 + 70 * hash(i, 45)) * rise * (1 + 0.1 * c.rung), w = c.group === "faith" ? 8 : 6;
      if (c.group === "faith") { column(a, px, py, w, h + 60, col, 0.6 * fade); a.ellipse(px, py, 12, 12 * Y_SCALE).stroke({ color: col[1], width: 2, alpha: 0.8 * fade }); }
      else spike(a, px, py, w, h, (hash(i, 47) - 0.5) * 8, base, col[1], fade);
    }
  },
  // a fan of streaks out of the caster: volley, salvo
  volley(c) {
    const { a, al, c: col } = c, n = c.n(c.rung >= 4 ? 14 : 9), L = Math.min(Math.max(c.R, 200), 400);
    if (c.ph === "before") { for (let i = 0; i < 5; i++) { const sp = (i - 2) * 0.22 * (1 - 0.6 * c.b); a.moveTo(c.cx, c.cy - 40).lineTo(c.cx + Math.cos(c.ang + sp) * 60 * c.b, c.cy - 40 + Math.sin(c.ang + sp) * 60 * c.b * Y_SCALE).stroke({ color: col[1], width: 1.5, alpha: 0.6 * c.b }); } return; }
    const k = c.ph === "after" ? 1 : c.p, fade = c.ph === "after" ? al * (1 - c.q) : al;
    for (let i = 0; i < n; i++) {
      const sp = ((i / (n - 1)) - 0.5) * 0.9, u = clamp(k * 1.6 - hash(i, 51) * 0.5, 0, 1), d = L * u, d0 = Math.max(0, d - 70);
      const x1 = c.cx + Math.cos(c.ang + sp) * d, y1 = c.cy - 40 + Math.sin(c.ang + sp) * d * Y_SCALE, x0 = c.cx + Math.cos(c.ang + sp) * d0, y0 = c.cy - 40 + Math.sin(c.ang + sp) * d0 * Y_SCALE;
      if (u <= 0) continue;
      a.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: STYLE.ink, width: 3.5, alpha: 0.5 * fade }); a.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: i % 2 ? col[0] : col[1], width: 2, alpha: fade });
      facet(a, x1, y1, 3, col[1], fade);
    }
  },
  // chains and vines drawn in to a point: grab, grapple, bind
  grab(c) {
    const { a, f, al, c: col } = c, k = c.ph === "before" ? c.b * 0.5 : c.ph === "after" ? 1 : 0.5 + c.p * 0.5, fade = c.ph === "after" ? al : al, n = c.n(6), R = Math.min(c.R, 130);
    arcRing(f, c.fx, c.fy, R * (1 - 0.6 * k), col[0], 0.7 * fade, 3); rune(f, c.fx, c.fy, R * 0.4 * k, col, 0.6 * fade, c.tk);
    for (let i = 0; i < n; i++) {
      const ang = (TAU * i) / n + c.seed, sx = c.fx + Math.cos(ang) * R * (1.2 - 0.9 * k), sy = c.fy + Math.sin(ang) * R * (1.2 - 0.9 * k) * Y_SCALE - 6;
      const pts: number[] = []; for (let j = 0; j <= 6; j++) { const u = j / 6; pts.push(lerp(sx, c.fx, u) + Math.sin(u * 6 + c.tk * 0.2 + i) * 4 * (c.group === "wild" ? 2 : 0.6), lerp(sy, c.fy - 10, u)); }
      a.poly(pts, false).stroke({ color: STYLE.ink, width: 4, alpha: 0.7 * fade }); a.poly(pts, false).stroke({ color: c.group === "wild" ? mix(col[0], 0x3a7a2a, 0.5) : col[1], width: 2, alpha: fade });
    }
  },
  // a pull toward a dark centre: vortex, black hole
  vortex(c) {
    const { a, f, al, c: col } = c, R = Math.min(c.R, 150), k = c.ph === "before" ? c.b * 0.5 : c.ph === "after" ? 1 - c.q : 0.5 + 0.5 * c.p, fade = al;
    floorWash(f, c.fx, c.fy, R * k, STYLE.ink, 0.5 * fade);
    for (let j = 0; j < 4; j++) { const pts: number[] = []; for (let i = 0; i <= 20; i++) { const u = i / 20, an = -c.tk * 0.1 + j * 1.6 + u * 4.2, rr = R * k * (1 - u * 0.9); pts.push(c.fx + Math.cos(an) * rr, c.fy + Math.sin(an) * rr * Y_SCALE - 20 * u); } a.poly(pts, false).stroke({ color: col[j % 2], width: 2.5, alpha: 0.7 * fade }); }
    facet(a, c.fx, c.fy - 20, 10 * k + 4, STYLE.ink, 0.95 * fade); arcScreen(a, c.fx, c.fy - 20, 12 * k + 5, 0, TAU, col[1], 0.8 * fade, 2);
  },
  // Time Warp: a ring of ticks, turning hands, sand falling
  hourglass(c) {
    const { a, f, al, c: col } = c, R = Math.min(c.R, 170) * (c.ph === "before" ? 0.4 + 0.6 * c.b : 1), fade = c.ph === "after" ? al : al;
    floorWash(f, c.fx, c.fy, R, col[0], 0.18 * fade); arcRing(f, c.fx, c.fy, R, STYLE.ink, 0.7 * fade, 6); arcRing(f, c.fx, c.fy, R, col[0], fade, 3);
    for (let i = 0; i < 12; i++) { const an = (TAU * i) / 12; const [x0, y0] = ground(c.fx, c.fy, Math.cos(an) * R * 0.86, Math.sin(an) * R * 0.86), [x1, y1] = ground(c.fx, c.fy, Math.cos(an) * R * 0.98, Math.sin(an) * R * 0.98); f.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: col[1], width: 2, alpha: fade }); }
    for (const [len, sp] of [[0.7, 0.04], [0.5, 0.01]] as const) { const an = c.tk * sp * (c.ph === "peak" ? 3 : 1) - Math.PI / 2, [x1, y1] = ground(c.fx, c.fy, Math.cos(an) * R * len, Math.sin(an) * R * len); f.moveTo(c.fx, c.fy).lineTo(x1, y1).stroke({ color: col[1], width: 3, alpha: fade }); }
    const gx = c.cx, gy = c.cy - 100;
    a.poly([gx - 14, gy - 22, gx + 14, gy - 22, gx + 2, gy, gx + 14, gy + 22, gx - 14, gy + 22, gx - 2, gy]).fill({ color: col[0], alpha: 0.3 * fade }).stroke({ color: col[1], width: 2, alpha: 0.9 * fade });
    for (let i = 0; i < c.n(6); i++) { const u = (c.tk / 30 + i / 6) % 1; facet(a, gx, gy + u * 22, 1.8, col[1], fade * (1 - u)); }
  },
  // Starfall: stars joined by lines over the area, falling to land
  constellation(c) {
    const { a, f, al, c: col } = c, R = Math.min(c.R, 200), n = c.n(9), pts: [number, number][] = [];
    for (let i = 0; i < n; i++) { const an = TAU * hash(i + 3, 61), d = R * 0.85 * Math.sqrt(hash(i + 3, 63)); pts.push([c.fx + Math.cos(an) * d, c.fy + Math.sin(an) * d * Y_SCALE]); }
    const sky = c.ph === "before" ? c.b : 1, fade = c.ph === "after" ? al : al * sky;
    floorWash(f, c.fx, c.fy, R, col[0], 0.14 * fade);
    for (let i = 0; i < n - 1; i++) a.moveTo(pts[i][0], pts[i][1] - 150 * (1 - c.b * 0.5)).lineTo(pts[i + 1][0], pts[i + 1][1] - 150 * (1 - c.b * 0.5)).stroke({ color: col[1], width: 1.2, alpha: 0.5 * fade });
    for (let i = 0; i < n; i++) {
      const fall = c.ph === "peak" ? clamp(c.p * 1.8 - (i / n) * 0.8, 0, 1) : c.ph === "after" ? 1 : 0, x = pts[i][0], y = pts[i][1] - 150 * (1 - c.b * 0.5) * (1 - fall) - 4 * (1 - fall);
      star4(a, x, y, 7 + 3 * hash(i, 5), 0.3, c.tk * 0.02 + i, col[1], fade * (fall >= 1 ? 0.4 : 1), 1.5);
      if (fall >= 1 && c.ph !== "after") arcRing(f, x, pts[i][1], 14 * (c.p * 3 % 1), col[1], 0.6, 2);
    }
  },
  // Eye of the Storm: a funnel of stacked rings with bolts at its foot
  tempest(c) {
    const { a, f, al, c: col } = c, R = Math.min(c.R, 150), k = c.ph === "before" ? c.b : 1, fade = c.ph === "after" ? al : al * (0.4 + 0.6 * k);
    floorWash(f, c.cx, c.cy, R, col[0], 0.18 * fade); arcRing(f, c.cx, c.cy, R * (c.ph === "before" ? 1.4 - 0.4 * c.b : 1), col[0], 0.7 * fade, 3);
    for (let i = 0; i < 9; i++) { const u = i / 8, rr = (14 + R * 0.55 * u) * k, y = c.cy - 8 - u * 150 * k, an = c.tk * 0.1 + i; a.ellipse(c.cx + Math.sin(an) * 4, y, rr, rr * 0.3).stroke({ color: i % 2 ? col[1] : col[0], width: 3, alpha: fade * (0.9 - u * 0.4) }); }
    if (c.ph !== "before") for (let i = 0; i < c.n(3); i++) { const an = TAU * hash(Math.floor(c.tk / 4) + i, 71), d = R * 0.8 * hash(i, 73); bolt(a, c.cx + Math.cos(an) * d * 0.4, c.cy - 170, c.cx + Math.cos(an) * d, c.cy + Math.sin(an) * d * Y_SCALE, col[1], 2.5, fade, Math.floor(c.tk / 3) + i); }
  },
  // Hunt's End: reticles tightening on the foe, arrows converging
  quarry(c) {
    const { a, f, al, c: col } = c, R = Math.min(Math.max(c.R, 60), 120), k = c.ph === "before" ? c.b : 1, fade = c.ph === "after" ? al : al;
    const rr = R * (1.3 - 0.5 * k);
    arcRing(f, c.fx, c.fy, rr, STYLE.ink, 0.7 * fade, 5); arcRing(f, c.fx, c.fy, rr, col[0], fade, 2.5); arcRing(f, c.fx, c.fy, rr * 0.5, col[1], 0.8 * fade, 1.5);
    for (let i = 0; i < 4; i++) { const an = (Math.PI * i) / 2 + 0.78, [x0, y0] = ground(c.fx, c.fy, Math.cos(an) * rr * 0.7, Math.sin(an) * rr * 0.7), [x1, y1] = ground(c.fx, c.fy, Math.cos(an) * rr * 1.25, Math.sin(an) * rr * 1.25); f.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: col[1], width: 2, alpha: fade }); }
    if (c.ph !== "before") for (let i = 0; i < c.n(7); i++) { const an = TAU * (i / 7) + 0.4, u = clamp(c.ph === "after" ? 1 : c.p * 2 - i * 0.1, 0, 1), d = 190 * (1 - u); if (u <= 0) continue; const x = c.fx + Math.cos(an) * d * 0.7, y = c.fy - 80 * (1 - u) + Math.sin(an) * d * 0.3; a.moveTo(x, y).lineTo(x - Math.cos(an) * 14, y - 12).stroke({ color: col[1], width: 2, alpha: fade }); }
  },
  // Nightfall Execution: a dark moon over the foe, a crescent rim, cuts
  new_moon(c) {
    const { a, f, al, c: col } = c, k = c.ph === "before" ? c.b : 1, fade = c.ph === "after" ? al : al * (0.3 + 0.7 * k), mx = c.fx, my = c.fy - 120 - 20 * (1 - k);
    floorWash(f, c.fx, c.fy, Math.min(c.R, 130), STYLE.ink, 0.4 * fade);
    a.circle(mx, my, 34 * (0.5 + 0.5 * k)).fill({ color: STYLE.voidColor, alpha: 0.9 * fade }); arcScreen(a, mx, my, 36 * (0.5 + 0.5 * k), -2.2, 0.4, col[1], fade, 3); arcScreen(a, mx, my, 40 * (0.5 + 0.5 * k), -2.2, 0.4, col[0], 0.5 * fade, 5);
    if (c.ph !== "before") for (let i = 0; i < 3; i++) { const u = clamp((c.ph === "after" ? 1 : c.p) * 3 - i * 0.6, 0, 1); if (u <= 0) continue; const an = -0.5 + i * 0.5; const x0 = c.fx - Math.cos(an) * 70, y0 = c.fy - 50 - Math.sin(an) * 70 * 0.5, x1 = lerp(x0, c.fx + Math.cos(an) * 70, u), y1 = lerp(y0, c.fy - 50 + Math.sin(an) * 70 * 0.5, u); a.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: STYLE.ink, width: 7, alpha: 0.7 * fade }); a.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: lighten(col[1], 0.4), width: 3, alpha: fade }); }
  },
};

export { ARCHETYPE_ACCENTS };
