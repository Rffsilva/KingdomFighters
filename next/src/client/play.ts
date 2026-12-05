// A playable solo fight in the browser: the real TypeScript sim, the SnapshotBuilder, and the PixiJS client.
// play.html?class=barbarian_war_hammer&foes=6&level=12&race=troll   (keyboard, pad and touch; Esc restarts the wave)
// Data comes from build/data/bundle.json.gz (npm run data && node tools/bundle_data.mjs). View-side only: inputs go in as SimInput.
import * as G from "../gd/runtime";
import { installData } from "../gd/data";
import { CLASSES } from "../sim/_registry";
import { GAME_CLASSES } from "../game/_registry";
import { installGameExternals } from "../game/externals";
import { CombatSim } from "../sim/combat_sim";
import { DungeonRunner } from "../sim/dungeon_runner";
import { SimInput } from "../sim/sim_input";
import { SnapshotBuilder } from "../view/snapshot";
import { GameAudio } from "./audio";
import type { ClientInput, Snapshot } from "./contract";
import { Input, mountTouchControls } from "./input";
import { facingOf } from "./iso";
import { lookOf } from "./look";
import { Renderer } from "./renderer";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;
const say = (t: string) => { status.textContent = t; status.style.display = t ? "block" : "none"; };

async function loadBundle(): Promise<{ res: Record<string, any>; text: Record<string, string> }> {
  const r = await fetch("bundle/bundle.json.gz");
  if (!r.ok) throw new Error("no data bundle: run `npm run data && node tools/bundle_data.mjs` in next/");
  const stream = r.body!.pipeThrough(new DecompressionStream("gzip"));
  return JSON.parse(await new Response(stream).text());
}

/** The sim's SimInput from what the player pressed this frame. Moves follow the stick (8 directions, like the Godot game). */
function toSimInput(inp: ClientInput, shield: boolean): SimInput {
  const s = new SimInput();
  s.move_dir = facingOf(inp.moveX, inp.moveY);
  s.normal = inp.pressed.normal;
  s.unique = inp.pressed.unique;
  s.defense_held = shield && inp.held.unique;
  s.dodge = inp.pressed.dodge;
  s.special_1 = inp.pressed.special_1; s.special_2 = inp.pressed.special_2; s.special_3 = inp.pressed.special_3;
  s.special_1_held = inp.held.special_1; s.special_2_held = inp.held.special_2; s.special_3_held = inp.held.special_3;
  s.super_move = inp.pressed.super; s.super_held = inp.held.super;
  return s;
}

async function main() {
  say("Loading the game data...");
  const bundle = await loadBundle();
  installData("", { ...CLASSES, ...GAME_CLASSES }, (rel) => bundle.res[rel]);
  installGameExternals((p) => bundle.text[p] ?? null);

  const r = new Renderer({ preference: (q.get("renderer") as "webgpu" | "webgl") ?? "webgl", viewHeight: Number(q.get("view") ?? 560) });
  await r.init();
  const input = new Input();
  mountTouchControls(input);
  const audio = new GameAudio();
  void audio.loadBank();
  const unlock = () => { audio.unlock(); };
  window.addEventListener("keydown", unlock, { once: true });
  window.addEventListener("pointerdown", unlock, { once: true });
  r.onEvent = (e) => { if (e.type === "sound") audio.play(e.name, e.x !== undefined ? [e.x, e.y ?? 0] : undefined); };

  const klass = q.get("class") ?? "barbarian_war_hammer";
  const foes = Number(q.get("foes") ?? 6);
  const foeLevel = Number(q.get("level") ?? 12);
  const race = q.get("race") ?? "troll";
  const builder = new SnapshotBuilder({
    player: 0,
    look: lookOf,
    keys: undefined,
    area: () => ({ halfWidth: 640, halfHeight: 420, theme: "plain", ambient: 0.92, floorTiles: ["terrain/floor_slab_0", "terrain/floor_slab_1", "terrain/floor_slab_2"], floorTint: 0xa89888, walls: [] }),
  });

  let sim: any;
  let wave = 0;
  function spawnWave() {
    wave++;
    const n = foes + wave - 1;
    for (let k = 0; k < n; k++) {
      const a = (k / n) * Math.PI * 2;
      const stats = DungeonRunner.soldier_stats(G.res(`res://data/races/${race}.tres`), k % 4 === 3 ? "champion" : "grunt", foeLevel + wave - 1, k, true, false);
      sim.add_fighter(stats, new G.V2i(Math.round(Math.cos(a) * 420), Math.round(Math.sin(a) * 260)), 4);
    }
  }
  function start() {
    sim = new CombatSim(G.res("res://data/sim_config.tres"), 12345);
    const s = G.res(`res://data/presets/${klass}.tres`).$duplicate();
    s.team = 0;
    s.level = Number(q.get("mylevel") ?? 30);
    sim.add_fighter(s, new G.V2i(-300, 0), 0);
    wave = 0;
    spawnWave();
  }
  start();
  say("");

  let last = performance.now(), acc = 0, snap: Snapshot | null = null;
  const loop = (now: number) => {
    const dt = Math.min(0.1, (now - last) / 1000);
    last = now;
    acc += dt;
    const inp = input.poll();
    if (inp.pressed.reset || inp.pressed.menu) { start(); acc = 0; }
    const events: Snapshot["events"] = [];
    let steps = 0;
    while (acc >= 1 / 60 && steps < 4) {
      acc -= 1 / 60; steps++;
      const inputs = sim.fighters.map((_: any, i: number) => (i === 0 ? toSimInput(inp, !!sim.fighters[0].stats.weapon?.shield) : new SimInput()));
      sim.step(inputs);
      const s = builder.build(sim);
      events.push(...s.events);
      snap = s;
    }
    if (steps === 4) acc = 0;
    if (snap) {
      // A wave is cleared when only the player's team is left.
      if (sim.fighters.every((f: any, i: number) => i === 0 || f.stats.team === 0 || f.health_milli <= 0) && sim.tick % 60 === 0) spawnWave();
      const s = { ...snap, events: steps ? events : [] };
      s.hud = s.hud && { ...s.hud, hint: `Wave ${wave}   Esc: restart` };
      audio.listener = [snap.fighters[0].x / 100, snap.fighters[0].y / 100];
      r.render(s, dt);
      (window as any).__kf = { ready: true, tick: sim.tick, wave, hp: snap.fighters[0].hp, foes: snap.fighters.length - 1, fps: 1 / Math.max(dt, 1e-3), stats: r.stats };
    }
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
}
main().catch((e) => { say(String(e?.stack ?? e)); console.error(e); });
