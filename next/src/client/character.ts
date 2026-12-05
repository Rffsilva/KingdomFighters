// The paper-doll painter: one CharacterView per fighter, built from the layered 2D sprites that the offline renderer baked
// (art/human/..., art/armor/..., art/weapons/...). Port of the idea of scripts/game/character_painter.gd, not a line-for-line copy:
// layers are placed by the rig (art/human/rig.tres numbers below), arms and weapons are cut-outs turned by code from an
// action's phase, the whole figure dips, leans and steps with the action's rung. Everything here is view-side.
import { Container, Sprite, Texture } from "pixi.js";
import type { AssetStore } from "./assets";
import type { ActionView, FighterView, PartSpec, WeaponView } from "./contract";
import { DIRECTIONS, FACING_UNIT } from "./iso";
import { ART_SCALE, Y_SCALE } from "./style";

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

interface LayerSprites { ink?: Sprite; base: Sprite; dyes: [string, Sprite][] }

export class CharacterView {
  readonly root = new Container();
  private body = new Container(); // torso + head, tilts with the lean
  private legs = new Container();
  private armBack = new Container();
  private armFront = new Container();
  private weaponSprite = new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 0 } });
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

  private placeLayer(host: Container, p: PartSpec, name: string, rule: SlotRule, sc: number, flip: number, squashY: number, y: number, tint: number): void {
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
      s.scale.set(sc * flip * this.wMul, sc * squashY);
      s.position.set(0, yy);
    };
    if (l.ink) place(l.ink, this.assets.tex(`${name}_ink`), tint);
    place(l.base, this.assets.tex(name), mul(p.tint ?? 0xffffff, tint));
    for (const [k, s] of l.dyes) place(s, this.assets.tex(`${name}_${k}`), mul(p.dyes![k], tint));
  }

  destroy(): void {
    this.root.destroy({ children: true });
  }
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
