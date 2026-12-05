// Shared by the three mode pages (Open World, Survivor, Battles): the player's fighter from a preset, and the post-processing of a Snapshot
// that the SnapshotBuilder cannot do (it reads the whole sim): dormant and parked fighters are not drawn, the boss bar follows a boss that is awake near the player.
import * as G from "../gd/runtime";
import type { Snapshot } from "../client/contract";

export function presetStats(id: string, level: number): any {
  const s = G.res(`res://data/presets/${id}.tres`).$duplicate();
  s.level = level;
  return s;
}

/** Drops fighters parked far away (a camp that has not come in); keeps the player and the ones within `reach` px, asleep or awake (a sleeping camp stands in view). */
export function visibleSnapshot(snap: Snapshot, sim: any, player: number, reach = 2400): Snapshot {
  const me = sim.fighters[player];
  const near = (f: any) => me ? Math.hypot(f.pos.x - me.pos.x, f.pos.y - me.pos.y) / 100 <= reach : true;
  const keep = new Set<number>();
  sim.fighters.forEach((f: any, i: number) => { if (i === player || near(f)) keep.add(i); });
  const fighters = snap.fighters.filter((f) => keep.has(f.id));
  let hud = snap.hud;
  if (hud) {
    const bosses = fighters.filter((f) => f.faction === "boss" && !f.flags.ko);
    // The boss bar follows the biggest boss in view (a field boss or the god), not a guard that happens to rank as one.
    const b = bosses.filter((o) => Math.hypot(o.x - me.pos.x, o.y - me.pos.y) / 100 <= 1400).sort((a, c) => c.maxHp - a.maxHp)[0];
    const titleOf = (id: number) => { try { return String(sim.fighters[id].stats.title()); } catch { return ""; } };
    hud = { ...hud, boss: b ? { name: titleOf(b.id) || b.name || "", hp: b.hp, maxHp: b.maxHp, poise: b.poise ?? 0 } : undefined };
  }
  const ground = snap.ground.filter((g) => keep.has(g.id));
  return { ...snap, fighters, ground, hud };
}
