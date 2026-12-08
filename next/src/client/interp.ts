// Render interpolation: the sim steps 60 times a second, the screen draws at 60, 120 or more, so a figure drawn at its newest tick
// moves in uneven steps (a tick or none per frame). Drawing between the last two ticks, `alpha` of the way, keeps motion smooth.
import type { Snapshot } from "./contract";

/** Distance (sim units) over which two ticks are one motion; further is a jump (a teleport, a respawn) and is not blended. */
const JUMP = 40000;

export function interpolate(prev: Snapshot | null, cur: Snapshot, alpha: number): Snapshot {
  if (!prev || prev === cur || alpha >= 1 || alpha <= 0) return cur;
  // A tick that did not follow the last one (a restart, a new floor, a new run) is a new scene: nothing blends from the old one.
  if (cur.tick < prev.tick || cur.tick - prev.tick > 8) return cur;
  const before = new Map(prev.fighters.map((f) => [f.id, f]));
  const fighters = cur.fighters.map((f) => {
    const p = before.get(f.id);
    if (!p || f.teleported || Math.abs(f.x - p.x) > JUMP || Math.abs(f.y - p.y) > JUMP) return f;
    return { ...f, x: p.x + (f.x - p.x) * alpha, y: p.y + (f.y - p.y) * alpha };
  });
  let cameraFocus = cur.cameraFocus;
  if (cameraFocus && prev.cameraFocus && Math.abs(cameraFocus.x - prev.cameraFocus.x) < JUMP && Math.abs(cameraFocus.y - prev.cameraFocus.y) < JUMP)
    cameraFocus = { x: prev.cameraFocus.x + (cameraFocus.x - prev.cameraFocus.x) * alpha, y: prev.cameraFocus.y + (cameraFocus.y - prev.cameraFocus.y) * alpha };
  return { ...cur, fighters, cameraFocus };
}
