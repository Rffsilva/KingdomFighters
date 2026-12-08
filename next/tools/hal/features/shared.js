// Helpers the features share.
export const CLASSES = ["barbarian", "gladiator", "crusader", "druid", "wizard", "scholar", "cleric", "monk", "ranger", "assassin"];
export const SAVE_KEY = "kf.next.save.v2";
/** The active character of the browser save: level, xp, gold. */
export const saved = (p) => p.evaluate((k) => { try { const d = JSON.parse(localStorage.getItem(k)); const sh = d.slots[d.active]; return { level: sh.level, xp: sh.xp ?? 0, gold: d.chest?.gold ?? 0, name: sh.name, chest: JSON.stringify(d.chest ?? null).length, slots: d.slots.filter(Boolean).length, active: d.active }; } catch { return null; } }, SAVE_KEY);
/** A real press of Interact (P on the keyboard). */
export const interact = async (p) => { await p.keyboard.down("KeyP"); await p.waitForTimeout(140); await p.keyboard.up("KeyP"); await p.waitForTimeout(350); };
export const menu = (p) => p.evaluate(() => window.__hal.menu());
export const closeMenus = async (p) => { await p.evaluate(() => window.__shell?.menu.closeAll()); await p.waitForTimeout(150); };
/** Plays the floor the page is on until the chest is opened or the fighter falls. Returns the last state plus `summary`. */
export const RANGED = new Set(["wizard", "scholar", "cleric", "ranger"]);
export async function playFloor(t, p, { budget = 150, style = "melee" } = {}) {
  let st = null, same = 0, last = "";
  const t0 = Date.now();
  while (Date.now() - t0 < budget * 1000) {
    st = await p.evaluate((s) => window.__hal.fight(600, s), style);
    if (st.err || st.outcome === "fell" || st.atChest) break;
    // Nothing moved for five game minutes (no kill, no room, no step): Hal is stuck, or the floor is.
    const now = `${st.kills} ${st.rooms} ${st.pos} ${st.foes}`;
    same = now === last ? same + 1 : 0; last = now;
    if (same >= 30) break;
  }
  if (st?.inWall) t.warn(`a monster stood inside a wall at tile ${st.inWall} (pushed there, most likely): Hal fought it from the nearest floor`);
  if (st?.wallBox) t.warn(`a body went a whole tile into the walls in one tick: ${JSON.stringify(st.wallBox)}`);
  if (st && !st.err && st.outcome !== "fell" && !st.atChest) {
    st.stall = await p.evaluate(() => { const sc = window.__kingdom.scene, me = sc.sim.fighters[0]; return { seed: Number(sc.run.seed_value), theme: String(sc.run.theme?.id ?? ""), floor: Number(sc.run.floor_number?.() ?? 0), target: sc.__tkey, pushing: !!sc.__push,
      foes: sc.sim.fighters.filter((f, k) => k > 0 && f.health_milli > 0 && f.stats.team !== me.stats.team).map((f) => [Math.round(f.pos.x / 100), Math.round(f.pos.y / 100), f.__halFar ? "given up" : "", f.dormant ? "asleep" : ""].join(" ")).slice(0, 6) }; });
    await t.shot(p, "stuck_" + st.stall.theme + "_" + st.stall.seed);
  }
  if (st?.atChest) {
    await p.evaluate(() => { for (let i = 0; i < 40; i++) window.__kingdom.step(new window.__hal.SI()); window.__hal.interact(5); });
    await p.waitForTimeout(400);
    st.summary = await p.evaluate(() => { const s = window.__kingdom.summary; return s && { xp: s.xp, levels: s.levels, gold: s.gold, items: s.items, first: s.first }; });
  }
  return st;
}
