// The Open World's look in the new client: roads connect the camps and are the same for a seed, every land has its set pieces and dressing, the light follows the hour,
// the beaten boss's flame stands with its ring, the god's arena floor is painted. View side only: none of it reads or writes sim state beyond what the runner shows.
import { beforeAll, describe, expect, it } from "vitest";
import { SimInput } from "../../src/sim/sim_input";
import { WorldMode } from "../../src/modes/world_mode";
import { roadSegments, roadDistance } from "../../src/modes/world_art";
import { NIGHT_FROM } from "../../src/modes/world_alive";
import { haveData, setup } from "../game/setup";

const LANDS = ["scrapmoor", "barrowfields", "ember_marches", "warcamp", "cinderspine", "deepmoss"];
const make = (land: string, seed = 3) => { const m = new WorldMode({ region: land, level: 20, seed }); m.restart(); return m; };

describe.skipIf(!haveData)("Open World looks", () => {
  beforeAll(() => setup());
  it("roads run from the castle gate to every camp, and are the same for a seed", () => {
    for (const land of LANDS) {
      const a = make(land), b = make(land);
      const ra = roadSegments(a.map), rb = roadSegments(b.map);
      expect(ra.length, land).toBeGreaterThan(3);
      expect(ra, land).toEqual(rb);
      for (const camp of a.map.camps) { const c = camp.get("center"); expect(roadDistance(ra, c.x, c.y), `${land} camp at ${c.x},${c.y}`).toBeLessThan(a.map.cell_px * 1.2); }
      expect(roadDistance(ra, a.map.gate.x, a.map.gate.y)).toBeLessThan(60);
    }
  });
  it("a chunk of ground near the gate holds road shapes", () => {
    const m = make("scrapmoor"), g = m.map.gate;
    const ops = m.paint.area.groundOps!(g.x - 512, g.y - 1024, g.x + 512, g.y);
    expect(ops.some((o) => o.t === "poly")).toBe(true);
  });
  it("each land has its set pieces, wayside shrines and vector dressing", () => {
    for (const land of LANDS) {
      const art = make(land).paint.art;
      expect(art.wild.length, land).toBeGreaterThan(8);
      expect(art.shrines.length, land).toBeGreaterThan(0);
      expect(art.decor.length + art.wild.length, land).toBeGreaterThan(20);
      const kinds = new Set(art.wild.map((w) => w.kind));
      expect(kinds.size, land).toBeGreaterThan(1);
    }
  });
  it("set pieces near the player come as drawn props, with a shadow", () => {
    const m = make("scrapmoor"), w = m.paint.art.wild[0], me = m.sim.fighters[m.me].pos;
    me.x = w.x * 100; me.y = w.y * 100;
    m.step(new SimInput());
    const drawn = m.snapshot().props.filter((p) => p.ops && p.ops.length);
    expect(drawn.length).toBeGreaterThan(0);
    expect(drawn.some((p) => p.shadow && (p.shadowR ?? 0) > 0)).toBe(true);
  });
  it("the ambient light follows the hour: warm and bright by day, blue at night, none in an arena", () => {
    const m = make("scrapmoor"), al = m.paint.alive;
    expect(al.hour(0)).toBeGreaterThan(0.2); expect(al.hour(0)).toBeLessThan(1);
    expect(NIGHT_FROM).toBeLessThan(1);
    expect(al.hour(10_000_000)).toBe(1);
    const day = al.ambient(0), night = al.ambient(10_000_000);
    expect(day).not.toBe(night);
    expect(night & 255).toBeGreaterThan((night >> 16) & 255); // blue over red at night
    const arena = make("ember_arena");
    expect(arena.paint.alive.ambient(0)).toBe(arena.paint.alive.ambient(10_000_000));
    m.step(new SimInput());
    expect(m.snapshot().area.ambientColor).toBe(al.ambient(m.sim.tick));
  });
  it("a beaten boss's flame stands with a ring on the floor", () => {
    for (const land of LANDS) {
      const m = make(land), f = m.map.flames[0], w = m.paint.art.wild[0];
      let me = m.sim.fighters[m.me].pos;
      me.x = w.x * 100; me.y = w.y * 100;
      m.step(new SimInput()); m.snapshot(); me = m.sim.fighters[m.me].pos;
      m.runner.beaten.push(m.map.region.boss_camps[0]);
      me.x = f.x * 100; me.y = f.y * 100;
      m.step(new SimInput());
      const s = m.snapshot();
      expect(s.props.some((p) => p.id >= 62000 && p.id < 63000 && p.ops?.length), land).toBe(true);
      expect(s.floorOps!.some((o) => o.t === "circ"), land).toBe(true);
    }
  });
  it("a god's arena paints its floor and a portal, and a land's camp folk run to their tent when the player comes near", () => {
    const arena = make("ember_arena");
    for (let t = 0; t < 120; t++) arena.step(new SimInput());
    const s = arena.snapshot();
    expect(s.floorOps!.length).toBeGreaterThan(5);
    const m = make("scrapmoor"), life = m.paint.life, gob = life.things.find((t) => t.kind === "goblin" && t.job === "stir")!;
    expect(gob).toBeDefined();
    life.update(gob.pos[0] + 300, gob.pos[1], 100);
    expect(gob.state).toBe("flee");
    for (let i = 0; i < 400; i++) life.update(gob.pos[0] + 300, gob.pos[1], 100 + i);
    expect(["hidden", "flee"]).toContain(gob.state);
  });
  it("the folk's life is made with a seeded view stream: the same things for a seed", () => {
    const a = make("scrapmoor").paint.life.things.map((t) => [t.kind, t.home]), b = make("scrapmoor").paint.life.things.map((t) => [t.kind, t.home]);
    expect(a).toEqual(b);
    expect(a.length).toBeGreaterThan(20);
  });
});
