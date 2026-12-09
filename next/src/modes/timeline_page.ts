// The Timeline Manager's page (scripts/game/timeline_manager.gd; rules in WorldTimeline): every Open World land on one band with a
// tile per field boss (lit brazier = beaten, press to make it stand again) and the great clock, which rewinds the whole land on a
// second press. Rewinding is free; quest progress and a god's title are kept.
import { WorldRun } from "../game/world_run";
import { WorldTimeline } from "../game/world_timeline";
import { h, icon } from "../ui/dom";
import type { Screen } from "../ui/stack";
import "../ui/review_b.css";

export interface YardView { id: string; name: string; beaten: boolean; portrait: string }
export interface LandView { id: string; name: string; levels: [number, number]; emblem: string; yards: YardView[]; canRewind: boolean }
export interface TimelineView { lands: LandView[]; rewind(land: string, yard: string): boolean; rewindLand(land: string): number }

/** The lands in level order with their yards, read fresh from `sheet` each time; the two actions save through `save`. */
export function timelineData(sheet: any, save: () => void): TimelineView {
  const region = (id: string) => [...WorldRun.zones_by_level()].find((r: any) => String(r.id) === id);
  return {
    get lands() {
      return [...WorldRun.zones_by_level()].filter((r: any) => [...r.boss_camps].length > 0).map((r: any): LandView => ({
        id: String(r.id), name: String(r.name).replace(/^The /, ""), levels: [Number(r.levels.x), Number(r.levels.y)], emblem: `menu/land_${r.id}`,
        yards: [...WorldTimeline.yards(sheet, r)].map((y: any) => ({ id: String(y.get("id")), name: String(WorldRun.boss_name(r, y.get("id"))), beaten: !!y.get("beaten"), portrait: `bosses/${r.unit_prefix}${y.get("id")}` })),
        canRewind: !!WorldTimeline.can_rewind_region(sheet, r),
      }));
    },
    rewind(land, yard) {
      const r = region(land);
      const id = r ? [...r.boss_camps].find((c: any) => String(c) === yard) : undefined;
      if (id === undefined || !WorldTimeline.rewind(sheet, r, id)) return false;
      save();
      return true;
    },
    rewindLand(land) {
      const r = region(land), n = r ? Number(WorldTimeline.rewind_region(sheet, r)) : 0;
      if (n > 0) save();
      return n;
    },
  };
}

export function timelineScreen(d: TimelineView): Screen {
  const el = h("div.col", { style: { gap: "6px", minWidth: "min(620px, 100%)", maxHeight: "58vh", overflowY: "auto" } });
  const info = h("div.small", { style: { minHeight: "1.4em" } }, "");
  // The detail card on the right: the focused boss's portrait, its land, its name and a state chip.
  const detail = h("div.tl-detail", { "data-k": "detail" });
  const showYard = (l: LandView, y: YardView) => detail.replaceChildren(icon(y.portrait, "pt"), h("div.nm", null, y.name), h("div.small.muted", { style: { display: "flex", alignItems: "center", gap: "6px" } }, icon(l.emblem, "sm"), `${l.name}, level ${l.levels[0]} to ${l.levels[1]}`),
    h("span.state-chip", { style: { color: y.beaten ? "#f6e3a1" : "#ecdfc4" } }, y.beaten ? "Fallen" : "Standing"), icon(y.beaten ? "menu/brazier_lit" : "menu/brazier_cold", "sm"));
  const showClock = (l: LandView) => detail.replaceChildren(icon("menu/great_clock", "pt"), h("div.nm", null, "The great clock"), h("div.small.muted", { style: { display: "flex", alignItems: "center", gap: "6px" } }, icon(l.emblem, "sm"), l.name),
    h("span.state-chip", null, l.canRewind ? "Ready" : "Nothing fallen"));
  let pending = "", focus = "", quiet = false;
  let disarm: ReturnType<typeof setTimeout> | null = null;
  const clearArm = () => { if (disarm) clearTimeout(disarm); disarm = null; };
  // "Press again" is only good while the clock tile has the focus and for 3 seconds: the tile is reset in place (no redraw, the focus stays).
  const unarm = () => {
    if (!pending) return;
    const b = el.querySelector<HTMLElement>(`[data-clock="${pending}"]`);
    pending = ""; clearArm();
    if (b) { b.style.borderColor = ""; const t = b.querySelector(".lvl"); if (t) t.textContent = "all"; }
    info.textContent = "";
  };
  const draw = (keep = false) => {
    const lands = d.lands;
    el.replaceChildren(...lands.map((l) => h("div.row", { style: { alignItems: "center", gap: "8px", flexWrap: "wrap" } },
      h("div.row", { style: { flex: "0 0 210px", alignItems: "center", gap: "8px" } }, icon(l.emblem, "lg"), h("div.col", { style: { gap: "2px" } }, h("b.small", null, l.name), h("span.muted.small", null, `Level ${l.levels[0]} to ${l.levels[1]}`))),
      ...l.yards.map((y) => h("button.tile" + (y.beaten ? ".r-rare" : ""), { "data-f": true, "data-yard": `${l.id}/${y.id}`, title: y.name, style: { color: "inherit", position: "relative", opacity: y.beaten ? "1" : "0.55" },
        onmouseenter: () => showYard(l, y), onfocus: () => { showYard(l, y); if (!quiet) info.textContent = y.beaten ? `${y.name} has fallen. Press to turn back its yard: it stands again with a full chest.` : `${y.name} still stands.`; },
        onclick: () => { pending = ""; focus = `${l.id}/${y.id}`; info.textContent = d.rewind(l.id, y.id) ? `${y.name} stands again.` : `${y.name} still stands: nothing to turn back.`; draw(true); } },
        icon(y.portrait, "lg"), Object.assign(icon(y.beaten ? "menu/brazier_lit" : "menu/brazier_cold"), { style: "position:absolute;right:2px;bottom:2px;width:22px;height:22px" }))),
      h("button.tile", { "data-f": true, "data-clock": l.id, title: `Great clock: ${l.name}`, "aria-disabled": l.canRewind ? null : "true", style: { color: "inherit", opacity: l.canRewind ? "1" : "0.4", borderColor: pending === l.id ? "var(--grace)" : "" },
        onmouseenter: () => showClock(l), onfocus: () => { showClock(l); if (!quiet && pending !== l.id) info.textContent = l.canRewind ? `The great clock turns back all of ${l.name}: every boss stands again.` : `Nothing has fallen in ${l.name} yet.`; },
        onclick: () => {
          focus = `clock:${l.id}`;
          clearArm();
          if (!l.canRewind) { pending = ""; info.textContent = `Nothing has fallen in ${l.name} yet: nothing to turn back.`; draw(true); return; }
          if (pending !== l.id) { pending = l.id; disarm = setTimeout(unarm, 3000); info.textContent = `Press again to turn back all of ${l.name}.`; }
          else { pending = ""; const n = d.rewindLand(l.id); info.textContent = `${l.name} is turned back: ${n} ${n === 1 ? "boss stands" : "bosses stand"} again.`; }
          draw(true);
        } },
        icon("menu/great_clock", "lg"), h("span.lvl", null, pending === l.id ? "again?" : "all")))));
    if (keep) refocus();
  };
  // After a press the rows are rebuilt: the focus goes back on the same tile (or the first one that can take it).
  function refocus() {
    const sel = focus.startsWith("clock:") ? `[data-clock="${focus.slice(6)}"]` : `[data-yard="${focus}"]`;
    const b = el.querySelector<HTMLButtonElement>(sel);
    quiet = true; // the line that says what just happened stays
    (b && !b.disabled ? b : el.querySelector<HTMLButtonElement>("button:not([disabled])"))?.focus();
    quiet = false;
  }
  el.addEventListener("focusin", (e) => { const t = e.target as HTMLElement; if (pending && !quiet && t.getAttribute("data-clock") !== pending) unarm(); });
  draw();
  const first = d.lands[0];
  if (first?.yards[0]) showYard(first, first.yards[0]);
  return { title: "The Timeline Manager", el: h("div.col", { style: { gap: "8px" } }, h("div.tl-wrap", null, el, detail), info, h("div.muted.small", null, "Turning back is free. Quests and a god's title are kept.")), hints: [{ key: "A", label: "Turn back" }, { key: "B", label: "Back" }] };
}
