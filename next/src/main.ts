// Phase 0 spike scene: real Kingdom Fighters sprites drawn by PixiJS, moved by the TypeScript sim slice.
// ?n=30 fighters, ?renderer=webgpu|webgl, ?seconds=20 (stop and write the result to window.__kf)
import { Application, Assets, Container, Sprite, Texture, TilingSprite } from "pixi.js";
import { MoveSim, FACING_VECTORS, type Input } from "./sim";

// Settings: the query string (?n=300&renderer=webgpu) or, where a page may not have one (the artifact viewer), the hash (#n300, #webgpu).
const q = new URLSearchParams(location.search);
const hashN = /n(\d+)/.exec(location.hash)?.[1];
const N = Number(q.get("n") ?? hashN ?? 30);
const PREF = (q.get("renderer") ?? (location.hash.includes("webgpu") ? "webgpu" : "webgl")) as "webgl" | "webgpu";
const SCALE = 0.5;
const hud = document.getElementById("hud")!;
const bar = document.getElementById("bar")!;
for (const [label, hash] of [["30", "n30"], ["100", "n100"], ["300", "n300"], ["600", "n600"], ["300 webgpu", "n300-webgpu"]]) {
  const b = document.createElement("button");
  b.textContent = label;
  b.onclick = () => { try { location.hash = hash; location.reload(); } catch { /* a viewer may refuse */ } };
  bar.appendChild(b);
}
const t0 = performance.now();

// The Godot facing index -> the drawn direction (5 drawn, 3 mirrored) like the game's character painter.
const DRAWN = ["E", "SE", "S", "SE", "E", "NE", "N", "NE"];
const MIRROR = [false, false, false, true, true, true, false, false];

const MISSING = new Set(["head_0_N", "head_0_N_eyes"]); // the back view has no face layers
const tex = (name: string) => (MISSING.has(name) ? Texture.EMPTY : Assets.get<Texture>(name));

async function main() {
  const app = new Application();
  await app.init({ resizeTo: window, background: "#14101a", preference: PREF, antialias: false, resolution: Math.min(devicePixelRatio, 2), autoDensity: true });
  document.body.appendChild(app.canvas);

  const names: string[] = [];
  for (const d of ["E", "NE", "N", "SE", "S"]) {
    for (let f = 0; f < 5; f++) names.push(`legs_${d}_${f}`);
    for (const s of ["", "_cloth", "_skin", "_ink"]) names.push(`body_${d}${s}`);
    for (const s of ["", "_skin", "_ink", "_eyes"]) if (!MISSING.has(`head_0_${d}${s}`)) names.push(`head_0_${d}${s}`);
    for (const s of ["_hair", "_ink"]) names.push(`hair_1_${d}${s}`);
  }
  for (let i = 0; i < 8; i++) names.push(`floor_${i}`);
  await Assets.load(names.map((n) => ({ alias: n, src: `art/${n}.png` })));
  const loadMs = performance.now() - t0;

  const world = new Container();
  app.stage.addChild(world);
  const floor = new TilingSprite({ texture: tex("floor_0"), width: 1400, height: 1000 });
  floor.anchor.set(0.5);
  floor.tileScale.set(0.5);
  floor.tint = 0x8a7a66;
  world.addChild(floor);

  const sim = new MoveSim({ arena_half_width: 560, arena_half_height: 400 });
  const tints = [0xc0392b, 0x2e86c1, 0x27ae60, 0x8e44ad, 0xd68910, 0x16a085];
  type Rig = { root: Container; legs: Sprite; layers: Sprite[]; cloth: Sprite; skin: Sprite[]; hair: Sprite };
  const rigs: Rig[] = [];
  let seed = 12345;
  const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) >>> 0) / 0x7fffffff;
  for (let i = 0; i < N; i++) {
    sim.addFighter({ pos_px: [Math.floor(rnd() * 900 - 450), Math.floor(rnd() * 600 - 300)], facing: 0, move_speed: 120 + Math.floor(rnd() * 60), radius: 14 });
    const root = new Container();
    const mk = () => new Sprite({ texture: Texture.EMPTY, anchor: 0.5, scale: SCALE });
    const legs = mk(), body = mk(), cloth = mk(), bskin = mk(), bink = mk(), head = mk(), hskin = mk(), hink = mk(), eyes = mk(), hair = mk(), hairink = mk();
    cloth.tint = tints[i % tints.length];
    bskin.tint = hskin.tint = 0xe0b48a;
    hair.tint = [0x3b2a1a, 0x1a1a1a, 0xb8860b][i % 3];
    legs.tint = 0x555566;
    for (const s of [legs, bink, hink, hairink, cloth, bskin, hskin, hair, eyes]) root.addChild(s);
    body.visible = head.visible = false;
    world.addChild(root);
    rigs.push({ root, legs, layers: [body, bink, head, hink, eyes, hairink], cloth, skin: [bskin, hskin], hair });
    (root as any)._p = { body, cloth, bskin, bink, head, hskin, hink, eyes, hair, hairink };
  }
  const dirs: number[] = Array.from({ length: N }, () => Math.floor(rnd() * 8));
  const until: number[] = Array.from({ length: N }, () => 30 + Math.floor(rnd() * 90));

  const frames: number[] = [];
  let last = performance.now();
  let tickAcc = 0;
  let simTick = 0;
  const seconds = Number(q.get("seconds") ?? 0);
  const startRun = performance.now();
  let done = false;

  function place(i: number) {
    const f = sim.fighters[i];
    const r = rigs[i];
    const p = (r.root as any)._p;
    const dir = f.facing;
    const d = DRAWN[dir];
    const mirror = MIRROR[dir] ? -1 : 1;
    const moving = dirs[i] >= 0;
    const frame = moving ? Math.floor(simTick / 6 + i) % 5 : 0;
    r.legs.texture = tex(`legs_${d}_${frame}`);
    const set = (s: Sprite, n: string, y: number) => { s.texture = tex(n); s.scale.x = SCALE * mirror; s.y = y; };
    set(r.legs, `legs_${d}_${frame}`, 14);
    set(p.cloth, `body_${d}_cloth`, -4); set(p.bskin, `body_${d}_skin`, -4); set(p.bink, `body_${d}_ink`, -4);
    set(p.hskin, `head_0_${d}_skin`, -30); set(p.hink, `head_0_${d}_ink`, -30); set(p.eyes, `head_0_${d}_eyes`, -30);
    set(p.hair, `hair_1_${d}_hair`, -30); set(p.hairink, `hair_1_${d}_ink`, -30);
    r.root.x = f.x / 100;
    r.root.y = (f.y / 100) * 0.75;
    r.root.zIndex = r.root.y;
  }
  world.sortableChildren = true;

  app.ticker.add(() => {
    const now = performance.now();
    frames.push(now - last);
    last = now;
    tickAcc += app.ticker.deltaMS;
    while (tickAcc >= 1000 / 60) {
      tickAcc -= 1000 / 60;
      const inputs: Input[] = [];
      for (let i = 0; i < N; i++) {
        if (--until[i] <= 0) { dirs[i] = rnd() < 0.15 ? -1 : Math.floor(rnd() * 8); until[i] = 30 + Math.floor(rnd() * 90); }
        inputs.push({ moveDir: dirs[i] });
      }
      sim.step(inputs);
      simTick++;
    }
    for (let i = 0; i < N; i++) place(i);
    world.x = app.screen.width / 2;
    world.y = app.screen.height / 2;
    if (frames.length % 30 === 0) {
      const recent = frames.slice(-120);
      const avg = recent.reduce((a, b) => a + b, 0) / recent.length;
      const mem = (performance as any).memory?.usedJSHeapSize;
      hud.textContent = `renderer ${app.renderer.name}  fighters ${N}\nframe ${avg.toFixed(1)} ms (${(1000 / avg).toFixed(0)} fps)\nload ${loadMs.toFixed(0)} ms${mem ? `  heap ${(mem / 1e6).toFixed(0)} MB` : ""}`;
    }
    if (seconds && !done && now - startRun > seconds * 1000) {
      done = true;
      const s = frames.slice(30).sort((a, b) => a - b);
      (window as any).__kf = { renderer: app.renderer.name, n: N, loadMs, frames: s.length, avgMs: s.reduce((a, b) => a + b, 0) / s.length, p95Ms: s[Math.floor(s.length * 0.95)], maxMs: s[s.length - 1], heapMB: ((performance as any).memory?.usedJSHeapSize ?? 0) / 1e6, simTick };
    }
  });
  (window as any).__ready = true;
}
main();
