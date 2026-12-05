// A scripted demo scene (no sim): a lit courtyard-ish floor, a player who walks and swings, goblins, a painted enemy attack, a boss bar.
// It exists to see the renderer, input and audio work end to end with the repo's real art. Query: ?n=40 enemies, ?dark=0.5 ambient,
// ?renderer=webgpu, ?shot=1 freezes the clock at a fixed moment for screenshots, ?touch=1 shows the touch controls.
// Result for tests: window.__kf = { ready, fps, stats }.
import { GameAudio } from "./audio";
import type { Action, FighterView, PartSpec, Snapshot } from "./contract";
import { Input, mountTouchControls } from "./input";
import { facingOf } from "./iso";
import { Renderer } from "./renderer";
import { runSheet } from "./sheet";

const q = new URLSearchParams(location.search);
const N = Number(q.get("n") ?? 8);
const DARK = 1 - Number(q.get("dark") ?? 0.35);
const SHOT = q.has("shot");

const human = (skin: number, cloth: number, hair: number, armor?: string): PartSpec[] => [
  { slot: "legs", pattern: "human/base/legs_{d}_{f}", tint: 0xb0b0c0 },
  { slot: "body", pattern: "human/male/body_{d}", dyes: { skin, cloth } },
  ...(armor ? [{ slot: "chest" as const, pattern: `armor/${armor}/body_{d}`, dyes: { dye: 0x2e86c1 }, noInk: false }] : []),
  { slot: "head", pattern: "human/male/head_0_{d}", dyes: { skin, eyes: 0x4a3020 } },
  { slot: "hair", pattern: "human/male/hair_1_{d}", dyes: { hair } },
];
const goblin = (): PartSpec[] => [
  { slot: "legs", pattern: "human/base/legs_{d}_{f}", tint: 0x4a5a3a },
  { slot: "body", pattern: "human/goblin/body_{d}", dyes: { skin: 0x7a9a4a, cloth: 0x6a4a2a } },
];

async function main() {
  const r = new Renderer({ preference: (q.get("renderer") as "webgpu" | "webgl") ?? "webgl" });
  await r.init();
  if (q.has("sheet")) { await runSheet(r); return; }
  const input = new Input();
  mountTouchControls(input);
  const audio = new GameAudio();
  void audio.loadBank();
  const unlock = () => { audio.unlock(); void audio.playMusic("arena").catch(() => {}); };
  window.addEventListener("keydown", unlock, { once: true });
  window.addEventListener("pointerdown", unlock, { once: true });

  const floorTiles = ["terrain/floor_0", "terrain/floor_1", "terrain/floor_2"];
  const player: FighterView = {
    id: 1, x: 0, y: 0, z: 0, facing: 2, faction: "player", parts: human(0xe0b48a, 0xc0392b, 0x3b2a1a, "apprentice_chest"),
    weapon: { pattern: "weapons/clawband_hammer/weapon_{d}", twoHanded: false, length: 60 },
    size: 1, radius: 14, moving: false, speed: 140, hp: 320, maxHp: 400, flags: {},
    light: { radius: 190, color: 0xffd9a0, intensity: 0.9 },
  };
  const foes: FighterView[] = [];
  for (let i = 0; i < N; i++) {
    const a = (i / N) * Math.PI * 2;
    foes.push({ id: 10 + i, x: Math.cos(a) * 26000 + (i % 3) * 800, y: Math.sin(a) * 14000, z: 0, facing: 4, faction: "enemy", parts: goblin(),
      weapon: { pattern: "weapons/clawband_hammer/weapon_{d}", twoHanded: false, length: 50 }, size: 0.95, radius: 13, moving: true, speed: 100, hp: 60, maxHp: 100, flags: {} });
  }
  const boss: FighterView = { id: 99, x: 8000, y: -14000, z: 0, facing: 2, faction: "boss", parts: human(0x9a7a5a, 0x3a2a4a, 0x1a1a1a, "apprentice_chest"),
    weapon: { pattern: "weapons/grave_knight_greatsword/weapon_{d}", twoHanded: true, length: 90 }, size: 1.7, radius: 30, moving: false, speed: 60, hp: 3200, maxHp: 5000, poise: 0.6, flags: {} };

  let t = 0, swingT = -1, hitT = 0, tick = 0, acc = 0;
  let last = performance.now();
  const frames: number[] = [];
  let lastPoll = input.poll();

  function step(dt: number) {
    const inp = (lastPoll = input.poll());
    const demoWalk = SHOT || (!inp.moveX && !inp.moveY && !q.has("manual"));
    // Player: the keyboard / pad / touch move it; in the unattended demo it walks a circle.
    let mx = inp.moveX, my = inp.moveY;
    if (SHOT) { mx = 0.7; my = 0.3; }
    else if (demoWalk) { mx = Math.cos(t * 0.5); my = Math.sin(t * 0.5); }
    const speed = player.speed * dt * 100;
    if (mx || my) { player.x += mx * speed; player.y += my * speed; player.facing = facingOf(mx, my); player.moving = true; } else player.moving = false;
    player.x = Math.max(-52000, Math.min(52000, player.x)); player.y = Math.max(-30000, Math.min(30000, player.y));
    const events: Snapshot["events"] = [];
    const trigger = (a: Action) => inp.pressed[a];
    if (swingT < 0 && (trigger("normal") || (demoWalk && Math.floor(t * 10) % 18 === 0 && !SHOT))) { swingT = 0; events.push({ type: "sound", name: "swing" }); }
    if (SHOT && swingT < 0) swingT = 0.1 * 0 + 0.0;
    if (swingT >= 0) {
      swingT += dt;
      const total = 0.55;
      const a = swingT / total;
      const sf = 0.3, af = 0.3;
      player.action = a < sf ? { kind: "swing", phase: "startup", t: a, phaseT: a / sf, rung: 2 }
        : a < sf + af ? { kind: "swing", phase: "active", t: a, phaseT: (a - sf) / af, rung: 2 }
        : { kind: "swing", phase: "recovery", t: a, phaseT: Math.min(1, (a - sf - af) / (1 - sf - af)), rung: 2 };
      if (SHOT) { swingT = 0.30 * total + 0.15 * total; }
      if (a >= 1) { swingT = -1; player.action = undefined; hitT = 0; }
      else if (a > sf && hitT === 0) {
        hitT = 1;
        const f = foes[0] ?? boss;
        events.push({ type: "hit", x: f.x, y: f.y, z: 24, amount: 37 + Math.floor(Math.random() * 20), weight: 3, targetId: f.id, element: "physical", crit: Math.random() < 0.3 });
        events.push({ type: "sound", name: "hit", x: f.x / 100, y: f.y / 100 });
      }
    }
    // Foes shamble toward the player.
    for (const f of foes) {
      const dx = player.x - f.x, dy = player.y - f.y, d = Math.hypot(dx, dy);
      if (d > 4500) { f.x += (dx / d) * f.speed * dt * 100 * 0.5; f.y += (dy / d) * f.speed * dt * 100 * 0.5; f.moving = true; f.facing = facingOf(dx, dy); } else f.moving = false;
    }
    boss.facing = facingOf(player.x - boss.x, player.y - boss.y);
    tick++;
    return events;
  }

  function snapshot(events: Snapshot["events"]): Snapshot {
    const cyc = (t % 4) / 4;
    const hud = {
      hp: player.hp, maxHp: player.maxHp, mana: 70, maxMana: 100, superGauge: 0.55, superBars: 2, level: 12, xp01: 0.4,
      slots: Object.fromEntries((["combo", "unique", "s1", "s2", "s3", "super", "dodge"] as const).map((k, i) => [k, { icon: "", cooldown: k === "s2" ? cyc : 0, cost: k.startsWith("s") ? 20 : 0, affordable: k !== "s3", key: input.legend(({ combo: "normal", unique: "unique", s1: "special_1", s2: "special_2", s3: "special_3", super: "super", dodge: "dodge" } as const)[k]) || String(i) }])) as any,
      dodgeCharges: 2, cast: SHOT ? 0.6 : cyc > 0.7 ? (cyc - 0.7) / 0.3 : -1, castName: "Frost Nova",
      boss: { name: "The Gravewarden", hp: boss.hp, maxHp: boss.maxHp, poise: 0.6 }, hint: "Press P to open the chest", gold: 1240,
      party: [{ name: "Mira", hp: 220, maxHp: 300 }],
    };
    return {
      tick, events, hud, cameraTarget: player.id,
      area: { halfWidth: 640, halfHeight: 420, theme: "courtyard", ambient: DARK, floorTiles, floorTint: 0xa89888, fog: undefined,
        walls: [{ x: -640, y: -470, w: 1280, h: 50, height: 60 }] },
      fighters: [player, boss, ...foes],
      projectiles: [{ id: 1, x: player.x + Math.cos(t * 3) * 9000, y: player.y + Math.sin(t * 3) * 5000, z: 24, facing: 0, look: "fire", radius: 9 }],
      ground: [{ id: 1, x: boss.x, y: boss.y, shape: "circle", size: 110, spread: 0, angle: 0, fill: cyc, kind: "danger" },
        { id: 2, x: boss.x, y: boss.y, shape: "cone", size: 220, spread: 0.5, angle: Math.atan2(player.y - boss.y, player.x - boss.x), fill: 1 - cyc, kind: "danger" }],
      props: [
        { id: 1, x: -30000, y: -20000, texture: "terrain/prop_camp_barrel", shadow: true, light: { radius: 150, color: 0xff9a40, intensity: 0.8 } },
        { id: 2, x: 30000, y: 18000, texture: "terrain/prop_boulder_0", shadow: true },
        { id: 3, x: -22000, y: 16000, texture: "terrain/prop_boulder_1", shadow: true },
      ],
    };
  }

  const snap0 = snapshot([]);
  await r.assets.preload(Renderer.textureNames(snap0));
  r.onEvent = (e) => { if (e.type === "sound") audio.play(e.name, e.x !== undefined ? [e.x, e.y ?? 0] : undefined); };

  const loop = (now: number) => {
    const dt = Math.min(0.1, (now - last) / 1000);
    last = now;
    frames.push(dt * 1000);
    if (frames.length > 120) frames.shift();
    t += SHOT ? 0 : dt;
    acc += dt;
    let events: Snapshot["events"] = [];
    if (SHOT) { t = 1.3; events = acc > 0.05 && tick < 1 ? step(0.016) : tick > 0 ? [] : []; if (tick < 1) events = step(0.016); }
    else while (acc >= 1 / 60) { acc -= 1 / 60; events.push(...step(1 / 60)); }
    const s = snapshot(events);
    audio.listener = [player.x / 100, player.y / 100];
    r.render(s, dt);
    if (frames.length % 20 === 0) {
      const avg = frames.reduce((a, b) => a + b, 0) / frames.length;
      document.getElementById("dbg")!.textContent = `${r.app.renderer.name}  ${(1000 / avg).toFixed(0)} fps\nfighters ${r.stats.fighters} sprites ${r.stats.sprites}\ninput ${input.device}  stick ${lastPoll.moveX.toFixed(1)},${lastPoll.moveY.toFixed(1)}`;
      (window as any).__kf = { ready: true, fps: 1000 / avg, stats: r.stats, assets: r.assets.stats() };
    }
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
  (window as any).__kf = { ready: true };
}
main();
