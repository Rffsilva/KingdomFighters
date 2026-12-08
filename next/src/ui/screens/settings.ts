import { h } from "../dom";
import { sec } from "../kit";
import type { Screen } from "../stack";
import { AUTO_PRESETS, autoMask, presetName, type SettingsStore, type SettingsValues } from "../views/settings";

type Item = { k: keyof SettingsValues; label: string; kind: "toggle" | "slider" };
const GROUPS: Record<string, Item[]> = {
  Sound: [{ k: "music", label: "Music", kind: "slider" }, { k: "effects", label: "Effects", kind: "slider" }],
  Play: [{ k: "hints", label: "Hints", kind: "toggle" }, { k: "shake", label: "Screen shake", kind: "toggle" }],
  "Combat options (automatic attacks)": [{ k: "autoCombo", label: "Combo", kind: "toggle" }, { k: "autoUnique", label: "Unique", kind: "toggle" }, { k: "autoSpecials", label: "Specials", kind: "toggle" }, { k: "autoSupers", label: "Supers", kind: "toggle" }],
  Screen: [{ k: "fullscreen", label: "Fullscreen", kind: "toggle" }, { k: "bigText", label: "Big text", kind: "toggle" }],
};
/** Settings: one row per setting (toggle or slider), saved in the browser as you change them. A toggles, left / right moves a slider. */
export function settings(store: SettingsStore): Screen {
  const el = h("div.col");
  const presetRow = () => {
    const now = presetName(autoMask(store.values));
    return h("div.row", { style: { gap: "8px", alignItems: "center", flexWrap: "wrap" } }, h("span.k", null, `Preset: ${now}`),
      ...AUTO_PRESETS.map((p) => h("button.btn" + (p.name === now ? ".on" : ""), { "data-f": true, "data-k": "preset_" + p.name, onclick: () => { store.setMask(p.mask); render("preset_" + p.name); } }, p.name)));
  };
  function render(focusKey?: string) {
    el.replaceChildren(...Object.entries(GROUPS).flatMap(([g, items]) => [sec(g), ...(g.startsWith("Combat") ? [presetRow()] : []), ...items.map((it) => {
      const v = store.values[it.k];
      const ctl = it.kind === "toggle" ? h("span.toggle" + (v ? ".on" : "")) : h("span.slider", null, h("i", { style: { width: `${(v as number) * 100}%` } }));
      // Sliders move in tenths (rounded, so ten steps up from 0 is exactly 1). Left and right turn one on keys and on the pad (Nav's kfadjust).
      const step = (d: number) => Math.round(((v as number) + d * 0.1) * 10) / 10;
      return h("button.setrow", { "data-f": true, "data-k": it.k, "data-adjust": it.kind === "slider" ? true : null,
        onclick: (e: MouseEvent) => {
          if (it.kind === "toggle") store.set(it.k, !v as any);
          else {
            // A click on the bar sets the value where it lands; a key or pad press (no pointer position) steps up.
            const bar = (e.currentTarget as HTMLElement).querySelector(".slider") as HTMLElement | null, r = bar?.getBoundingClientRect();
            if (r && r.width > 0 && e.detail > 0 && e.clientX >= r.left - 6 && e.clientX <= r.right + 6) store.set(it.k, Math.round(Math.min(1, Math.max(0, (e.clientX - r.left) / r.width)) * 10) / 10 as any);
            else store.set(it.k, (step(1) > 1 ? 0 : step(1)) as any);
          }
          render(it.k);
        },
        onkfadjust: (e: Event) => { store.set(it.k, step((e as CustomEvent).detail) as any); render(it.k); } },
        h("span.k", null, it.label), ctl);
    })]));
    (el.querySelector<HTMLElement>(`[data-k="${focusKey}"]`) ?? el.querySelector<HTMLElement>("[data-f]"))?.focus();
  }
  render();
  return { title: "Settings", el, hints: [{ key: "A", label: "Change" }, { key: "B", label: "Back" }] };
}
