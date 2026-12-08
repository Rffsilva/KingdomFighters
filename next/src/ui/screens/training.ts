// The Training Room's options (port of scripts/game/training_menu.gd's pages): Character (preset or a saved character), Dummy, Options.
// Every row is picture-light: a label and a value you cycle with A / click or left and right. Applies at the next Restart (the Dummy page's
// rows) or at once (the Options page's).
import { h } from "../dom";
import { sec, tabs } from "../kit";
import type { Screen } from "../stack";
import {
  DROP_NAMES, DUMMY_TYPE_NAMES, RACE_IDS, SUPER_MODE_NAMES, UNIT_NAMES, SOLDIER_WEAPON_IDS, type TrainingRoom,
} from "../../modes/training_room";

export interface CharacterSource {
  /** Saved characters: a display name and the CharacterSheet. */
  list(): { name: string; sheet: any }[];
}

const title = (id: string) => id.replace(/_/g, " ").replace(/^./, (c) => c.toUpperCase());

function cycleRow(label: string, values: string[], get: () => number, set: (i: number) => void, rerender: () => void): HTMLElement {
  const move = (d: number) => { set((get() + d + values.length) % values.length); rerender(); };
  const row = h("button.setrow", { "data-f": true, onclick: () => move(1),
    onkeydown: (e: KeyboardEvent) => { if (e.key === "ArrowLeft") { e.stopPropagation(); move(-1); } else if (e.key === "ArrowRight") { e.stopPropagation(); move(1); } } },
    h("span.k", null, label), h("span.v", { style: { color: "var(--grace-pale)" } }, "‹ " + values[get()] + " ›"));
  return row;
}
function toggleRow(label: string, get: () => boolean, set: (v: boolean) => void, rerender: () => void): HTMLElement {
  return h("button.setrow", { "data-f": true, onclick: () => { set(!get()); rerender(); } }, h("span.k", null, label), h("span.toggle" + (get() ? ".on" : "")));
}

export function trainingOptions(room: TrainingRoom, presets: { name: string; stats: any }[], characters: CharacterSource | null, onApply: () => void): Screen {
  const o = room.options;
  let tab = 0;
  let focus = 0;
  const el = h("div.col");
  const names = ["Character", "Dummy", "Options"];
  const render = (fresh = false) => {
    // A change redraws the page: the row you were on keeps the focus (a new page starts at the top).
    const was = Array.from(el.querySelectorAll<HTMLElement>("[data-f]")).indexOf(document.activeElement as HTMLElement);
    focus = fresh ? 0 : was >= 0 ? was : focus;
    const rows: HTMLElement[] = [];
    if (tab === 0) {
      const saved = characters?.list() ?? [];
      if (saved.length) rows.push(sec("Your characters"), ...saved.map((c) => h("button.setrow", { "data-f": true, onclick: () => { room.loadSheet(c.sheet); onApply(); } }, h("span.k", null, c.name), h("span.v", null, "Level " + (c.sheet.level ?? "")))));
      rows.push(sec("Presets"), ...presets.map((p) => h("button.setrow", { "data-f": true, onclick: () => { room.loadPreset(p.stats); onApply(); } }, h("span.k", null, p.name), h("span.v", null, `Lv ${p.stats.level}`))));
    } else if (tab === 1) {
      rows.push(
        cycleRow("Behaviour", DUMMY_TYPE_NAMES, () => o.dummyType, (i) => (o.dummyType = i), render),
        cycleRow("Race", RACE_IDS.map(title), () => o.dummyRace, (i) => (o.dummyRace = i), render),
        cycleRow("Unit", UNIT_NAMES, () => o.dummyUnit, (i) => (o.dummyUnit = i), render),
        cycleRow("Fighter", ["Plain", "Race Fighter 1", "Race Fighter 2", "Race Fighter 3", "Race Fighter 4"], () => o.dummyFighter, (i) => (o.dummyFighter = i), render),
        cycleRow("Level", Array.from({ length: 30 }, (_, i) => String(i + 1)), () => o.dummyLevel - 1, (i) => (o.dummyLevel = i + 1), render),
        cycleRow("Weapon", ["Own weapon", ...SOLDIER_WEAPON_IDS.map(title)], () => o.dummyWeapon, (i) => (o.dummyWeapon = i), render),
        cycleRow("Drops", DROP_NAMES, () => o.dummyDrops, (i) => (o.dummyDrops = i), render),
        cycleRow("Rank", ["Normal", "Champion", "Elite", "Boss"], () => o.dummyRank, (i) => { o.dummyRank = i; room.applyOptions(); }, render),
      );
    } else {
      rows.push(
        toggleRow("Infinite dodges", () => o.infiniteDodges, (v) => { o.infiniteDodges = v; room.applyOptions(); }, render),
        toggleRow("Infinite Specials", () => o.infiniteSpecials, (v) => { o.infiniteSpecials = v; room.applyOptions(); }, render),
        cycleRow("Super gauge", SUPER_MODE_NAMES, () => o.superMode, (i) => { o.superMode = i; room.applyOptions(); }, render),
        toggleRow("Frame by frame", () => o.frameByFrame, (v) => (o.frameByFrame = v), render),
      );
    }
    el.replaceChildren(tabs(names, tab, (i) => { tab = i; render(true); }), ...rows, h("p.pad-hint", { style: { opacity: "0.7" } }, "Changes to the character and the dummy start with Restart."));
    (el.querySelectorAll<HTMLElement>("[data-f]")[Math.min(focus, el.querySelectorAll("[data-f]").length - 1) + 0] ?? el.querySelector<HTMLElement>("[data-f]"))?.focus();
  };
  render();
  return { title: "Training options", el, wide: true, hints: [{ key: "A", label: "Change" }, { key: "LB", label: "Page" }, { key: "B", label: "Back" }], onTab: (d) => { tab = (tab + d + names.length) % names.length; render(true); } };
}
