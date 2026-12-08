// Steps between floor levels (scripts/game/depth.gd `steps` and `ledge`): where two neighbor tiles lie at different levels, a riser the
// camera sees (a lit face from the lip down to a darker foot) or, on the far and side edges, a soft dark band past a lit lip. Used by
// the dungeon's raised and sunk rooms and Survivor's shelves. View-side only.
import type { Graphics } from "pixi.js";
import { STYLE, Y_SCALE } from "./style";
import { darken, lerpC, lighten } from "./dungeon_dress";

/** Draws the steps of the tiles [x0, x1) x [y0, y1): `level` is a tile's level or null off the floor, `corner` its top-left in the view plane. */
export function drawSteps(g: Graphics, x0: number, y0: number, x1: number, y1: number, size: number, level: (x: number, y: number) => number | null,
  corner: (x: number, y: number) => [number, number], drop: number, faceOf: (x: number, y: number) => number): void {
  const th = size * Y_SCALE;
  for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) {
    const here = level(x, y);
    if (here === null) continue;
    for (const [sx, sy] of [[0, -1], [-1, 0]]) {
      const there = level(x + sx, y + sy);
      if (there === null || there === here) continue;
      const [left, top] = corner(x, y);
      const a: [number, number] = [left, top];
      const b: [number, number] = sy !== 0 ? [left + size, top] : [left, top + th];
      // From the edge toward the lower tile: this one when the neighbor is higher.
      const lowX = there > here ? -sx : sx, lowY = there > here ? -sy : sy;
      const fall = drop * Math.abs(there - here);
      const face = faceOf(there > here ? x + sx : x, there > here ? y + sy : y);
      if (lowY > 0.2 && Math.abs(b[0] - a[0]) > 1) {
        // The riser the camera sees: a contact shade under it, a lit face darkening to the foot, ink line and lit lip.
        g.rect(a[0], a[1] + fall, size, fall * 0.8).fill({ color: STYLE.ink, alpha: 0.16 });
        g.rect(a[0], a[1], size, fall * 0.5).fill(lighten(face, 0.06));
        g.rect(a[0], a[1] + fall * 0.5, size, fall * 0.5).fill(lerpC(face, STYLE.ink, 0.35));
        g.moveTo(a[0], a[1] + fall).lineTo(b[0], b[1] + fall).stroke({ color: STYLE.ink, width: 1.5, alpha: 0.55 });
        g.moveTo(a[0], a[1]).lineTo(b[0], b[1]).stroke({ color: STYLE.bone, width: 1.5, alpha: 0.42 });
      } else {
        // The far or side edge: the ground falls out of sight behind its own lip, a soft dark band and the lip lit.
        const f = [lowX * fall * 1.1, lowY * fall * 1.1];
        g.poly([a[0], a[1], b[0], b[1], b[0] + f[0], b[1] + f[1], a[0] + f[0], a[1] + f[1]]).fill({ color: STYLE.ink, alpha: 0.42 });
        g.moveTo(a[0], a[1]).lineTo(b[0], b[1]).stroke({ color: STYLE.bone, width: 1.5, alpha: 0.3 });
      }
    }
  }
}
export { darken };
