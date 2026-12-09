// A playable solo fight in the browser: the real TypeScript sim, the SnapshotBuilder, and the PixiJS client.
// play.html?class=barbarian_war_hammer&foes=6&level=12&race=troll   (keyboard, pad and touch; Esc restarts the wave)
// Data comes from build/data/bundle.json.gz (npm run data && node tools/bundle_data.mjs). View-side only: inputs go in as SimInput.
import * as G from "../gd/runtime";
import { CombatSim } from "../sim/combat_sim";
import { DungeonRunner } from "../sim/dungeon_runner";
import { SimInput } from "../sim/sim_input";
import { WeaponPicks } from "../sim/weapon_picks";
import { SnapshotBuilder } from "../view/snapshot";
import { bootData } from "./boot";
import { GameAudio, wakeOnPress } from "./audio";
import type { ClientInput, Snapshot } from "./contract";
import { Input, mountTouchControls } from "./input";
import { startPreset } from "../modes/registry";
import { toSimInput } from "./sim_input";
import { lookOf } from "./look";
import { Renderer } from "./renderer";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;
const say = (t: string) => { status.textContent = t; status.style.display = t ? "block" : "none"; };

async function main() {
  say("Loading the game data...");
  await bootData();

  const r = new Renderer({ preference: (q.get("renderer") as "webgpu" | "webgl") ?? "webgl", viewHeight: Number(q.get("view") ?? 560) });
  await r.init();
  const input = new Input();
  mountTouchControls(input);
  const audio = new GameAudio();
  void audio.loadBank();
  wakeOnPress(audio);
  r.onEvent = (e) => {
    if (e.type === "sound") audio.play(e.name, e.x !== undefined ? [e.x, e.y ?? 0] : undefined);
    else if (e.type === "cue") { audio.playCue(e); if (e.sound.startsWith("hit_") || e.sound.startsWith("swing_")) audio.setFighting(true); }
  };

  const klass = startPreset(q);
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
    // ?boss=orc_warchief&race=orc puts that boss unit on the floor (to look at its floor and sky effects).
    const bosses = (q.get("boss") ?? "").split(",").filter(Boolean);
    if (bosses.length) {
      bosses.forEach((id, k) => sim.add_fighter(DungeonRunner.soldier_stats(G.res(`res://data/races/${race}.tres`), id, foeLevel, k, true, false), new G.V2i(300 + k * 200, k * 120), 4));
      return;
    }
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
    // ?unique=N plays the weapon family's N-th Unique (1 or 2: the Weapon Master's second and third picks).
    const un = Number(q.get("unique") ?? 0);
    if (un > 0) s.weapon = WeaponPicks.baked(s.weapon, 0, un);
    // ?special=flying_knee,axe_kick puts those Skills on the slots (to look at a move).
    const sp = (q.get("special") ?? "").split(",").filter(Boolean);
    if (sp.length) { s.specials = sp.map((id) => G.res(`res://data/specials/${id}.tres`)); s.infinite_specials = true; }
    // ?super=hunts_end puts that Super on the slot (the Super gauge starts full: see `fillSuper` in the page's script).
    const su = (q.get("super") ?? "").split(",").filter(Boolean);
    if (su.length) s.supers = su.map((id) => G.res(`res://data/supers/${id}.tres`));
    // ?gearlevel=N puts every worn piece at +N (to look at the shine from +3, the glow from +6 and the sparks from +10).
    const gl = Number(q.get("gearlevel") ?? 0);
    if (gl > 0) for (const slot of ["helm", "gloves", "chest", "pants", "weapon"]) if (s[slot]) { s[slot] = s[slot].$duplicate(); s[slot].gear_level = gl; }
    sim.add_fighter(s, new G.V2i(-300, 0), 0);
    (window as any).__play = { sim: () => sim, renderer: r, snap: () => snap };
    wave = 0;
    spawnWave();
  }
  start();
  say("");

  let last = performance.now(), acc = 0, snap: Snapshot | null = null;
  // ?hold=1: the page steps only when asked (tools/anim_strip.mjs shoots a move tick by tick; a headless tab draws too few frames to see one):
  // __play.step(ticks, ["normal"], [moveX, moveY]) presses those buttons on the first tick, holds the direction, and draws every tick.
  const held = q.has("hold");
  if (held) (window as any).__kf = { ready: true };
  if (held) (window as any).__step = (ticks: number, press: string[] = [], move: [number, number] = [0, 0]) => {
    for (let k = 0; k < ticks; k++) {
      const names = k === 0 ? press : [];
      const flags = (on: string[]) => Object.fromEntries(["normal", "unique", "dodge", "special_1", "special_2", "special_3", "super"].map((a) => [a, on.includes(a)]));
      const inp = { moveX: move[0], moveY: move[1], held: flags(press), pressed: flags(names) } as unknown as ClientInput;
      sim.step(sim.fighters.map((_: any, i: number) => (i === 0 ? toSimInput(inp, !!sim.fighters[0].stats.weapon?.shield) : new SimInput())));
      snap = builder.build(sim);
      r.render(snap, 1 / 60);
    }
    return sim.tick;
  };
  const loop = (now: number) => {
    const dt = Math.min(0.1, (now - last) / 1000);
    last = now;
    acc += held ? 0 : dt;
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
    if (snap && !held) {
      // A wave is cleared when only the player's team is left.
      if (sim.fighters.every((f: any, i: number) => i === 0 || f.stats.team === 0 || f.health_milli <= 0) && sim.tick % 60 === 0) spawnWave();
      const s = { ...snap, events: steps ? events : [] };
      s.hud = s.hud && { ...s.hud, hint: `Wave ${wave}${input.device === "keyboard" ? "   Esc: restart" : input.device === "gamepad" ? "   Start: restart" : ""}` };
      audio.listener = [snap.fighters[0].x / 100, snap.fighters[0].y / 100];
      r.render(s, dt);
      (window as any).__kf = { ready: true, tick: sim.tick, wave, hp: snap.fighters[0].hp, foes: snap.fighters.length - 1, fps: 1 / Math.max(dt, 1e-3), stats: r.stats };
    }
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
}
main().catch((e) => { say(String(e?.stack ?? e)); console.error(e); });
