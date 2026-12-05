import { h } from "../dom";
import { sec } from "../kit";
import type { Screen } from "../stack";

type Item = { k: string; kind: "toggle" | "slider"; v: number | boolean };
/** Settings: one row per setting, picture-light (toggle or slider). A toggles, left / right moves a slider. */
export function settings(): Screen {
  const groups: Record<string, Item[]> = {
    Sound: [{ k: "Music", kind: "slider", v: 0.3 }, { k: "Effects", kind: "slider", v: 0.8 }],
    Play: [{ k: "Hints", kind: "toggle", v: true }, { k: "Auto Combo", kind: "toggle", v: false }, { k: "Screen shake", kind: "toggle", v: true }],
    Screen: [{ k: "Fullscreen", kind: "toggle", v: false }, { k: "Big text", kind: "toggle", v: false }],
  };
  const el = h("div.col");
  function render() {
    el.replaceChildren(...Object.entries(groups).flatMap(([g, items]) => [sec(g), ...items.map((it) => {
      const ctl = it.kind === "toggle" ? h("span.toggle" + (it.v ? ".on" : "")) : h("span.slider", null, h("i", { style: { width: `${(it.v as number) * 100}%` } }));
      const row = h("button.setrow", { "data-f": true, onclick: () => { if (it.kind === "toggle") { it.v = !it.v; } else it.v = ((it.v as number) + 0.1) > 1.001 ? 0 : (it.v as number) + 0.1; render(); row.focus?.(); },
        onkeydown: (e: KeyboardEvent) => { if (it.kind === "slider" && (e.key === "ArrowLeft" || e.key === "ArrowRight")) { it.v = Math.max(0, Math.min(1, (it.v as number) + (e.key === "ArrowRight" ? 0.1 : -0.1))); e.stopPropagation(); render(); } } },
        h("span.k", null, it.k), ctl);
      return row;
    })]));
    const f = el.querySelector<HTMLElement>("[data-f]:focus");
    if (!f) el.querySelector<HTMLElement>("[data-f]")?.focus();
  }
  render();
  return { title: "Settings", el, hints: [{ key: "A", label: "Change" }, { key: "B", label: "Back" }] };
}
