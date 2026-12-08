// Boss floor and sky effects as data (arena_view.gd `_draw_boss_rework_floor`, `_draw_burning_floor`, `_draw_rubble`, `_draw_blizzard`, `_draw_veils`,
// `_draw_whispers`, `_draw_clutch_helpers`, `_draw_gate_slab`): read from the sim after a step, drawn by client/boss_look.ts. View only: never writes the sim.
// Positions are ground px (sim units / 100); the painter squashes y by Y_SCALE.
import { BossRules } from "../sim/boss_rules";
import { FighterState } from "../sim/fighter_state";
import { Facing } from "../sim/facing";
import type { BossFx } from "../client/boss_look";

const GATE_BUFF = "siege_gate";
const KO = FighterState.Status.KO;

/** Everything a boss fight paints on the floor and in the air; undefined when no boss effect is on (so a quiet floor costs nothing). */
export function bossFx(sim: any, player: number): BossFx | undefined {
  const out: BossFx = { tick: sim.tick, hunts: [], heats: [], floors: [], rings: [], raised: [], walls: [], gates: [], helpers: [], whispers: [], focus: { x: 0, y: 0 } };
  let any = false;
  const g = (p: any): [number, number] => [p.x / 100, p.y / 100];
  const me = sim.fighters[player];
  if (me) out.focus = { x: me.pos.x / 100, y: me.pos.y / 100 };
  for (const f of sim.fighters) {
    if (f.status === KO) continue;
    const unit = f.stats.unit;
    if (f.buff && f.buff.id === GATE_BUFF) {
      const size = f.stats.size_percent() / 100;
      out.gates.push({ x: f.pos.x / 100, y: f.pos.y / 100, dx: Facing.VECTORS[f.facing].x / Facing.SCALE, dy: Facing.VECTORS[f.facing].y / Facing.SCALE, size });
      any = true;
    }
    if (!unit) continue;
    if (unit.id === "dragon_egg" || unit.id === "frost_crystal" || unit.id === "forge_anvil") {
      let charge = 0;
      if (unit.id === "forge_anvil" && f.status === FighterState.Status.ACTION && f.action && f.action_tick < f.action.startup) charge = f.action_tick / Math.max(1, f.action.startup);
      out.helpers.push({ kind: unit.id === "dragon_egg" ? "egg" : unit.id === "frost_crystal" ? "crystal" : "anvil", x: f.pos.x / 100, y: f.pos.y / 100, charge });
      any = true;
    }
    if (unit.hunts && f.hunt_index >= 0 && f.hunt_index < sim.fighters.length) { const [x, y] = g(sim.fighters[f.hunt_index].pos); out.hunts.push({ x, y }); any = true; }
    if (unit.heat_max > 0 && f.boss_heat > 0) { const [x, y] = g(f.pos); out.heats.push({ x, y, share: f.boss_heat / unit.heat_max }); any = true; }
    if (f.floor_on) {
      const warn = unit.floor_warn_seconds * 60;
      const burns = BossRules.floor_burns(f);
      const share = burns ? 1 : Math.min(1, Math.max(0, f.floor_ticks / Math.max(1, warn))) * (0.45 + 0.2 * Math.sin(sim.tick * 0.3));
      const [cx, cy] = g(f.floor_center);
      const spots: [number, number][] = [];
      for (const s of BossRules.floor_spots(f)) spots.push(g(s));
      out.floors.push({ look: unit.floor_dry ? "dry" : unit.floor_look === "frost" ? "frost" : "embers", share, cx, cy, safe: unit.floor_island_px, spots });
      any = true;
    }
    const ring = BossRules.ring_radius_px(f);
    if (ring > 0) { const [x, y] = g(f.ring_center); out.rings.push({ x, y, r: ring }); any = true; }
    if (f.raised) { const [x, y] = g(f.pos); out.raised.push({ x, y }); any = true; }
    if (unit.blizzard_phase > 0 && f.boss_phase >= unit.blizzard_phase && !f.dormant) { out.blizzard = true; any = true; }
    if (unit.veil_phase > 0 && f.boss_phase >= unit.veil_phase && !f.dormant) { out.veil = true; any = true; }
    if (!f.dormant && BossRules.unbound(f)) { out.unbound = true; any = true; }
    if (!f.dormant) {
      const line = BossRules.whisper_of(f);
      if (line) {
        const grow = Math.min(1, Math.max(0, f.action_tick / 12));
        for (const d of BossRules.whisperers(sim, f)) { const [x, y] = g(d.pos); out.whispers.push({ x, y, text: `“${line}…”`, grow }); any = true; }
      }
    }
  }
  for (const [list, kind] of [[sim.ice_walls, "ice"], [sim.rubble, "rubble"]] as const) {
    const n = list.$size();
    for (let k = 0; k + 4 < n; k += 5) { out.walls.push({ kind, x: list[k], y: list[k + 1], w: list[k + 2], h: list[k + 3], life: list[k + 4], k }); any = true; }
  }
  return any ? out : undefined;
}
