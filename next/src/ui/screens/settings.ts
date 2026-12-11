import { h, icon } from "../dom";
import { sec } from "../kit";
import type { Screen } from "../stack";
import type { Input } from "../../client/input";
import { keyCapture } from "../nav";
import { pageAudio } from "../../client/audio";
import { REBINDABLE, keyFixed, keyLabel, rebindKeys, keyOverrides, DEFAULT_KEYS } from "../../client/keymap";
import { isCoarse } from "../../client/touch_layout";
import { TOUCH_OPACITY_MIN, readTouchPrefs, setTouchPref } from "../../client/touch_prefs";
import { resetTips } from "../../modes/tip_tracker";
import { AUTO_PRESETS, autoMask, presetName, type SettingsStore, type SettingsValues } from "../views/settings";

type Item = { k: keyof SettingsValues; label: string; kind: "toggle" | "slider" };
const GROUPS: Record<string, Item[]> = {
  Sound: [{ k: "master", label: "Master", kind: "slider" }, { k: "music", label: "Music", kind: "slider" }, { k: "effects", label: "Effects", kind: "slider" }, { k: "ambience", label: "Ambience", kind: "slider" }],
  Play: [{ k: "hints", label: "Hints", kind: "toggle" }, { k: "shake", label: "Screen shake", kind: "toggle" }, { k: "reducedFx", label: "Reduced effects (calmer hits)", kind: "toggle" }],
  "Combat options (automatic attacks)": [{ k: "autoCombo", label: "Combo", kind: "toggle" }, { k: "autoUnique", label: "Unique", kind: "toggle" }, { k: "autoSpecials", label: "Specials", kind: "toggle" }, { k: "autoSupers", label: "Supers", kind: "toggle" }],
  Screen: [{ k: "fullscreen", label: "Fullscreen", kind: "toggle" }, { k: "bigText", label: "Big text", kind: "toggle" }],
};
/** The open Settings page's redraw on a fullscreen change, and whether the one document listener is in place. */
let fullRedraw: (() => void) | null = null;
let fullBound = false;
/** Settings: one row per setting (toggle or slider), saved in the browser as you change them. A toggles, left / right moves a slider. */
export function settings(store: SettingsStore, input?: Input): Screen {
  const el = h("div.col");
  let page: "main" | "keys" | "sounds" = "main";
  let note = "";
  /** The Keys page (keyboard): pick an action, press a key; a key another action has is swapped; Defaults puts them all back. */
  function keysPage(focusKey?: string) {
    const map = () => input?.keymap ?? DEFAULT_KEYS;
    const row = (action: (typeof REBINDABLE)[number]["action"], label: string) => h("button.setrow", { "data-f": true, "data-k": "key_" + action, onclick: () => capture(action, label) },
      h("span.k", null, label), h("kbd", { style: { minWidth: "56px", textAlign: "center" } }, keyLabel(map()[action][0] ?? "")));
    el.replaceChildren(sec("Keys"), h("div.muted", null, note || "Pick an action, then press the key you want."),
      ...REBINDABLE.map((r) => row(r.action, r.label)),
      h("div.row", { style: { gap: "8px" } },
        h("button.btn", { "data-f": true, "data-k": "key_defaults", onclick: () => { store.set("keys", {}); note = "Keys back to the defaults."; keysPage("key_defaults"); } }, "Defaults"),
        h("button.btn", { "data-f": true, "data-k": "key_back", onclick: () => { page = "main"; render("keys"); } }, "Back")));
    (el.querySelector<HTMLElement>(`[data-k="${focusKey}"]`) ?? el.querySelector<HTMLElement>("[data-f]"))?.focus();
  }
  async function capture(action: (typeof REBINDABLE)[number]["action"], label: string) {
    if (!input) return;
    const btn = el.querySelector<HTMLElement>(`[data-k="key_${action}"] kbd`);
    if (btn) btn.textContent = "press a key…";
    keyCapture.on = true;
    await new Promise((r) => setTimeout(r, 0)); // the Enter that opened this must not be the key
    // A pad button or a tap cannot be a key: they cancel, or a pad or a phone would wait for a key that never comes.
    const cancel = () => input.cancelCapture();
    addEventListener("pointerdown", cancel, true);
    const padWait = setInterval(() => { if ((navigator.getGamepads?.() ?? []).some((p) => p && p.connected && p.buttons.some((b) => b.pressed))) cancel(); }, 60);
    const code = await input.captureKey();
    clearInterval(padWait); removeEventListener("pointerdown", cancel, true);
    keyCapture.on = false;
    if (!code || code === "Escape") { note = "Cancelled."; return keysPage("key_" + action); }
    if (keyFixed(code)) { note = `${keyLabel(code)} is ${keyFixed(code)}: pick another key.`; return keysPage("key_" + action); }
    const r = rebindKeys(input.keymap, action, code);
    store.set("keys", keyOverrides(r.keys));
    const other = r.swapped && REBINDABLE.find((x) => x.action === r.swapped)?.label;
    note = other ? `${label} is ${keyLabel(code)}; ${other} took the old key.` : `${label} is ${keyLabel(code)}.`;
    keysPage("key_" + action);
  }
  /** The sound gallery (sound_test.gd): every effect in the bank as a button that plays it, grouped by the word it starts with. */
  function soundsPage(focusKey?: string) {
    const names = pageAudio().names(), groups = new Map<string, string[]>();
    for (const n of names) { if (/_\d+$/.test(n)) continue; const g = n.split("_")[0]; groups.set(g, [...(groups.get(g) ?? []), n]); }
    el.replaceChildren(sec("Sound gallery"), h("div.muted", null, names.length ? "Press a sound to hear it." : "The sounds are still loading: press a key or tap, then come back."),
      ...[...groups].flatMap(([g, list]) => [h("div.small.muted", { style: { marginTop: "6px" } }, g), h("div.row", { style: { gap: "6px", flexWrap: "wrap" } }, ...list.map((n) => h("button.btn", { "data-f": true, "data-k": "snd_" + n, style: { minHeight: "40px", padding: "4px 10px", fontSize: "12px" }, onclick: () => pageAudio().play(n) }, n.slice(g.length + 1) || n)))]),
      h("button.btn", { "data-f": true, "data-k": "snd_back", onclick: () => { page = "main"; render("sounds"); } }, "Back"));
    (el.querySelector<HTMLElement>(`[data-k="${focusKey}"]`) ?? el.querySelector<HTMLElement>("[data-f]"))?.focus();
  }
  const presetRow = () => {
    const now = presetName(autoMask(store.values));
    return h("div.row", { style: { gap: "8px", alignItems: "center", flexWrap: "wrap" } }, h("span.k", null, `Preset: ${now}`),
      ...AUTO_PRESETS.map((p) => h("button.btn" + (p.name === now ? ".on" : ""), { "data-f": true, "data-k": "preset_" + p.name, onclick: () => { store.setMask(p.mask); render("preset_" + p.name); } }, icon("menu/auto_" + p.name.toLowerCase()), p.name)));
  };
  function render(focusKey?: string) {
    if (page === "keys") return keysPage();
    if (page === "sounds") return soundsPage();
    el.replaceChildren(...Object.entries(GROUPS).flatMap(([g, items]) => [sec(g), ...(g.startsWith("Combat") ? [presetRow(), ...(store.values.autoUnique ? [h("div.muted.small", { "data-auto-note": true }, "A Unique fired for you costs its Stamina like any other: keep some in the bar for the Dodge.")] : [])] : []), ...items.map((it) => {
      const v = store.values[it.k];
      const ctl = it.kind === "toggle" ? h("span.toggle" + (v ? ".on" : "")) : h("span.sliderbox", null, h("span.slider", null, h("i", { style: { width: `${(v as number) * 100}%` } })), h("span.pct", null, `${Math.round((v as number) * 100)}%`));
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
          if (it.kind === "slider") pageAudio().play("ui_slider");
          render(it.k);
        },
        onkfadjust: (e: Event) => { store.set(it.k, step((e as CustomEvent).detail) as any); pageAudio().play("ui_slider"); render(it.k); } },
        h("span.k", null, it.label), ctl);
    }), ...(g === "Screen" && input ? [h("button.setrow", { "data-f": true, "data-k": "keys", onclick: () => { page = "keys"; note = ""; keysPage(); } }, h("span.k", null, "Keys"), h("span.muted", null, "Change ›"))] : []), ...(g === "Sound" ? [h("button.setrow", { "data-f": true, "data-k": "sounds", onclick: () => { page = "sounds"; soundsPage(); } }, h("span.k", null, "Sound gallery"), h("span.muted", null, "Listen ›"))] : [])]), ...touchSection(render));
    (el.querySelector<HTMLElement>(`[data-k="${focusKey}"]`) ?? el.querySelector<HTMLElement>("[data-f]"))?.focus();
  }
  render();
  // Leaving fullscreen with Esc turns the switch off in the store: the row follows. One listener for the whole session; each opened page only
  // says which row to redraw (a listener per opening was never taken away while the page stayed closed).
  if (typeof document !== "undefined") {
    fullRedraw = () => {
      if (!el.isConnected) { fullRedraw = null; return; }
      render((document.activeElement as HTMLElement | null)?.dataset?.k);
    };
    if (!fullBound) { fullBound = true; document.addEventListener("fullscreenchange", () => fullRedraw?.()); }
  }
  return { title: "Settings", el, onBack: () => { if (page === "keys" || page === "sounds") { const was = page; page = "main"; render(was); return true; } }, hints: [{ key: "A", label: "Change" }, { key: "B", label: "Back" }] };
}

// ---- Touch (bundle G1, scripts/game/display_settings.gd): kept apart at the end of the file; the page's render adds `touchSection(render)` last. ----
/** The phone's own rows: how see-through the thumb buttons are, whether they buzz, the left-handed layout; and "Show every tip again" (all devices).
 *  The touch rows show only on a touch screen. */
export function touchSection(rerender: (focus?: string) => void): HTMLElement[] {
  const out: HTMLElement[] = [];
  const p = readTouchPrefs();
  const toggle = (k: "haptics" | "leftHanded" | "allGauges", label: string) => h("button.setrow", { "data-f": true, "data-k": "touch_" + k, onclick: () => { setTouchPref(k, !p[k]); rerender("touch_" + k); } }, h("span.k", null, label), h("span.toggle" + (p[k] ? ".on" : "")));
  if (isCoarse()) {
    const span = 1 - TOUCH_OPACITY_MIN, frac = (p.opacity - TOUCH_OPACITY_MIN) / span;
    const step = (d: number) => Math.round((p.opacity + d * 0.05) * 20) / 20;
    out.push(sec("Touch controls"),
      h("button.setrow", { "data-f": true, "data-k": "touch_opacity", "data-adjust": true,
        onclick: (e: MouseEvent) => {
          const bar = (e.currentTarget as HTMLElement).querySelector(".slider") as HTMLElement | null, r = bar?.getBoundingClientRect();
          if (r && r.width > 0 && e.detail > 0 && e.clientX >= r.left - 6 && e.clientX <= r.right + 6) setTouchPref("opacity", Math.round((TOUCH_OPACITY_MIN + span * Math.min(1, Math.max(0, (e.clientX - r.left) / r.width))) * 20) / 20);
          else setTouchPref("opacity", step(1) > 1 ? TOUCH_OPACITY_MIN : step(1));
          rerender("touch_opacity");
        },
        onkfadjust: (e: Event) => { setTouchPref("opacity", step((e as CustomEvent).detail)); rerender("touch_opacity"); } },
        h("span.k", null, "Button opacity"), h("span.slider", null, h("i", { style: { width: `${frac * 100}%` } }))),
      toggle("haptics", "Buttons buzz (phones that can vibrate)"),
      toggle("leftHanded", "Left handed (stick on the right, buttons on the left)"));
  }
  out.push(sec("Gauges and tips"), toggle("allGauges", "Show every gauge (Barrier, poise, Delayed damage)"), h("button.setrow", { "data-f": true, "data-k": "tips_again", onclick: () => { resetTips(); rerender("tips_again"); (document.querySelector('[data-k="tips_again"] .k') as HTMLElement | null)?.replaceChildren("Tips will show again"); } }, h("span.k", null, "Show every tip again"), h("span.muted", null, "Reset ›")));
  return out;
}
