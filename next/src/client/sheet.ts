// A contact sheet for checking the painter: every facing standing, in a walk, in a swing's three phases, and a few action poses.
// Open client.html?sheet=1. Used for screenshots when the painter changes (one sheet per task, per the token budget rule).
import type { ActionView, FighterView, PartSpec, Snapshot } from "./contract";
import { Renderer } from "./renderer";

const parts: PartSpec[] = [
  { slot: "legs", pattern: "human/base/legs_{d}_{f}", tint: 0xb0b0c0 },
  { slot: "body", pattern: "human/male/body_{d}", dyes: { skin: 0xe0b48a, cloth: 0xc0392b } },
  { slot: "chest", pattern: "armor/apprentice_chest/body_{d}", dyes: { dye: 0x2e86c1 } },
  { slot: "head", pattern: "human/male/head_0_{d}", dyes: { skin: 0xe0b48a, eyes: 0x4a3020 } },
  { slot: "hair", pattern: "human/male/hair_1_{d}", dyes: { hair: 0x3b2a1a } },
];
const weapon = { pattern: "weapons/clawband_hammer/weapon_{d}", twoHanded: false, length: 60 };

export function sheetSnapshot(): Snapshot {
  const fighters: FighterView[] = [];
  let id = 1;
  const mk = (col: number, row: number, facing: number, over: Partial<FighterView> = {}, action?: ActionView) => {
    fighters.push({ id: id++, x: (col - 3.5) * 13000, y: (row - 1.5) * 15500, z: 0, facing, faction: "player", parts, weapon, size: 1, radius: 14, moving: false, speed: 140, hp: 1, maxHp: 1, flags: {}, action, ...over });
  };
  for (let f = 0; f < 8; f++) mk(f, 0, f);
  const swing = (phase: ActionView["phase"], phaseT: number): ActionView => ({ kind: "swing", phase, t: 0.5, phaseT, rung: 3 });
  for (let f = 0; f < 8; f++) mk(f, 1, f, {}, f % 4 === 0 ? swing("startup", 1) : f % 4 === 1 ? swing("active", 0.4) : f % 4 === 2 ? swing("active", 0.9) : swing("recovery", 0.3));
  for (let f = 0; f < 8; f++) mk(f, 2, f, { moving: true });
  mk(0, 3, 2, { flags: { ko: true } });
  mk(1, 3, 2, { flags: { stunned: true } });
  mk(2, 3, 2, {}, { kind: "block", phase: "active", t: 0.5, phaseT: 0.5, rung: 1 });
  mk(3, 3, 2, {}, { kind: "cast", phase: "startup", t: 0.5, phaseT: 0.9, rung: 3 });
  mk(4, 3, 2, { flags: { invulnerable: true } });
  mk(5, 3, 2, { size: 1.7 });
  mk(6, 3, 7, {}, { kind: "dodge", phase: "active", t: 0.5, phaseT: 0.5, rung: 1 });
  mk(7, 3, 2, { weapon: undefined });
  return {
    tick: 1, events: [], hud: null, cameraTarget: null,
    area: { halfWidth: 640, halfHeight: 420, theme: "plain", ambient: 1, floorTiles: ["terrain/floor_slab_0", "terrain/floor_slab_1"], floorTint: 0xb8a898, walls: [] },
    fighters, projectiles: [], ground: [], props: [],
  };
}

export async function runSheet(r: Renderer): Promise<void> {
  const s = sheetSnapshot();
  const q = new URLSearchParams(location.search);
  r.viewHeight = Number(q.get('view') ?? 640);
  const only = q.get('only');
  if (only) { s.fighters = s.fighters.filter((f) => String(f.id) === only); s.cameraTarget = Number(only); }
  await r.assets.preload(Renderer.textureNames(s));
  let last = performance.now();
  const loop = (now: number) => {
    const dt = (now - last) / 1000;
    last = now;
    r.render({ ...s, tick: 1 }, dt);
    (window as any).__kf = { ready: true, fps: 1 / Math.max(dt, 1e-3), stats: r.stats, assets: r.assets.stats() };
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
}
