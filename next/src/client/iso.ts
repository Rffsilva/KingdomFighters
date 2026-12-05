import { UNITS_PER_PX } from "./contract";
import { Y_SCALE } from "./style";

/** Sim units -> screen px on the ground plane (before the camera). */
export const toScreenX = (x: number): number => x / UNITS_PER_PX;
export const toScreenY = (y: number): number => (y / UNITS_PER_PX) * Y_SCALE;

/** Godot facing index -> [drawn direction, mirrored], like CharacterPainter.DIRECTIONS. */
export const DIRECTIONS: ReadonlyArray<readonly [string, boolean]> = [
  ["E", false], ["SE", false], ["S", false], ["SE", true], ["E", true], ["NE", true], ["N", false], ["NE", false],
];

/** Unit vector on the ground plane for a facing (screen axes). */
export const FACING_UNIT: ReadonlyArray<readonly [number, number]> = [
  [1, 0], [0.707, 0.707], [0, 1], [-0.707, 0.707], [-1, 0], [-0.707, -0.707], [0, -1], [0.707, -0.707],
];

/** The facing nearest a move vector (x right, y down), or -1 when still. */
export function facingOf(dx: number, dy: number): number {
  if (Math.abs(dx) < 1e-3 && Math.abs(dy) < 1e-3) return -1;
  const a = Math.atan2(dy, dx); // 0 = E, +90deg = S
  return ((Math.round(a / (Math.PI / 4)) % 8) + 8) % 8;
}
