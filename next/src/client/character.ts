// The paper-doll painter: one CharacterView per fighter, built from the layered 2D sprites that the offline renderer baked
// (art/human/..., art/armor/..., art/weapons/...). Port of the idea of scripts/game/character_painter.gd, not a line-for-line copy:
// layers are placed by the rig (art/human/rig.tres numbers below), arms and weapons are cut-outs turned by code from an
// action's phase, the whole figure dips, leans and steps with the action's rung. Everything here is view-side.
import { Container, Graphics, Sprite, Texture } from "pixi.js";
import type { AssetStore } from "./assets";
import type { ActionView, FighterView, PartSpec, WeaponView } from "./contract";
import { DIRECTIONS, FACING_UNIT } from "./iso";
import { ART_SCALE, Y_SCALE } from "./style";
import { viewData } from "./view_data";
import { silhouette } from "./silhouette";
import { ChainState, drawChain, type ChainSpec } from "./chain";
import { drawBowString } from "./bow_string";
import { armGeometry, gripShaft, type ArmGeo } from "./arm_geometry";

/** art/human/rig.tres (numbers in game px; sprites are drawn at ART_SCALE). */
export const RIG = {
  hipHeight: 26,
  neckHeight: 55,
  shoulderHeight: 50,
  shoulderHalfWidth: 23,
  armLength: 24,
  legsDrop: 6,
  bodyDrop: 26,
  headDrop: 8,
  hairDrop: 34,
  walkFrames: 4,
  walkFrameTicks: 5,
  rungDip: [0.6, 1.0, 1.4, 2.2, 3.0],
  rungLean: [0.8, 1.0, 1.15, 1.45, 1.75],
  rungStep: [0.9, 1.0, 1.1, 1.3, 1.45],
} as const;

// Arm poses as (forward, outward, up), the Godot constants.
type Pose = readonly [number, number, number];
const GUARD: Pose = [0.6, 0.15, -0.6];
const REST: Pose = [0.1, 0.25, -1.0];
const WIND_BACK: Pose = [-0.4, 0.2, -0.6];
const EXTENDED: Pose = [1.0, 0.0, 0.05];
const BLOCK: Pose = [0.6, -0.15, 0.6];
const REELING: Pose = [-0.5, 0.4, -0.5];

const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
const lerpPose = (a: Pose, b: Pose, t: number): Pose => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
const smooth = (t: number) => t * t * (3 - 2 * t);
const clamp01 = (t: number) => (t < 0 ? 0 : t > 1 ? 1 : t);

type Anchor = "feet" | "hip" | "neck";
interface SlotRule { anchor: Anchor; drop: number; frames: boolean; headLike: boolean }
const SLOT: Record<PartSpec["slot"], SlotRule> = {
  legs: { anchor: "feet", drop: RIG.legsDrop, frames: true, headLike: false },
  pants: { anchor: "feet", drop: RIG.legsDrop, frames: true, headLike: false },
  body: { anchor: "hip", drop: RIG.bodyDrop, frames: false, headLike: false },
  chest: { anchor: "hip", drop: RIG.bodyDrop, frames: false, headLike: false },
  back: { anchor: "hip", drop: RIG.bodyDrop, frames: false, headLike: false },
  gloves: { anchor: "hip", drop: RIG.bodyDrop, frames: false, headLike: false },
  head: { anchor: "neck", drop: RIG.headDrop, frames: false, headLike: true },
  mark: { anchor: "neck", drop: RIG.headDrop, frames: false, headLike: true },
  beard: { anchor: "neck", drop: RIG.headDrop, frames: false, headLike: true },
  helm: { anchor: "neck", drop: RIG.headDrop, frames: false, headLike: true },
  hair: { anchor: "neck", drop: RIG.hairDrop, frames: false, headLike: true },
};

const stem = (pattern: string, d: string, f: number) => pattern.replace("{d}", d).replace("{f}", String(f));

/** What the painter needs to know about time, from the renderer. */
export interface PaintClock {
  /** Seconds since start; client time, not sim time. */
  time: number;
  dt: number;
}

interface LayerSprites { ink?: Sprite; base: Sprite; dyes: [string, Sprite][]; rim?: Sprite }

export class CharacterView {
  readonly root = new Container();
  private body = new Container(); // torso + head, tilts with the lean
  private legs = new Container();
  private armBack = new Container();
  private armFront = new Container();
  private weaponSprite = new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 0 } });
  private bowG = new Graphics();
  /** The own-element glow outline (0xRRGGBB, 0 none) of the fighter being placed. */
  private glowColor = 0;
  /** Dodge afterimages (rig.dodge_ghosts): a frozen copy of the body that fades. */
  private ghosts: { box: Container; age: number }[] = [];
  private ghostClock = 0;
  private chainG = new Graphics();
  private kickG = new Graphics();
  private chainHead = new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 0.5 } });
  private chainState = new ChainState();
  private chainAcc = 0;
  private offSprite = new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 0.5 } });
  private arms: { skin: Sprite; ink: Sprite; cloth: Sprite; box: Container }[] = [];
  private layers = new Map<string, LayerSprites>();
  private used = new Set<string>();
  private walkTicks = 0;
  private koT = 0;
  private hurtT = 0;
  private lastX = 0;
  private lastY = 0;
  id = -1;
  /** Foot position on screen, for depth sorting by the renderer. */
  feetY = 0;

  constructor(private assets: AssetStore) {
    this.root.addChild(this.legs, this.armBack, this.body, this.armFront);
    for (let i = 0; i < 2; i++) {
      const box = new Container();
      const mk = (): Sprite => new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 0 }, scale: ART_SCALE });
      const ink = mk(), skin = mk(), cloth = mk();
      box.addChild(ink, skin, cloth);
      (i === 0 ? this.armBack : this.armFront).addChild(box);
      this.arms.push({ skin, ink, cloth, box });
    }
    this.root.addChild(this.weaponSprite);
    this.weaponSprite.visible = false;
    this.offSprite.visible = false;
  }

  private wMul = 1;
  /** The hit flash: tint toward red for a moment. */
  hurt(): void {
    this.hurtT = 0.16;
  }

  /** Redraws this fighter from its view. `fx`, `fy` are the foot position in screen px. */
  update(v: FighterView, fx: number, fy: number, clock: PaintClock): void {
    this.id = v.id;
    if (v.motion && viewData()) { this.updateMotion(v, fx, fy, clock); return; }
    const [dir, mirror] = DIRECTIONS[v.facing & 7];
    const flip = mirror ? -1 : 1;
    const size = v.size;
    const sc = ART_SCALE * size;

    // Walk cycle: advances while moving, at the speed it walks.
    const moved = Math.abs(fx - this.lastX) + Math.abs(fy - this.lastY);
    this.lastX = fx; this.lastY = fy;
    const moving = v.moving || moved > 0.05;
    if (moving) this.walkTicks += clock.dt * 60 * Math.max(0.6, Math.min(1.6, v.speed / 140));
    else this.walkTicks = 0;
    const frame = moving ? 1 + (Math.floor(this.walkTicks / RIG.walkFrameTicks) % RIG.walkFrames) : 0;

    // The action's pose: dip, lean, step and the arms.
    const a = v.action;
    const rung = Math.max(1, Math.min(5, a?.rung ?? 1)) - 1;
    let dip = 0, lean = 0, step = 0;
    let armR: Pose = REST, armL: Pose = REST;
    let sweep = 0; // weapon arc
    if (v.flags.ko) this.koT = Math.min(1, this.koT + clock.dt * 3);
    else this.koT = Math.max(0, this.koT - clock.dt * 4);
    if (a && !v.flags.ko) {
      const k = (a.phase === "startup" ? smooth(a.phaseT) : a.phase === "active" ? 1 : 1 - smooth(a.phaseT));
      const swingy = a.kind === "swing" || a.kind === "slam" || a.kind === "thrust";
      if (swingy) {
        dip = k * 1.6 * RIG.rungDip[rung];
        if (a.phase === "startup") { armR = lerpPose(GUARD, WIND_BACK, smooth(a.phaseT)); lean = -0.05 * RIG.rungLean[rung]; }
        else if (a.phase === "active") { armR = lerpPose(WIND_BACK, EXTENDED, smooth(clamp01(a.phaseT * 1.6))); sweep = a.phaseT; step = 3 * RIG.rungStep[rung] * (1 - a.phaseT * 0.5); lean = 0.08 * RIG.rungLean[rung]; }
        else { armR = lerpPose(EXTENDED, REST, smooth(a.phaseT)); step = 1.5 * (1 - a.phaseT); lean = 0.03 * (1 - a.phaseT); }
        armL = lerpPose(REST, GUARD, k * 0.6);
      } else if (a.kind === "cast" || a.kind === "shoot") {
        armR = lerpPose(REST, EXTENDED, a.phase === "startup" ? smooth(a.phaseT) : 1);
        armL = lerpPose(REST, a.kind === "shoot" ? EXTENDED : GUARD, 0.8);
        dip = a.phase === "startup" ? a.phaseT * 2.5 : 0;
      } else if (a.kind === "block") {
        armR = BLOCK; armL = BLOCK; dip = 1;
      } else if (a.kind === "dodge") {
        lean = 0.12; dip = 2; armR = armL = WIND_BACK;
      } else if (a.kind === "hurt") {
        armR = armL = REELING; lean = -0.1;
      }
    } else if (!v.flags.ko) {
      // Idle breath and walk bob.
      const bob = moving ? Math.sin(this.walkTicks * 0.55) * 1.2 : Math.sin(clock.time * 2 + v.id) * 0.5;
      dip = bob;
      armR = moving ? lerpPose(REST, GUARD, 0.25 + 0.25 * Math.sin(this.walkTicks * 0.55)) : REST;
      armL = moving ? lerpPose(REST, GUARD, 0.25 - 0.25 * Math.sin(this.walkTicks * 0.55)) : REST;
    }
    if (v.flags.stunned) lean += Math.sin(clock.time * 40) * 0.04;
    this.hurtT = Math.max(0, this.hurtT - clock.dt);

    // Root at the feet; the whole figure steps along its facing during an attack.
    const [ux, uy] = FACING_UNIT[v.facing & 7];
    this.root.x = fx + ux * step * size;
    this.root.y = fy + uy * step * Y_SCALE * size - v.z;
    this.feetY = fy;
    // KO: topple backward around the feet.
    this.root.rotation = this.koT * (flip > 0 ? -1 : 1) * 1.45;
    const tint = this.hurtT > 0 ? 0xf2a597 : v.flags.stunned ? 0xc9c2d0 : 0xffffff;
    this.root.alpha = v.flags.invulnerable ? 0.45 : 1;
    const wm = !v.flags.ko && v.build ? v.build.width : 1;
    const squashY = (1 - dip * 0.012) * (!v.flags.ko && v.build ? v.build.height : 1);
    this.wMul = wm;

    const feetY = 0;
    const hipY = feetY - RIG.hipHeight * size * squashY;
    const neckY = feetY - RIG.neckHeight * size * squashY;
    this.body.pivot.set(0, hipY);
    this.body.position.set(0, hipY);
    this.body.rotation = lean * flip;

    // Parts: legs at the feet, torso at the hip, head at the neck; each is a stack of an outline, the plain art and the dyed layers.
    this.used.clear();
    for (const p of v.parts) {
      const rule = SLOT[p.slot];
      const host = rule.anchor === "feet" ? this.legs : this.body;
      const y = rule.anchor === "feet" ? feetY : rule.anchor === "hip" ? hipY : neckY;
      this.placeLayer(host, p, stem(p.pattern, dir, frame), rule, sc, flip, squashY, y, tint);
    }
    for (const [key, l] of this.layers) {
      const on = this.used.has(key);
      if (l.ink) l.ink.visible = on;
      if (l.rim && !on) l.rim.visible = false;
      l.base.visible = on;
      for (const [, s] of l.dyes) s.visible = on;
    }

    // Arms and the weapon. The arm art hangs straight down from the shoulder and is turned to the pose projected on the screen; an arm
    // reaching away from the camera goes behind the body, one reaching toward it in front. The right hand holds the weapon.
    const dirScreen: [number, number] = [ux, uy * Y_SCALE];
    const sideScreen: [number, number] = [-uy, ux * Y_SCALE]; // the fighter's right
    const shoulderY = feetY - RIG.shoulderHeight * size * squashY;
    for (let i = 0; i < 2; i++) {
      const side = i === 0 ? 1 : -1; // arm 0 is the right (weapon) arm
      const pose = side > 0 ? armR : armL;
      const shoulder: [number, number] = [sideScreen[0] * side * RIG.shoulderHalfWidth * size, shoulderY + sideScreen[1] * side * RIG.shoulderHalfWidth * 0.4 * size];
      const reach = project(pose, dirScreen, sideScreen, side, size);
      const arm = this.arms[i];
      const behind = reach[1] < -3;
      const layer = behind ? this.armBack : this.armFront;
      if (arm.box.parent !== layer) layer.addChild(arm.box);
      const L = Math.hypot(reach[0], reach[1]);
      arm.box.position.set(shoulder[0], shoulder[1]);
      arm.box.rotation = Math.atan2(reach[1], reach[0]) - Math.PI / 2;
      const fore = Math.max(L / (RIG.armLength * size), 0.2);
      arm.box.scale.set(ART_SCALE * size, ART_SCALE * size * fore);
      this.placeArm(arm, tint, v);
      if (side > 0) {
        if (v.weapon) {
          this.placeWeapon(v.weapon, dir, flip, sc, shoulder, reach, sweep, a, v);
          if (this.weaponSprite.parent !== layer) layer.addChildAt(this.weaponSprite, layer.getChildIndex(arm.box));
        } else this.weaponSprite.visible = false;
      }
    }
  }

  /**
   * The full body language (view/fighter_motion.ts from the rig): arms by 3D pose, torso twist and tilt, springs, knock, squash, KO fall.
   * Port of character_painter.gd's _posed_now and _draw_figure: legs at the feet, the torso at the hip turned by the twist, the head on
   * its own offset and twist, arms in front of or behind the body by their depth, a two-handed shaft gripped by both hands.
   */
  private updateMotion(v: FighterView, fx: number, fy: number, clock: PaintClock): void {
    const m = v.motion!;
    const rig = viewData()!.rig;
    const size = v.size;
    const sc = ART_SCALE * size;
    const f8 = v.facing & 7;
    const [ux, uy] = FACING_UNIT[f8];
    const dirOf = (k: number) => DIRECTIONS[((k % 8) + 8) % 8];
    const step45 = Math.PI / 4;
    const bodyF = f8 + Math.round(m.twist / step45);
    const headF = f8 + Math.round(m.headTwist / step45);
    const [legDir, legMirror] = DIRECTIONS[f8];
    const [bodyDir, bodyMirror] = dirOf(bodyF);
    const [headDir, headMirror] = dirOf(headF);

    const moved = Math.abs(fx - this.lastX) + Math.abs(fy - this.lastY);
    this.lastX = fx; this.lastY = fy;
    const moving = v.moving || moved > 0.05;
    if (moving) this.walkTicks += clock.dt * 60 * Math.max(0.6, Math.min(1.6, v.speed / 140));
    else this.walkTicks = 0;
    let frame = moving ? 1 + (Math.floor(this.walkTicks / RIG.walkFrameTicks) % RIG.walkFrames) : 0;
    if (m.lunge) frame = 2;

    this.hurtT = Math.max(0, this.hurtT - clock.dt);
    const tint = this.hurtT > 0 ? 0xf2a597 : v.flags.stunned ? 0xc9c2d0 : 0xffffff;
    this.root.alpha = v.flags.invulnerable ? 0.45 : 1;
    // The feet: a hop lifts the whole fighter, an attack steps into it (px of the figure, scaled by its size).
    this.root.x = fx + m.step[0] * size;
    this.root.y = fy + m.step[1] * size - m.lift * size - v.z;
    this.feetY = fy;
    this.root.rotation = m.fall;
    const sqX = m.squash[0], sqY = m.squash[1];
    const hipY = -RIG.hipHeight * size * sqY;
    const neckY = -RIG.neckHeight * size * sqY;
    const bodyShift: [number, number] = [m.body[0] * size, m.body[1] * size];
    const headShift: [number, number] = [m.head[0] * size, m.head[1] * size];

    this.glowColor = v.glow ?? 0;
    this.used.clear();
    // Legs at the feet; the torso container turns around the hip by the tilt; the head sits on its own offset.
    this.body.pivot.set(0, hipY);
    this.body.position.set(bodyShift[0], hipY + bodyShift[1]);
    this.body.rotation = m.tilt * (legMirror ? 1 : 1);
    for (const p of v.parts) {
      const rule = SLOT[p.slot];
      const host = rule.anchor === "feet" ? this.legs : this.body;
      const y = rule.anchor === "feet" ? 0 : rule.anchor === "hip" ? hipY : neckY;
      const [d, mir] = rule.anchor === "feet" ? [legDir, legMirror] : rule.headLike ? [headDir, headMirror] : [bodyDir, bodyMirror];
      let dx = 0, dy = 0;
      if (rule.headLike) { dx = headShift[0] - bodyShift[0] + (p.slot === "hair" ? m.hair[0] * size : 0); dy = headShift[1] - bodyShift[1] + (p.slot === "hair" ? m.hair[1] * size : 0); }
      this.placeLayer(host, p, stem(p.pattern, d, frame), rule, sc, mir ? -1 : 1, sqY, y + dy, tint, dx, sqX);
    }
    for (const [key, l] of this.layers) {
      const on = this.used.has(key);
      if (l.ink) l.ink.visible = on;
      l.base.visible = on;
      for (const [, s] of l.dyes) s.visible = on;
    }

    // Arms: 3D geometry from the poses, worked in px around the feet, then drawn by depth. The right hand (or the butt hand of a
    // two-handed grip: facing left the hands swap) holds the weapon.
    const lead = m.gripBoth && FACING_UNIT[f8][0] < 0 ? -1 : 1;
    const wrist = m.wrist, restW = m.rest;
    const geos: ArmGeo[] = [];
    for (const side of [-1, 1]) {
      const pose = m.poses[side * lead === 1 ? 1 : 0];
      geos.push(armGeometry(rig, [ux, uy], side, pose, [bodyShift[0], bodyShift[1]], [sqX, sqY], size, wrist, side * lead === 1 ? m.aim : [0, 0, 0], restW, m.sway, m.twist));
    }
    // The shoulders ride the torso's tilt around the hips.
    const hip: [number, number] = [bodyShift[0], hipY + bodyShift[1]];
    if (Math.abs(m.tilt) > 1e-6) for (const g of geos) {
      const rx = g.shoulder[0] - hip[0], ry = g.shoulder[1] - hip[1];
      g.shoulder = [hip[0] + rx * Math.cos(m.tilt) - ry * Math.sin(m.tilt), hip[1] + rx * Math.sin(m.tilt) + ry * Math.cos(m.tilt)];
    }
    let order = geos;
    if (m.gripBoth && v.weapon) {
      const leadArm = lead === 1 ? geos[1] : geos[0], front = lead === 1 ? geos[0] : geos[1];
      gripShaft(rig, front, leadArm, wrist, restW, size);
      order = [leadArm, front];
    }
    // A held weapon is drawn in front of the body unless the fighter faces away from the camera.
    if (uy >= 0) for (const g of geos) if (this.holdsWeapon(g, m, lead)) g.depth = Math.max(g.depth, 0);
    for (let i = 0; i < 2; i++) {
      const g = geos[i];
      const arm = this.arms[i];
      const layer = g.depth < 0 ? this.armBack : this.armFront;
      if (arm.box.parent !== layer) layer.addChild(arm.box);
      const L = Math.hypot(g.reach[0], g.reach[1]);
      arm.box.position.set(g.shoulder[0], g.shoulder[1]);
      arm.box.rotation = Math.atan2(g.reach[1], g.reach[0]) - Math.PI / 2;
      const fore = Math.max(L / (RIG.armLength * size), 0.2);
      arm.box.scale.set(ART_SCALE * size, ART_SCALE * size * fore);
      this.placeArm(arm, tint, v);
      const holder = this.holdsWeapon(g, m, lead);
      if (holder && v.weapon) {
        const w = this.weaponSprite;
        w.visible = true;
        const name = stem(v.weapon.pattern, bodyDir, 0);
        w.texture = this.assets.has(name) ? this.assets.tex(name) : this.assets.tex(v.weapon.pattern.replace("_{d}", ""));
        w.position.set(g.shoulder[0] + g.reach[0], g.shoulder[1] + g.reach[1]);
        if (m.bowHand) {
          // A bow is centered on the hand, its stave near upright, belly forward; the string follows the drawing hand through a shot.
          w.anchor.set(0.5, 0.5);
          const side = g.reach[0] < 0 ? -1 : 1;
          let ang = Math.atan2(g.reach[1] * 0.6, side * Math.max(Math.abs(g.reach[0]), Math.abs(g.reach[1])));
          const to = g.reach[0] >= 0 ? 0 : Math.PI;
          let dlt = ((to - ang + Math.PI * 3) % (Math.PI * 2)) - Math.PI;
          ang += dlt * m.rest;
          w.rotation = ang;
          w.scale.set(sc, sc);
          const other = geos[i === 0 ? 1 : 0];
          const shot = m.shot ?? [0, -1];
          if (this.bowG.parent !== layer) layer.addChild(this.bowG);
          else layer.setChildIndex(this.bowG, layer.children.length - 1);
          const rg = viewData()!.rig;
          drawBowString(this.bowG, {
            tex: w.texture, at: [w.position.x, w.position.y], angle: ang, scale: sc, hand: [other.shoulder[0] + other.reach[0], other.shoulder[1] + other.reach[1]],
            pull: shot[0], arrow: shot[1], color: mul(col(rg.bow_string_of?.[v.weapon.pattern.split("/")[1] ?? ""] ?? rg.bow_string ?? "#ece0c4"), tint), width: rg.bow_string_width ?? 1,
            arrowColor: mul(col(rg.bow_arrow_color ?? "#a07a46"), tint), arrowHead: mul(col(rg.bow_arrow_head ?? "#c9ced6"), tint),
            arrowLength: (rg.bow_arrow_length ?? 26) * sc / ART_SCALE, arrowFly: (rg.bow_arrow_fly ?? 22) * sc / ART_SCALE,
          });
          this.bowG.visible = true;
        } else {
          w.anchor.set(0.5, 0);
          w.rotation = Math.atan2(g.weapon[1], g.weapon[0]) - Math.PI / 2;
          w.scale.set(sc * (bodyMirror ? -1 : 1), sc);
        }
        w.tint = tint;
        if (w.parent !== layer) layer.addChildAt(w, Math.max(0, layer.getChildIndex(arm.box)));
        const spec = m.chain && !m.bowHand ? (rig.dangling?.[m.chain.family] as ChainSpec | undefined) : undefined;
        if (spec && m.chain) {
          const len = Math.hypot(g.weapon[0], g.weapon[1]) || 1;
          const fore = Math.max(len / (RIG.armLength * size), 0.25);
          this.chainAcc = Math.min(this.chainAcc + clock.dt * 60, 4);
          const steps = Math.floor(this.chainAcc);
          this.chainAcc -= steps;
          const pts = this.chainState.step({
            spec, weaponId: m.chain.id, pull: m.chain.pull, stretch: m.chain.stretch, carry: m.carry,
            grip: [g.shoulder[0] + g.reach[0] * 0.85, g.shoulder[1] + g.reach[1] * 0.85], dir: [g.weapon[0] / len, g.weapon[1] / len],
            handle: w.texture.height * sc * fore, fore, floorY: rig.chain_floor ?? 2, floorFriction: rig.chain_floor_friction ?? 0.6,
            outline: 0x1a1418, tint, steps, head: undefined, headScale: sc,
          });
          const full = { ...spec, ...(spec.variants?.[m.chain.id] ?? {}) };
          drawChain(this.chainG, pts, full, tint, 0x1a1418);
          if (this.chainG.parent !== layer) layer.addChild(this.chainG);
          else layer.setChildIndex(this.chainG, layer.children.length - 1);
          this.chainG.visible = true;
          const headName = `weapons/${m.chain.id}/head`;
          const hs = this.chainHead;
          if (this.assets.has(headName) || (this.assets.tex(headName), false)) {
            const last = pts[pts.length - 1], before = pts[pts.length - 2];
            hs.texture = this.assets.tex(headName);
            hs.position.set(last[0], last[1]);
            hs.rotation = (Math.atan2(last[1] - before[1], last[0] - before[0]) - Math.PI / 2) * (spec.head_turn ?? 1);
            hs.scale.set(sc);
            hs.tint = tint;
            hs.visible = true;
            if (hs.parent !== layer) layer.addChild(hs); else layer.setChildIndex(hs, layer.children.length - 1);
          } else hs.visible = false;
        }
      }
    }
    if (!v.weapon) this.weaponSprite.visible = false;
    if (!v.weapon || !m.bowHand) this.bowG.visible = false;
    if (!v.weapon || !m.chain || m.bowHand) { this.chainG.visible = false; this.chainHead.visible = false; }
    this.updateKick(m, ux, uy, size, bodyShift, hipY);
    this.updateGhosts(v, clock.dt);
    void order;
  }

  /** The arm that holds the main weapon: the right one (the butt hand, when the hands swap facing left). */
  private holdsWeapon(g: ArmGeo, m: NonNullable<FighterView["motion"]>, lead: number): boolean {
    // A bow or a tome is held in the off (left) hand; the main hand draws the string or casts.
    return m.bowHand ? g.side === -1 : g.side * lead === 1;
  }

  private placeArm(arm: { skin: Sprite; ink: Sprite; cloth: Sprite }, tint: number, v: FighterView): void {
    const base = v.parts.find((p) => p.slot === "body");
    const folder = "human/base/arm";
    arm.ink.texture = this.assets.tex(`${folder}_ink`);
    arm.skin.texture = this.assets.tex(`${folder}_skin`);
    arm.cloth.texture = this.assets.tex(`${folder}_cloth`);
    arm.ink.tint = tint;
    arm.skin.tint = mul(base?.dyes?.skin ?? 0xe0b48a, tint);
    arm.cloth.tint = mul(base?.dyes?.cloth ?? 0x888890, tint);
    arm.ink.scale.set(1);
    arm.skin.scale.set(1);
    arm.cloth.scale.set(1);
    arm.ink.anchor.set(0.5, 0); arm.skin.anchor.set(0.5, 0); arm.cloth.anchor.set(0.5, 0);
  }

  private placeWeapon(w: WeaponView, dir: string, flip: number, sc: number, shoulder: [number, number], reach: [number, number], sweep: number, a: ActionView | undefined, v: FighterView): void {
    const s = this.weaponSprite;
    s.visible = true;
    const name = stem(w.pattern, dir, 0);
    s.texture = this.assets.has(name) ? this.assets.tex(name) : this.assets.tex(w.pattern.replace("_{d}", ""));
    // The weapon follows the hand and is aimed along the arm, swinging a little more through the active frames.
    const hand: [number, number] = [shoulder[0] + reach[0] * 0.85, shoulder[1] + reach[1] * 0.85];
    s.position.set(hand[0], hand[1]);
    let ang = Math.atan2(reach[1], reach[0]) - Math.PI / 2;
    if (a && (a.kind === "swing" || a.kind === "slam") && a.phase === "active") ang += (0.5 - sweep) * 1.4 * flip;
    s.rotation = ang;
    s.scale.set(sc * flip, sc);
    s.tint = v.flags.stunned ? 0xc9c2d0 : 0xffffff;
  }

  private placeLayer(host: Container, p: PartSpec, name: string, rule: SlotRule, sc: number, flip: number, squashY: number, y: number, tint: number, dx = 0, squashX = 1): void {
    const key = `${p.slot}:${p.pattern}`;
    this.used.add(key);
    let l = this.layers.get(key);
    if (!l) {
      const mk = (): Sprite => new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 1 } });
      l = { base: mk(), dyes: [] };
      if (!p.noInk) l.ink = mk();
      for (const k of Object.keys(p.dyes ?? {})) l.dyes.push([k, mk()]);
      if (l.ink) host.addChild(l.ink);
      host.addChild(l.base);
      for (const [, s] of l.dyes) host.addChild(s);
      this.layers.set(key, l);
    }
    // The canvas reaches `drop` px below its anchor (rig.tres), so its bottom edge sits there.
    const yy = y + rule.drop * (sc / ART_SCALE) * squashY;
    const place = (s: Sprite, tex: Texture, color: number) => {
      s.texture = tex;
      s.tint = color;
      s.scale.set(sc * flip * squashX * this.wMul * (p.scale ?? 1), sc * squashY * (p.scale ?? 1));
      s.position.set(dx, yy);
    };
    // The rim: the outline shape in a pale color, a pixel or two toward the light, behind the figure (rig rim_color, rim_offset).
    const rigV = viewData()?.rig;
    const rimC = rigV?.rim_color;
    if ((rimC && rimC.$color && tint === 0xffffff) || this.glowColor) {
      if (!l.rim) { l.rim = new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 1 } }); host.addChildAt(l.rim, 0); }
      const inkName = `${name}_ink`;
      const sil = silhouette(this.assets.has(inkName) ? this.assets.tex(inkName) : this.assets.tex(name));
      l.rim.texture = sil ?? Texture.EMPTY;
      const glow = this.glowColor !== 0;
      l.rim.tint = glow ? this.glowColor : parseInt(rimC.$color.slice(1, 7), 16);
      l.rim.alpha = glow ? 0.6 : parseInt(rimC.$color.slice(7, 9) || "ff", 16) / 255;
      const off = glow ? [0, 0] : rigV?.rim_offset;
      const o = typeof off === "string" ? off.replace(/[()]/g, "").split(",").map(Number) : Array.isArray(off) ? off : off?.$v2 ?? [-1.7, -1.3];
      const gs = glow ? 1.08 : 1;
      l.rim.scale.set(sc * flip * squashX * (p.scale ?? 1) * gs, sc * squashY * (p.scale ?? 1) * gs);
      l.rim.position.set(dx + o[0] * (sc / ART_SCALE), yy + o[1] * (sc / ART_SCALE));
      l.rim.visible = !!sil;
    } else if (l.rim) l.rim.visible = false;
    if (l.ink) place(l.ink, this.assets.tex(`${name}_ink`), tint);
    place(l.base, this.assets.tex(name), mul(p.tint ?? 0xffffff, tint));
    for (const [k, s] of l.dyes) place(s, this.assets.tex(`${name}_${k}`), mul(p.dyes![k], tint));
  }

  /** A kicking leg drawn in flat facets, lit on top and shaded below, with a six-sided boot (_draw_kick_leg). */
  private updateKick(m: NonNullable<FighterView["motion"]>, ux: number, uy: number, size: number, bodyShift: [number, number], hipY: number): void {
    const g = this.kickG;
    if (!m.kick) { g.visible = false; return; }
    const rig = viewData()!.rig;
    const behind = uy < 0;
    const host = behind ? this.armBack : this.armFront;
    if (g.parent !== host) host.addChild(g);
    g.visible = true; g.clear();
    const flatN = Math.hypot(ux, uy * Y_SCALE) || 1;
    const fx = ux / flatN, fy = (uy * Y_SCALE) / flatN;
    const reach = m.kick.reach * size;
    const hip: [number, number] = [bodyShift[0], bodyShift[1] + hipY];
    const foot: [number, number] = [hip[0] + fx * Math.cos(m.kick.angle) * reach, hip[1] + fy * Math.cos(m.kick.angle) * reach - Math.sin(m.kick.angle) * reach];
    const knee: [number, number] = [(hip[0] + foot[0]) / 2, (hip[1] + foot[1]) / 2 - 2];
    const width = (rig.kick_width ?? 11) * size;
    const outline = 0x1a1418, contrast = rig.kick_facet_contrast ?? 0.18;
    const leg = col(rig.kick_leg_color ?? "#7a6450"), boot = col(rig.kick_foot_color ?? "#3b2f28");
    const lighten = (c: number, k: number) => ((Math.round(((c >> 16) & 255) + (255 - ((c >> 16) & 255)) * k) << 16) | (Math.round(((c >> 8) & 255) + (255 - ((c >> 8) & 255)) * k) << 8) | Math.round((c & 255) + (255 - (c & 255)) * k));
    const darken = (c: number, k: number) => ((Math.round(((c >> 16) & 255) * (1 - k)) << 16) | (Math.round(((c >> 8) & 255) * (1 - k)) << 8) | Math.round((c & 255) * (1 - k)));
    g.moveTo(hip[0], hip[1]).lineTo(knee[0], knee[1]).lineTo(foot[0], foot[1]).stroke({ width: width + 3, color: outline, join: "round", cap: "round" });
    for (const [a, b, wa0, wb0] of [[hip, knee, 1, 0.85], [knee, foot, 0.85, 0.7]] as [[number, number], [number, number], number, number][]) {
      const dx = b[0] - a[0], dy = b[1] - a[1], len = Math.hypot(dx, dy);
      if (len < 0.1) continue;
      let sx = -dy / len, sy = dx / len;
      if (sy > 0) { sx = -sx; sy = -sy; }
      const wa = width * 0.5 * wa0, wb = width * 0.5 * wb0;
      g.poly([a[0] + sx * wa, a[1] + sy * wa, b[0] + sx * wb, b[1] + sy * wb, b[0], b[1], a[0], a[1]]).fill(lighten(leg, contrast));
      g.poly([a[0], a[1], b[0], b[1], b[0] - sx * wb, b[1] - sy * wb, a[0] - sx * wa, a[1] - sy * wa]).fill(darken(leg, contrast));
    }
    const r = width * 0.7, rim: number[] = [];
    for (let k = 0; k < 6; k++) { const ang = (Math.PI * 2 * k) / 6 + 0.3; rim.push(foot[0] + Math.cos(ang) * (r + 1.5), foot[1] + Math.sin(ang) * (r + 1.5)); }
    g.poly(rim).fill(outline);
    for (let k = 0; k < 6; k++) {
      const a1 = (Math.PI * 2 * k) / 6 + 0.3, a2 = (Math.PI * 2 * (k + 1)) / 6 + 0.3;
      const midY = (Math.sin(a1) + Math.sin(a2)) / 2 * r;
      g.poly([foot[0], foot[1], foot[0] + Math.cos(a1) * r, foot[1] + Math.sin(a1) * r, foot[0] + Math.cos(a2) * r, foot[1] + Math.sin(a2) * r]).fill(midY < 0 ? lighten(boot, contrast) : boot);
    }
  }

  /** A dodge leaves afterimages where the body was, every few ticks, fading over a short life (rig dodge_ghost_*). */
  private updateGhosts(v: FighterView, dt: number): void {
    const rig = viewData()!.rig;
    const every = (rig.dodge_ghost_every ?? 3) / 60, life = (rig.dodge_ghost_life ?? 14) / 60, most = (rig.dodge_ghosts ?? 4) * 2;
    const alpha = 0.34;
    for (const g of this.ghosts) { g.age += dt; g.box.alpha = Math.max(0, alpha * (1 - g.age / life)); }
    for (const g of this.ghosts.filter((x) => x.age >= life)) { g.box.destroy({ children: true }); }
    this.ghosts = this.ghosts.filter((x) => x.age < life);
    const dodging = v.action?.kind === "dodge" && v.action.phase !== "recovery";
    this.ghostClock = dodging ? this.ghostClock + dt : 0;
    const parent = this.root.parent;
    if (!dodging || !parent || this.ghostClock < every || this.ghosts.length >= most) return;
    this.ghostClock = 0;
    const box = new Container();
    box.position.copyFrom(this.root.position);
    box.rotation = this.root.rotation;
    box.zIndex = this.root.zIndex - 1;
    for (const host of [this.legs, this.body]) {
      const c = new Container();
      c.position.copyFrom(host.position); c.pivot.copyFrom(host.pivot); c.rotation = host.rotation;
      for (const k of host.children) {
        const sp = k as Sprite;
        if (!sp.visible || !sp.texture || sp.texture === Texture.EMPTY) continue;
        const t = new Sprite({ texture: sp.texture, anchor: sp.anchor });
        t.position.copyFrom(sp.position); t.scale.copyFrom(sp.scale); t.tint = 0xb8d6ff;
        c.addChild(t);
      }
      box.addChild(c);
    }
    box.alpha = alpha;
    parent.addChild(box);
    this.ghosts.push({ box, age: 0 });
  }

  destroy(): void {
    for (const g of this.ghosts) g.box.destroy({ children: true });
    this.ghosts = [];
    this.root.destroy({ children: true });
  }
}

/** A rig color: "#rrggbb(aa)" or the exporter's {$color}. */
function col(v: any): number {
  const s = typeof v === "string" ? v : v?.$color ?? "#ffffff";
  return parseInt(s.slice(1, 7), 16);
}

function mul(a: number, b: number): number {
  const r = (((a >> 16) & 255) * ((b >> 16) & 255)) / 255;
  const g = (((a >> 8) & 255) * ((b >> 8) & 255)) / 255;
  const bl = ((a & 255) * (b & 255)) / 255;
  return (r << 16) | (g << 8) | bl;
}

/** An arm pose (forward, outward, up) projected to a screen vector from the shoulder. */
function project(pose: Pose, dir: [number, number], side: [number, number], sign: number, size: number): [number, number] {
  const L = RIG.armLength * size;
  const f = pose[0], o = pose[1] * sign, u = pose[2];
  return [(dir[0] * f + side[0] * o) * L, (dir[1] * f + side[1] * o) * L - u * L];
}
