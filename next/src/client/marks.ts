// Marks over and under fighters, ported from scripts/game/arena_view.gd `_draw_fighter_body` and its helpers: the team ring, the
// Champion / Elite / mini-boss / boss marks on the ground, the head Health bar (a thin iron one with a pip per rank for monsters, the
// seat-colored long one with a name and role icon for players), auras, status motes, stun stars, hyperarmor, the Barrier shell,
// the hunter's mark, cast bars, tombstones and rise timers. View only: it reads `FighterView.marks`, never the sim.
import { Container, Graphics, Sprite, Text, Texture } from "pixi.js";
import type { AssetStore } from "./assets";
import type { AuraView, FighterView, PickupView } from "./contract";
import { GOLD_ICON, potionIcon } from "./icons";
import { toScreenX, toScreenY } from "./iso";
import { elementColors } from "./palette";
import { STYLE, Y_SCALE } from "./style";

const TAU = Math.PI * 2;
export const HEAD_TOP = 95; // rig: neck_height 55 + head_top_height 40, times the fighter's size
const BOSS_MARK_REACH = 1.9, BOSS_MARK_ALPHA = 0.35, BOSS_MARK_TEETH = 8, BOSS_MARK_TOOTH = 14;
const RANK_MARK_REACH = 1.75, RANK_MARK_ALPHA = 0.85, RANK_MARK_TEETH = 6, RANK_MARK_TOOTH = 10, RANK_MARK_WIDTH = 3;
const MINI_BOSS_MARK_REACH = 2.15, MINI_BOSS_MARK_TEETH = 10;
const CAST_BAR = { w: 54, h: 6, rise: 22 };
const SHELL_ALPHA_MIN = 0.08, SHELL_ALPHA_MAX = 0.24, SHELL_CENTER = 0.1, SHELL_REACH = 1.3, SHELL_MAX_CRACKS = 5;
const AURA_MOTES = 7, FORM_RAYS = 8;
/** Party seat colors (DungeonMinimap.mate_color: Mana, Stamina, Barrier, Parry). */
const SEAT_COLORS = [STYLE.mana, STYLE.stamina, STYLE.barrier, STYLE.parry];

export const darken = (c: number, a: number): number => {
  const ch = (sh: number) => Math.round(((c >> sh) & 255) * (1 - a));
  return (ch(16) << 16) | (ch(8) << 8) | ch(0);
};
export const lighten = (c: number, a: number): number => {
  const ch = (sh: number) => { const v = (c >> sh) & 255; return Math.round(v + (255 - v) * a); };
  return (ch(16) << 16) | (ch(8) << 8) | ch(0);
};

/** ArtStyle.aura_colors / type_colors: [glow, core] of an element key. */
export const auraColors = (type: string): readonly [number, number] => elementColors(type);

type Pt = [number, number];

class Pen {
  constructor(public g: Graphics, public cx: number, public cy: number, public squash = 1) {}
  at(x: number, y: number): Pt { return [this.cx + x, this.cy + y * this.squash]; }
  /** A ring (or arc) cut in straight facets, like `_arc`. */
  arc(x: number, y: number, r: number, a0: number, a1: number, color: number, alpha: number, width: number): void {
    const sides = Math.max(10, Math.min(40, r / 5));
    const n = Math.max(2, Math.ceil(Math.abs(a1 - a0) / (TAU / sides)) + 1);
    for (let k = 0; k < n; k++) {
      const a = a0 + ((a1 - a0) * k) / (n - 1);
      const [px, py] = this.at(x + Math.cos(a) * r, y + Math.sin(a) * r);
      if (k === 0) this.g.moveTo(px, py); else this.g.lineTo(px, py);
    }
    this.g.stroke({ color, alpha, width, join: "round" });
  }
  ring(x: number, y: number, r: number, color: number, alpha: number, width: number): void { this.arc(x, y, r, 0, TAU, color, alpha, width); }
  /** A soft wash on the ground: brighter toward the rim (`_floor_wash`). */
  wash(r: number, color: number, alpha: number, x = 0, y = 0): void {
    const pts: Pt[] = [];
    const sides = Math.max(10, Math.min(40, r / 5));
    for (let k = 0; k < sides; k++) { const a = (TAU * k) / sides; pts.push(this.at(x + Math.cos(a) * r, y + Math.sin(a) * r)); }
    this.g.poly(pts.flat()).fill({ color, alpha: alpha * 0.45 });
    this.arc(x, y, r * 0.88, 0, TAU, color, alpha * 0.55, Math.max(2, r * 0.22));
  }
  poly(pts: Pt[], color: number, alpha: number): void { this.g.poly(pts.flat()).fill({ color, alpha }); }
  line(pts: Pt[], color: number, alpha: number, width: number, close = false): void {
    pts.forEach(([px, py], k) => (k === 0 ? this.g.moveTo(px, py) : this.g.lineTo(px, py)));
    if (close) this.g.closePath();
    this.g.stroke({ color, alpha, width, join: "round" });
  }
  /** A small cut gem (`_facet`). */
  facet(x: number, y: number, r: number, color: number, alpha: number): void {
    if (r <= 0) return;
    const sides = Math.max(5, Math.min(9, Math.floor(r * 0.5)));
    const pts: Pt[] = [];
    for (let k = 0; k < sides; k++) { const a = 0.3 + (TAU * k) / sides; pts.push([x + Math.cos(a) * r, y + Math.sin(a) * r]); }
    this.g.poly(pts.flat()).fill({ color, alpha });
  }
}

/** Teeth of a crown around a ground ring, drawn in ground space (squashed by the iso Y scale). */
function teeth(pen: Pen, r: number, count: number, turn: number, half: number, tooth: number, color: number, alpha: number): void {
  for (let k = 0; k < count; k++) {
    const a = turn + (TAU * k) / count;
    const dx = Math.cos(a), dy = Math.sin(a), sx = -dy, sy = dx;
    const t: Pt[] = [pen.at(dx * r + sx * half, dy * r + sy * half), pen.at(dx * (r + tooth), dy * (r + tooth)), pen.at(dx * r - sx * half, dy * r - sy * half)];
    pen.poly(t, color, alpha);
    pen.line(t, STYLE.ink, 0.7, 1.5);
  }
}

export class Marks {
  /** Under the bodies (rings, ground marks, aura sigils) and over them (bars, status, stars, shells). */
  readonly under = new Graphics();
  readonly over = new Container();
  /** Potions and gold on the floor: shadows and pictures, under the fighters. */
  readonly floorItems = new Container();
  private pg = new Graphics();
  private pickSprites: Sprite[] = [];
  private g = new Graphics();
  private texts: Text[] = [];
  private sprites: Sprite[] = [];
  private tn = 0;
  private sn = 0;
  constructor(private assets: AssetStore) { this.over.addChild(this.g); this.floorItems.addChild(this.pg); }

  /** Potions and gold lying on the floor (`_draw_pickups`): thrown from where the fighter died, bobbing once they land, blinking before they vanish. */
  drawPickups(list: PickupView[]): void {
    const PICKUP_TOSS_HEIGHT = 46, POTION_ICON = 34, COIN_ICON = 26;
    this.pg.clear();
    let n = 0;
    for (const p of list) {
      if (p.hidden) continue;
      let x = toScreenX(p.x), y = toScreenY(p.y), air = 0;
      if (p.age < p.ready) {
        const t = p.age / Math.max(1, p.ready);
        x = toScreenX(p.from.x) + (x - toScreenX(p.from.x)) * t;
        y = toScreenY(p.from.y) + (y - toScreenY(p.from.y)) * t;
        air = 4 * t * (1 - t) * PICKUP_TOSS_HEIGHT;
      }
      const bob = p.age < p.ready ? 0 : Math.sin(p.age * 0.12 + p.x / 100) * 1.5;
      this.pg.ellipse(x, y, 7, 7 * Y_SCALE).fill({ color: STYLE.ink, alpha: 0.4 });
      const name = p.kind === "gold" ? GOLD_ICON : potionIcon(p.kind);
      const tex = this.assets.tex(name);
      if (tex === Texture.EMPTY) continue;
      let sp = this.pickSprites[n];
      if (!sp) { sp = new Sprite({ anchor: 0.5 }); this.pickSprites.push(sp); this.floorItems.addChild(sp); }
      n++;
      const side = p.kind === "gold" ? COIN_ICON : POTION_ICON;
      sp.visible = true; sp.texture = tex; sp.position.set(x, y - 10 - air - bob);
      sp.scale.set(side / Math.max(tex.width, tex.height));
    }
    for (; n < this.pickSprites.length; n++) this.pickSprites[n].visible = false;
  }

  private text(s: string, x: number, y: number, size: number, color: number, anchorX = 0.5): void {
    let t = this.texts[this.tn];
    if (!t) {
      t = new Text({ text: "", style: { fontFamily: "Cinzel, Georgia, serif", fontSize: 14, fill: STYLE.bone, fontWeight: "700", stroke: { color: STYLE.ink, width: 3, join: "round" } } });
      this.texts.push(t); this.over.addChild(t);
    }
    this.tn++;
    t.visible = true; t.text = s; t.anchor.set(anchorX, 1); t.position.set(x, y); t.style.fontSize = size; t.style.fill = color;
  }

  private icon(name: string, x: number, y: number, size: number, tint = 0xffffff, alpha = 1): void {
    const tex = this.assets.tex(name);
    if (tex === Texture.EMPTY) return;
    let sp = this.sprites[this.sn];
    if (!sp) { sp = new Sprite({ anchor: 0.5 }); this.sprites.push(sp); this.over.addChild(sp); }
    this.sn++;
    sp.visible = true; sp.texture = tex; sp.tint = tint; sp.alpha = alpha; sp.position.set(x, y);
    sp.scale.set(size / Math.max(tex.width, tex.height));
  }

  /** Draw everything for one frame. `tick` is the sim's tick (or time * 60). */
  draw(fighters: FighterView[], tick: number): void {
    const u = this.under, g = this.g;
    u.clear(); g.clear();
    this.tn = 0; this.sn = 0;
    for (const f of fighters) {
      const m = f.marks;
      if (!m) continue;
      if (f.flags.ko) { this.ko(f, tick); continue; }
      const fx = toScreenX(f.x), fy = toScreenY(f.y);
      this.under_(f, fx, fy, tick);
      this.over_(f, fx, fy, tick);
    }
    for (let k = this.tn; k < this.texts.length; k++) this.texts[k].visible = false;
    for (let k = this.sn; k < this.sprites.length; k++) this.sprites[k].visible = false;
  }

  private ko(f: FighterView, tick: number): void {
    const m = f.marks!;
    const fx = toScreenX(f.x), fy = toScreenY(f.y);
    if (m.tomb) this.tombstone(fx, fy, m.tomb.taken, m.tomb.total, tick);
    else if (m.bones !== undefined) this.riseTimer(fx, fy, m.bones);
  }

  private under_(f: FighterView, fx: number, fy: number, tick: number): void {
    const m = f.marks!;
    const pen = new Pen(this.under, fx, fy, Y_SCALE);
    const r = f.radius;
    if (!f.flags.ko) {
      // The team ring at the feet: an ink rim and the side's color (the shadow itself is the world's).
      const ring = r * 1.05 * 1.25;
      pen.ring(0, 0, ring, STYLE.ink, 1, 4.5);
      pen.ring(0, 0, ring, STYLE.team[f.faction === "player" || f.faction === "ally" ? 0 : STYLE.team.length - 1], 1, 2.5);
    }
    if (m.boss) this.bossMark(pen, r, tick);
    else if (m.rankRing) {
      this.rankMark(pen, r, m.rank >= 2, tick);
      if (m.miniBoss) this.miniBossMark(pen, r, tick);
    }
    if (m.buff) this.auraBack(pen, r, m.buff, tick);
  }

  private bossMark(pen: Pen, radius: number, tick: number): void {
    const r = radius * BOSS_MARK_REACH, color = STYLE.health;
    const pulse = 0.75 + 0.25 * Math.sin(tick * 0.08);
    pen.wash(r, darken(color, 0.3), BOSS_MARK_ALPHA * pulse);
    pen.ring(0, 0, r, STYLE.ink, 0.6, 5);
    pen.ring(0, 0, r, color, 0.85 * pulse, 2.5);
    teeth(pen, r, BOSS_MARK_TEETH, tick * 0.01, 7, BOSS_MARK_TOOTH, STYLE.grace, 0.9 * pulse);
  }

  private rankMark(pen: Pen, radius: number, elite: boolean, tick: number): void {
    const r = radius * RANK_MARK_REACH;
    const color = elite ? STYLE.grace : STYLE.bone; // bone for a Champion, gold for an Elite: never red
    const pulse = 0.85 + 0.15 * Math.sin(tick * 0.08);
    pen.ring(0, 0, r, STYLE.ink, 0.6, RANK_MARK_WIDTH + 3);
    pen.ring(0, 0, r, color, RANK_MARK_ALPHA * pulse, RANK_MARK_WIDTH);
    if (!elite) return;
    pen.wash(r, STYLE.graceDark, 0.18 * pulse);
    pen.ring(0, 0, r * 0.86, color, RANK_MARK_ALPHA * 0.6, 1.5);
    teeth(pen, r, RANK_MARK_TEETH, Math.PI / 2, 5, RANK_MARK_TOOTH, color, pulse);
  }

  private miniBossMark(pen: Pen, radius: number, tick: number): void {
    const r = radius * MINI_BOSS_MARK_REACH, pulse = 0.8 + 0.2 * Math.sin(tick * 0.08);
    pen.wash(r, STYLE.graceDark, 0.3 * pulse);
    pen.ring(0, 0, r, STYLE.ink, 0.6, 4.5);
    pen.ring(0, 0, r, STYLE.grace, 0.9 * pulse, 2);
    teeth(pen, r, MINI_BOSS_MARK_TEETH, -tick * 0.012, 5, RANK_MARK_TOOTH, STYLE.grace, pulse);
  }

  /** A buff's sigil on the ground: a ring of dashes turning one way, an inner ring the other, shaped by its type. */
  private auraBack(pen: Pen, radius: number, b: AuraView, tick: number): void {
    const [glow, core] = auraColors(b.type);
    const r = radius * 2, breathe = 0.5 + 0.5 * Math.sin(tick * 0.12), spin = tick * 0.03;
    pen.wash(r * 1.15, glow, 0.08 + 0.06 * breathe);
    for (let k = 0; k < 8; k++) {
      const a = spin + (TAU * k) / 8;
      pen.arc(0, 0, r, a, a + TAU / 16, STYLE.ink, 0.6, 5);
      pen.arc(0, 0, r, a, a + TAU / 16, core, 0.85, 2.5);
    }
    pen.arc(0, 0, r * 0.72, -spin * 1.5, -spin * 1.5 + TAU * 0.8, glow, 0.55, 1.5);
    if (b.type === "arcane") {
      const star: Pt[] = [];
      for (let k = 0; k < 6; k++) { const a = -spin * 2 + (TAU * ((k * 2) % 5)) / 5; star.push(pen.at(Math.cos(a) * r * 0.7, Math.sin(a) * r * 0.7)); }
      pen.line(star, glow, 0.6, 1.5);
    } else if (b.type === "blunt") {
      const wave = (tick % 45) / 45;
      pen.ring(0, 0, r * (1 + wave * 0.8), glow, 0.5 * (1 - wave), 3);
    }
  }

  private over_(f: FighterView, fx: number, fy: number, tick: number): void {
    const m = f.marks!;
    const g = this.g, pen = new Pen(g, fx, fy - f.z, Y_SCALE);
    const r = f.radius, h = HEAD_TOP * f.size;
    const flat = new Pen(g, fx, fy - f.z, 1);
    if (m.shell !== undefined) this.shell(flat, f, m.shell, tick);
    if (m.status) this.statusMotes(flat, pen, f, m.status, r, h, tick);
    if (m.stun !== undefined) {
      const [, core] = auraColors("blunt");
      for (let k = 0; k < 3; k++) { const a = tick * 0.12 + (k * TAU) / 3; flat.facet(Math.cos(a) * 16, -h - 8 + Math.sin(a) * 6, 3.5, core, 1); }
    }
    if (m.buff) this.auraFront(flat, m.buff, r, h, tick);
    if (m.hyperarmor) this.hyperarmor(flat, pen, r, h, tick);
    const topY = fy - f.z - h;
    if (m.markTicks) this.huntersMark(flat, fx, topY, m.markTicks, tick);
    if (m.taunt) this.icon("icons/menu/taunt", fx, topY - 25, 18);
    if (m.cast !== undefined) {
      const x = fx - CAST_BAR.w / 2, y = topY - CAST_BAR.rise;
      g.rect(x - 1.5, y - 1.5, CAST_BAR.w + 3, CAST_BAR.h + 3).fill({ color: STYLE.ink, alpha: 0.85 });
      g.rect(x, y, CAST_BAR.w * m.cast, CAST_BAR.h).fill(lighten(STYLE.mana, 0.2));
    }
    if (m.bar) this.healthBar(f, fx, topY);
  }

  /** The head bar: arena_view.gd `_draw_fighter_body` (monster: short, thin, iron frame, a pip per rank; player: long, seat frame, name). */
  private healthBar(f: FighterView, fx: number, topY: number): void {
    const m = f.marks!, g = this.g;
    if (m.monster) {
      const x = fx - 20, y = topY - 8, w = 40, h = 4;
      g.rect(x - 1.5, y - 1.5, w + 3, h + 3).fill(darken(STYLE.iron, 0.5));
      g.rect(x, y, w, h).fill(STYLE.ink);
      g.rect(x, y, w * m.hp01, h).fill(darken(STYLE.health, 0.15));
      if (m.stagger01 > 0) g.rect(x + w * Math.max(0, m.hp01 - m.stagger01), y, w * Math.min(m.hp01, m.stagger01), h).fill(STYLE.staggered);
      for (let k = 0; k < m.rank; k++) {
        const cx = x - 5 - 6 * k, cy = y + 2;
        g.poly([cx, cy - 3, cx + 3, cy, cx, cy + 3, cx - 3, cy]).fill(STYLE.bone);
      }
      if (m.hasBarrier) this.shieldBand(x, y - 4, w, m.barrier01);
      return;
    }
    const seat = !!m.seat;
    const rim = seat ? SEAT_COLORS[m.ring % SEAT_COLORS.length] : STYLE.gracePale;
    const x = fx - 34, y = topY - 12, w = 68, h = 8;
    g.rect(x - 2, y - 2, w + 4, h + 4).fill(rim);
    g.rect(x - 1, y - 1, w + 2, h + 2).fill(STYLE.ink);
    g.rect(x, y, w * m.hp01, h).fill(STYLE.health);
    if (m.stagger01 > 0) g.rect(x + w * Math.max(0, m.hp01 - m.stagger01), y, w * Math.min(m.hp01, m.stagger01), h).fill(STYLE.staggered);
    if (m.seat) {
      this.icon(["icons/menu/role_damage", "icons/menu/role_tank", "icons/menu/role_healer"][m.seat.role] ?? "icons/menu/role_damage", x - 11, y + 3, 14);
      this.text(m.seat.name, fx, y - 5, 14, rim);
    }
    if (m.hasBarrier) this.shieldBand(x, y - 4, w, m.barrier01);
  }

  private shieldBand(x: number, y: number, w: number, share: number): void {
    const g = this.g, sw = w * share;
    g.rect(x - 0.5, y - 0.5, sw + 1, 4).fill(STYLE.ink);
    g.rect(x, y, sw, 3).fill(STYLE.barrier);
  }

  /** The Barrier as a translucent violet shell around the body, fainter and more cracked as it is taken. */
  private shell(pen: Pen, f: FighterView, left: number, tick: number): void {
    const h = HEAD_TOP * f.size;
    const cy = -h * 0.5, rx = f.radius * SHELL_REACH * 1.25, ry = h * 0.55;
    const alpha = SHELL_ALPHA_MIN + (SHELL_ALPHA_MAX - SHELL_ALPHA_MIN) * left;
    const pts: Pt[] = [];
    for (let k = 0; k < 24; k++) { const a = (TAU * k) / 24; pts.push(pen.at(Math.cos(a) * rx, cy + Math.sin(a) * ry)); }
    pen.poly(pts, STYLE.barrier, alpha * (0.35 + SHELL_CENTER));
    pen.line(pts, lighten(STYLE.barrier, 0.25), 0.5, 2, true);
    const cracks = Math.min(SHELL_MAX_CRACKS, Math.ceil((1 - left) * SHELL_MAX_CRACKS));
    for (let k = 0; k < cracks; k++) {
      const a = TAU * (0.13 + 0.37 * k) + k * 0.7;
      const at = (s: number, da: number): Pt => pen.at(Math.cos(a + da) * rx * s, cy + Math.sin(a + da) * ry * s);
      pen.line([at(1, 0), at(0.7, 0.25), at(0.45, 0.1)], STYLE.ink, 0.55, 1.5);
    }
    void tick;
  }

  /** A status on the body: motes of its color rising, and a root ring at the feet while it cannot walk. */
  private statusMotes(flat: Pen, ground: Pen, f: FighterView, s: AuraView, r: number, h: number, tick: number): void {
    const [glow, core] = auraColors(s.type);
    for (let k = 0; k < 5; k++) {
      const phase = (tick * 0.02 + k * 0.2) % 1;
      flat.facet(Math.sin(k * 2.4 + tick * 0.05) * r * 0.9, -phase * h, 2.5, core, 0.9 * (1 - phase));
    }
    if (s.rooted) ground.ring(0, 0, r * 1.2, glow, 0.9, 3);
  }

  private auraFront(flat: Pen, b: AuraView, radius: number, h: number, tick: number): void {
    const [glow, core] = auraColors(b.type);
    const r = radius * 2;
    for (let k = 0; k < AURA_MOTES; k++) {
      const life = (tick / 50 + k / AURA_MOTES) % 1;
      const a = (TAU * k) / AURA_MOTES + tick * 0.02;
      const x = Math.cos(a) * r * 0.9, y = Math.sin(a) * r * 0.9 * Y_SCALE - life * h * 1.1;
      const alpha = Math.sin(life * Math.PI);
      if (b.type === "rage" || b.type === "fire") {
        const w = 3 + 2 * (1 - life), tipx = x - Math.sin(tick * 0.4 + k) * 2, tipy = y - 9 - 4 * (1 - life);
        flat.poly([[flat.cx + x - w, flat.cy + y], [flat.cx + tipx, flat.cy + tipy], [flat.cx + x + w, flat.cy + y], [flat.cx + x, flat.cy + y + w * 0.8]], glow, 0.7 * alpha);
        flat.facet(flat.cx + x, flat.cy + y, w * 0.45, core, alpha);
      } else {
        flat.facet(flat.cx + x, flat.cy + y, 4, glow, 0.35 * alpha);
        flat.facet(flat.cx + x, flat.cy + y, 1.8, core, alpha);
      }
    }
    if (b.form) {
      const fade = Math.max(0, Math.min(1, b.ticks / 60)), rr = radius * 1.4;
      const ground = new Pen(flat.g, flat.cx, flat.cy, Y_SCALE);
      ground.ring(0, 0, rr * 1.5, core, 0.7 * fade, 3);
      for (let k = 0; k < FORM_RAYS; k++) {
        const a = (TAU * k) / FORM_RAYS + tick * 0.015, bx = flat.cx + Math.cos(a) * rr * 1.3, by = flat.cy + Math.sin(a) * rr * 1.3 * Y_SCALE;
        const pulse = 0.6 + 0.4 * Math.sin(tick * 0.12 + k);
        flat.g.moveTo(bx, by).lineTo(bx, by - h * 0.9 * pulse).stroke({ color: core, alpha: 0.35 * fade, width: 3 });
      }
    }
    if (b.type === "lightning" && tick % 20 < 3) {
      const sx = flat.cx + Math.cos(tick * 1.7) * h * 0.45, sy = flat.cy - h * 0.5 + Math.sin(tick * 2.3) * h * 0.45;
      flat.g.moveTo(sx, sy - 14).lineTo(sx + 3, sy - 4).lineTo(sx - 2, sy).lineTo(sx, sy + 6).stroke({ color: core, width: 2 });
    }
  }

  /** Hyperarmor: a tall hexagonal shell of iron light with a hot rim and sparks. */
  private hyperarmor(flat: Pen, ground: Pen, radius: number, h: number, tick: number): void {
    const r = radius * 1.5, pulse = 0.5 + 0.5 * Math.sin(tick * 0.35);
    const shell: Pt[] = [];
    for (let k = 0; k < 6; k++) { const a = (TAU * k) / 6 + Math.PI / 6; shell.push(flat.at(Math.cos(a) * r, -h * 0.5 + Math.sin(a) * h * 0.62)); }
    flat.poly(shell, STYLE.hyperarmor, 0.1 + 0.08 * pulse);
    flat.line(shell, STYLE.ink, 0.5, 4, true);
    flat.line(shell, STYLE.hyperarmorRim, 0.55 + 0.4 * pulse, 2, true);
    for (let k = 0; k < 5; k++) {
      const life = (tick / 18 + k / 5) % 1, a = (TAU * k) / 5 + tick * 0.07;
      const [x, y] = ground.at(Math.cos(a) * r, Math.sin(a) * r);
      const yy = y - life * h;
      flat.g.moveTo(x, yy).lineTo(x + Math.cos(a) * 5, yy - 5).stroke({ color: STYLE.hyperarmorRim, alpha: Math.sin(life * Math.PI), width: 2 });
    }
  }

  /** The hunter's mark: a turning sigil over the head, blinking in its last second. */
  private huntersMark(flat: Pen, fx: number, topY: number, ticks: number, tick: number): void {
    const cx = fx, cy = topY - 22, spin = tick * 0.06, ending = ticks < 60 && Math.floor(tick / 6) % 2 === 0, r = 11;
    const circ = new Pen(flat.g, cx, cy, 1);
    circ.arc(0, 0, r, spin, spin + TAU, STYLE.ink, 0.6, 4.5);
    circ.arc(0, 0, r, spin, spin + TAU, STYLE.mark, ending ? 0.5 : 1, 2);
    for (let k = 0; k < 4; k++) {
      const a = spin + (TAU * k) / 4, dx = Math.cos(a), dy = Math.sin(a);
      flat.g.moveTo(cx + dx * (r - 4), cy + dy * (r - 4)).lineTo(cx + dx * (r + 6), cy + dy * (r + 6)).stroke({ color: STYLE.mark, alpha: 0.9, width: 2 });
    }
    circ.facet(cx, cy, 3.5, STYLE.markCore, 1);
  }

  /** A fallen player's tombstone: a stone slab with a cross that cracks with every hit a teammate lands. */
  private tombstone(fx: number, fy: number, taken: number, total: number, tick: number): void {
    const g = this.g, w = 17, h = 46;
    const stone = darken(STYLE.bone, 0.4);
    g.poly([fx - w - 5, fy, fx, fy + 7 * Y_SCALE, fx + w + 5, fy, fx, fy - 7 * Y_SCALE]).fill({ color: STYLE.ink, alpha: 0.5 });
    const out: number[] = [fx - w, fy, fx - w, fy - h + w];
    for (let k = 1; k < 8; k++) { const a = Math.PI + (Math.PI * k) / 8; out.push(fx + Math.cos(a) * w, fy - h + w + Math.sin(a) * w); }
    out.push(fx + w, fy - h + w, fx + w, fy);
    g.poly(out).fill(stone);
    g.poly(out).stroke({ color: STYLE.ink, width: 2.5, join: "round" });
    const cy = fy - h * 0.62;
    g.moveTo(fx, cy - 9).lineTo(fx, cy + 10).stroke({ color: STYLE.ink, width: 3 });
    g.moveTo(fx - 6, cy - 3).lineTo(fx + 6, cy - 3).stroke({ color: STYLE.ink, width: 3 });
    for (let k = 0; k < taken; k++) {
      const side = k % 2 === 0 ? -1 : 1, y = -h + 6 + (k * (h - 10)) / total;
      const fxp = fx + side * (w - 1), fyp = fy + y, mx = fxp - side * 7, my = fyp + 8;
      g.moveTo(fxp, fyp).lineTo(mx, my).lineTo(mx + side * 4, my + 7).stroke({ color: STYLE.ink, width: 2 });
    }
    void tick;
  }

  /** Over a pile of bones: a ring filling as the time until it gets up runs out. */
  private riseTimer(fx: number, fy: number, left: number): void {
    const pen = new Pen(this.g, fx, fy - 26, 1);
    pen.arc(0, 0, 9, 0, TAU, STYLE.ink, 0.7, 5);
    pen.arc(0, 0, 9, -Math.PI / 2, -Math.PI / 2 + TAU * (1 - left), STYLE.bone, 1, 3);
  }
}
