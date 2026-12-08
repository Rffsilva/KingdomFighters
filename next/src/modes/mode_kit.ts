// Shared by the three mode pages (Open World, Survivor, Battles): the player's fighter from a preset, and the post-processing of a Snapshot
// that the SnapshotBuilder cannot do (it reads the whole sim): dormant and parked fighters are not drawn, the boss bar follows a boss that is awake near the player.
import * as G from "../gd/runtime";
import type { BossBarView, Snapshot } from "../client/contract";
import { backHref } from "../client/back";
import { TOUCH_LIVE_EVENT, isCoarse, touchLive } from "../client/touch_layout";

export function presetStats(id: string, level: number): any {
  const s = G.res(`res://data/presets/${id}.tres`).$duplicate();
  s.level = level;
  return s;
}

/** Drops fighters parked far away (a camp that has not come in); keeps the player and the ones within `reach` px, asleep or awake (a sleeping camp stands in view). */
export function visibleSnapshot(snap: Snapshot, sim: any, player: number, reach = 2400, arena = false): Snapshot {
  const me = sim.fighters[player];
  const near = (f: any) => me ? Math.hypot(f.pos.x - me.pos.x, f.pos.y - me.pos.y) / 100 <= reach : true;
  const keep = new Set<number>();
  sim.fighters.forEach((f: any, i: number) => { if (i === player || near(f)) keep.add(i); });
  const fighters = snap.fighters.filter((f) => keep.has(f.id));
  let hud = snap.hud;
  if (hud) {
    const reachOf = (o: any) => Math.hypot(o.x - me.pos.x, o.y - me.pos.y) / 100 <= (arena ? Infinity : 1400);
    // The bars the builder made (phases, portrait, Ward, Molt, a god's trim) follow the biggest boss in view (a field boss or the god), not a guard that happens to rank as one.
    const bars = (hud as { bossBars?: Record<number, BossBarView> }).bossBars ?? {};
    const titleOf = (id: number) => { try { return String(sim.fighters[id].stats.title()); } catch { return ""; } };
    const barOf = (o: any): BossBarView => bars[o.id] ?? { name: titleOf(o.id) || o.name || "", hp: o.hp, maxHp: o.maxHp, poise: o.poise ?? 0 };
    const near = fighters.filter((f) => f.faction === "boss" && !f.flags.ko && !f.marks?.dormant && reachOf(f)).sort((a, c) => c.maxHp - a.maxHp);
    const first = near[0] ?? fighters.filter((f) => f.faction === "boss" && !f.flags.ko && reachOf(f)).sort((a, c) => c.maxHp - a.maxHp)[0];
    const rest = near.filter((o) => o !== first);
    hud = { ...hud, boss: first ? barOf(first) : undefined, moreBosses: rest.length ? rest.map(barOf) : undefined };
  }
  const ground = snap.ground.filter((g) => keep.has(g.id));
  return { ...snap, fighters, ground, hud };
}

/** A small thumb button for an action the phone's button ring has no place for (Battles' order, the Open World's map). Top left, shown only on a touch screen
 * while a scene's HUD is live; `null` elsewhere (no page, a mouse and keyboard). Call `remove()` when the mode ends. */
export function touchButton(label: string, onTap: () => void): { remove(): void } | null {
  if (typeof document === "undefined" || !isCoarse()) return null;
  const el = document.createElement("button");
  el.textContent = label;
  el.dataset.touchAction = label;
  el.style.cssText = "position:fixed;left:calc(14px + env(safe-area-inset-left));top:calc(12px + env(safe-area-inset-top));z-index:6;min-width:64px;height:44px;padding:0 14px;border-radius:10px;border:2px solid #e8b84a99;background:#1a1418cc;color:#ecdfc4;font:600 15px Cinzel,Georgia,serif;touch-action:none;user-select:none;-webkit-user-select:none";
  const live = () => { el.style.display = touchLive.on ? "block" : "none"; };
  live();
  const tap = (e: Event) => { e.preventDefault(); onTap(); };
  el.addEventListener("pointerdown", tap);
  window.addEventListener(TOUCH_LIVE_EVENT, live);
  document.body.append(el);
  return { remove: () => { window.removeEventListener(TOUCH_LIVE_EVENT, live); el.remove(); } };
}

/** The result card's way out: "Back to the castle" when a courtyard door brought the player here, else "Back" (to the title). */
export const backLabel = (): string => (backHref() === "kingdom.html" ? "Back to the castle" : "Back");
