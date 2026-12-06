// Arm geometry in 3D, ported from character_painter.gd `_arm_geometry` and `_grip_shaft`: an arm pose (forward, outward, up) becomes a
// shoulder, a reach and a weapon direction in screen px, worked in 3D so both hands stay on a two-handed shaft from every facing.
import type { V3 } from "./contract";
import { Y_SCALE } from "./style";

export interface ArmGeo {
  side: number;
  /** Shoulder, hand offset from it, and the weapon direction scaled by the arm length, in screen px from the feet. */
  shoulder: [number, number];
  reach: [number, number];
  weapon: [number, number];
  depth: number;
  shoulder3: V3; reach3: V3; weapon3: V3; forward3: V3;
}

const len = (a: V3) => Math.hypot(a[0], a[1], a[2]);
const norm = (a: V3): V3 => { const l = len(a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
const add = (a: V3, b: V3): V3 => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const mul = (a: V3, k: number): V3 => [a[0] * k, a[1] * k, a[2] * k];
const dot = (a: V3, b: V3) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const limit = (a: V3, m: number): V3 => (len(a) > m ? mul(norm(a), m) : a);
/** World offset (x east, y south, z up) to screen offset. */
const project = (v: V3): [number, number] => [v[0], v[1] * Y_SCALE - v[2]];
const rot2 = (x: number, y: number, a: number): [number, number] => [x * Math.cos(a) - y * Math.sin(a), x * Math.sin(a) + y * Math.cos(a)];

/** `facing` is the unit ground vector, `feet` the offset of the body (px). Size scales the arm. */
export function armGeometry(rig: any, facing: [number, number], side: number, pose: V3, feet: [number, number], squash: [number, number], size: number, wrist: number, restAim: V3, restW: number, sway: number, twist: number): ArmGeo {
  const armLength = rig.arm_length * size;
  const turned = rot2(facing[0], facing[1], twist);
  const rightSh: V3 = [-turned[1], turned[0], 0];
  const fa = rot2(facing[0], facing[1], twist * rig.twist_arm_follow);
  const forward: V3 = [fa[0], fa[1], 0];
  const right: V3 = [-fa[1], fa[0], 0];
  const up: V3 = [0, 0, 1];
  const reach = mul(norm(add(add(mul(forward, pose[0]), mul(right, side * pose[1])), mul(up, pose[2]))), armLength);
  const shoulder = add(mul(rightSh, side * rig.shoulder_half_width * squash[0] * size), mul(up, rig.shoulder_height * squash[1] * size));
  const dir = norm(reach);
  const ahead = (rig.weapon_forward + Math.max(0, -dot(dir, forward))) * wrist;
  let weapon = norm(add(add(dir, mul(forward, ahead)), mul(up, Math.max(0, -dir[2]) * rig.weapon_lift * wrist)));
  if (restW > 0 && len(restAim) > 1e-5) {
    const carried = norm(add(add(mul(forward, restAim[0] + sway), mul(right, side * restAim[1])), mul(up, restAim[2])));
    weapon = norm(add(mul(weapon, 1 - restW), mul(carried, restW)));
  }
  const s2 = project(shoulder);
  return {
    side, shoulder: [feet[0] + s2[0], feet[1] + s2[1]], reach: project(reach), weapon: project(mul(weapon, armLength)), depth: shoulder[1] + reach[1] * 0.5,
    shoulder3: shoulder, reach3: reach, weapon3: weapon, forward3: forward,
  };
}

/** Moves the off arm so its hand grips the weapon's shaft, up the shaft from the main hand; the main hand is pulled back toward the hip. */
export function gripShaft(rig: any, off: ArmGeo, main: ArmGeo, wrist: number, restW: number, size: number, freeOff = false): void {
  const L = rig.arm_length * size;
  const aim = norm(add(main.weapon3, mul(main.forward3, rig.two_hand_level * wrist * (1 - restW))));
  main.weapon = project(mul(aim, L));
  const mainHand = add(main.shoulder3, mul(main.reach3, rig.two_hand_main_reach));
  const grip = add(mainHand, mul(aim, rig.two_hand_grip * size));
  const offReach = limit([grip[0] - off.shoulder3[0], grip[1] - off.shoulder3[1], grip[2] - off.shoulder3[2]], L * rig.grip_stretch);
  const free = freeOff ? restW : 0;
  main.reach = project(mul(main.reach3, rig.two_hand_main_reach * (1 + (1 / rig.two_hand_main_reach - 1) * free)));
  const pr = project(offReach);
  off.reach = [off.reach[0] * free + pr[0] * (1 - free), off.reach[1] * free + pr[1] * (1 - free)];
  off.weapon = main.weapon;
  off.depth = off.shoulder3[1] + offReach[1] * 0.5;
}
