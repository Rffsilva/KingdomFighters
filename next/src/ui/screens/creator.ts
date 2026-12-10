import { skillTile } from "../skill_pic";
import "../m1.css";
import "../review_b.css";
import { h, icon } from "../dom";
import { tabs } from "../kit";
import type { Screen } from "../stack";
import type { CreatorData } from "../views/creator";
import { Appearance } from "../../game/appearance";
import { Doll, FACINGS, dollLayers, toneOf, type DollArmor, type DollLook } from "../doll";
import { classBadge } from "../badge";

type Step = "Class" | "Weapon" | "Face" | "Hair" | "Outfit" | "Name";
const hexOf = (n: number) => "#" + n.toString(16).padStart(6, "0");

/**
 * Character creator (character_creator.gd): the class, the weapon, face (sex, face, skin, eyes, markings and their color), hair (hair, its color,
 * facial hair or jewelry and its color) and outfit (armor dye, clothes color), with a doll that turns, then the name. With `edit` it is the
 * wardrobe: the fighter in play changes its look and nothing else. `start` is the class and name already picked on the title's first-fighter page.
 */
export function creator(data: CreatorData, done: () => void = () => {}, edit = false, start: { cls?: string; name?: string } = {}): Screen {
  const now = edit ? data.current() : null;
  const look: any = edit && now ? now.look : data.newLook();
  const pickedCls = data.classes.find((c) => c.id === start.cls)?.id;
  const sel = { cls: now?.classId ?? pickedCls ?? data.classes.find((c) => c.id === "cleric")?.id ?? data.classes[0].id, weapon: "", name: now?.name ?? (start.name?.trim() || "Ashgrove"), step: (edit ? "Face" : "Class") as Step, dir: 0, armored: true };
  const steps: Step[] = edit ? ["Face", "Hair", "Outfit"] : ["Class", "Weapon", "Face", "Hair", "Outfit", "Name"];
  const doll = new Doll();
  const el = h("div.cr");
  const skins = data.skins.length;
  let say = "";
  let finished = false;
  const armor = (): DollArmor | null => (sel.armored ? data.armorOf(sel.cls) : null);
  const dl = (): DollLook => look as DollLook;
  const tones = (part: string, n: number) => Array.from({ length: n }, (_, i) => { const t = { ...(look as any), [part]: i } as DollLook; return hexOf(toneOf(t, part)); });

  // ---- the doll ----
  const view = h("canvas.cr-doll", { width: 400, height: 400 }) as HTMLCanvasElement;
  let seq = 0;
  // The preview holds the class's starting weapon (the one picked on the Weapon step), and its shield when it carries one.
  const held = () => {
    const ws = data.weapons(sel.cls), w = ws.find((x) => x.id === sel.weapon) ?? ws.find((x) => x.name === data.classes.find((c) => c.id === sel.cls)?.weapon) ?? ws[0];
    return w ? { weapon: w.id, shield: w.shield } : undefined;
  };
  async function paint() {
    const mine = ++seq, layers = dollLayers(dl(), FACINGS[sel.dir], armor()), hd = held();
    await doll.load(layers, hd);
    if (mine === seq) doll.draw(view, layers, FACINGS[sel.dir], 10, undefined, hd);
    for (const c of Array.from(el.querySelectorAll<HTMLCanvasElement>("canvas.cr-head"))) void paintHead(c);
  }
  async function paintHead(c: HTMLCanvasElement) {
    const part = c.dataset.part!, i = Number(c.dataset.i);
    const l = { ...(look as any), [part]: i } as DollLook;
    const layers = dollLayers(l, "S", null, true);
    await doll.load(layers);
    // Each tile shows its own option: a face or marking at the face (a zoom on the features), a beard at the chin, hair and jewelry at the head.
    const crop: [number, number, number, number] = part === "face" || part === "markings" ? [0, -63, 38, 38] : part === "facial_hair" ? [0, -58, 40, 40] : [0, -80, 58, 58];
    doll.draw(c, layers, "S", 2, crop);
  }

  // ---- rows ----
  const pickRow = (title: string, part: string, names: string[], heads = true, redo = false) => {
    const line = h("div.cr-line", null, names[look[part]] ?? "");
    return h("div.cr-row", null, h("h2.sec", null, title, line),
      h("div.cr-grid", null, ...names.map((nm, i) => h("button.cr-tile" + (look[part] === i ? ".on" : ""), { "data-f": true, "data-k": `${part}${i}`, title: nm, "aria-label": nm, onfocus: () => { line.textContent = nm; },
        onclick: () => { look[part] = i; if (part === "sex") { look.face = 0; look.hair = 0; look.facial_hair = 0; look.jewelry = 0; } if (redo || part === "sex" || part === "markings" || part === "jewelry") build(); else mark(); void paint(); } },
        heads ? h("canvas.cr-head", { width: 56, height: 56, "data-part": part, "data-i": i }) : h("span", null, nm)))));
  };
  const swatchRow = (title: string, part: string, names: string[], n: number, noneFirst = false) => {
    const line = h("div.cr-line", null, "");
    const named = n + (noneFirst ? 1 : 0);
    const cols = noneFirst ? ["", ...tones(part, n).map((_, i) => hexOf(toneOf({ ...(look as any), [part]: i + 1 } as DollLook, part)))] : tones(part, n);
    const custom = look.custom?.$get ? look.custom.$get(part, "") : look.custom?.[part] ?? "";
    const name = (i: number) => names[i] ?? `${i + 1} / ${named}`;
    const setLine = () => { line.textContent = look[part] >= named ? "Custom color" : name(look[part]); };
    setLine();
    return h("div.cr-row", null, h("h2.sec", null, title, line),
      h("div.cr-grid.sw", null,
        ...cols.map((c, i) => h("button.cr-sw" + (look[part] === i ? ".on" : "") + (c ? "" : ".none"), { "data-f": true, "data-k": `${part}${i}`, title: name(i), "aria-label": name(i), style: c ? { background: c } : {}, onfocus: () => { line.textContent = name(i); }, onclick: () => { look[part] = i; mark(); setLine(); void paint(); } })),
        h("label.cr-sw.custom" + (look[part] >= named ? ".on" : ""), { title: "Custom color", style: custom ? { background: custom } : {} },
          h("input", { type: "color", "data-f": true, "data-k": `${part}c`, value: custom || "#c08040", "aria-label": `${title}: custom color`,
            oninput: (e: Event) => { const v = (e.target as HTMLInputElement).value; (look.custom.$set ? look.custom.$set(part, v) : (look.custom[part] = v)); look[part] = named; (e.target as HTMLElement).parentElement!.style.background = v; mark(); setLine(); void paint(); } }))));
  };
  /** Marks the chosen tile and swatch of each row without rebuilding the page (a focus must survive a pick). */
  function mark() {
    el.querySelectorAll<HTMLElement>(".cr-tile,.cr-sw").forEach((b) => {
      const k = b.dataset.k ?? ""; if (!k) return;
      const m = /^([a-z_]+?)(\d+)$/.exec(k);
      if (m) b.classList.toggle("on", look[m[1]] === Number(m[2]));
    });
  }

  function options(): HTMLElement[] {
    const s = sel.step;
    if (s === "Class") {
      const c = data.classes.find((x) => x.id === sel.cls)!;
      return [h("div.cr-grid.cls", null, ...data.classes.map((k) => h("button.cr-class" + (k.id === sel.cls ? ".on" : ""), { "data-f": true, "data-c": k.id, title: k.name, onfocus: () => { if (sel.cls !== k.id) { sel.cls = k.id; sel.weapon = ""; build(); el.querySelector<HTMLElement>(`[data-c="${k.id}"]`)?.focus(); } }, onclick: () => { sel.cls = k.id; sel.weapon = ""; build(); el.querySelector<HTMLElement>(`[data-c="${k.id}"]`)?.focus(); } },
        classBadge(k.icon, k.ring, 56), h("span", null, k.name)))),
        h("div.card.cr-card", null, h("div.name", null, c.name), h("div.small", null, c.text), h("div.small.muted", null, `Level 1 · ${c.weapon} · ${c.stats}`), h("div.chips", null, ...c.skills.map((x, i) => h("span.chip.have.skchip", { title: x }, c.skillPics?.[i] ? skillTile(c.skillPics[i]!) : null, x))))];
    }
    if (s === "Weapon") {
      const ws = data.weapons(sel.cls);
      if (!sel.weapon && ws.length) sel.weapon = ws.find((w) => w.name === data.classes.find((c) => c.id === sel.cls)?.weapon)?.id ?? ws[0].id;
      const cur = ws.find((w) => w.id === sel.weapon);
      const line = h("div.cr-line", null, cur ? `${cur.name} · ${cur.note}` : "");
      return [h("h2.sec", null, "Your weapon", line), h("div.cr-grid.wp", null, ...ws.map((w) => h("button.cr-tile.big" + (w.id === sel.weapon ? ".on" : ""), { "data-f": true, "data-k": w.id, title: w.name, "aria-label": w.name, onfocus: () => { line.textContent = `${w.name} · ${w.note}`; }, onclick: () => { sel.weapon = w.id; build(); el.querySelector<HTMLElement>(`[data-k="${w.id}"]`)?.focus(); } }, icon(w.icon, "lg")))),
        h("div.muted.small", null, "Nothing is locked in: stats and weapons decide what you become.")];
    }
    if (s === "Face") return [...(edit ? [] : []), pickRow("Face", "face", Appearance.FACE_NAMES[look.sex]), swatchRow("Skin", "skin", [], skins), swatchRow("Eyes", "eye_color", Appearance.EYE_COLOR_NAMES, 10),
      pickRow("Markings", "markings", Appearance.MARKING_NAMES), ...(look.markings >= Appearance.FIRST_COLORED_MARKING ? [swatchRow("Marking color", "marking_color", Appearance.MARKING_COLOR_NAMES, 10)] : [])];
    if (s === "Hair") return [pickRow("Hair", "hair", Appearance.HAIR_NAMES[look.sex]), swatchRow("Hair color", "hair_color", Appearance.HAIR_COLOR_NAMES, 10),
      look.sex === 0 ? pickRow("Facial hair", "facial_hair", Appearance.FACIAL_HAIR_NAMES) : pickRow("Jewelry", "jewelry", Appearance.JEWELRY_NAMES),
      ...(look.sex === 1 && look.jewelry > 0 ? [swatchRow("Jewelry color", "jewelry_color", Appearance.JEWELRY_COLOR_NAMES, 10)] : [])];
    if (s === "Outfit") return [swatchRow("Armor dye", "armor_dye", Appearance.ARMOR_DYE_NAMES, 10, true), swatchRow("Clothes", "clothes_color", Appearance.CLOTHES_COLOR_NAMES, 10),
      h("div.row", null, ...[true, false].map((a) => h("button.btn" + (sel.armored === a ? ".on" : ""), { "data-f": true, onclick: () => { sel.armored = a; build(); el.querySelector<HTMLElement>(a ? ".btn.on" : ".btn.on")?.focus(); void paint(); } }, a ? "In armor" : "In clothes"))),
      h("div.muted.small", null, "The preview wears the armor; the clothes color shows on the plain clothes under it.")];
    // Name
    return [h("h2.sec", null, "Name your character"), h("input.cr-name", { value: sel.name, "data-f": true, maxlength: "24", "aria-label": "Family name", oninput: (e: Event) => { sel.name = (e.target as HTMLInputElement).value; }, onkeydown: (e: KeyboardEvent) => { if (e.key === "Enter" && !e.repeat) { e.preventDefault(); finish(); } } }),
      h("div.muted.small", null, "Up to 24 characters. They start at level 1.")];
  }

  function finish() {
    // `done` is the stack's Back: once the work is saved Back must leave the page, not step to the one before.
    if (edit) { data.restyle(look); finished = true; done(); return; }
    say = data.create(sel.name, sel.cls, look, sel.weapon || undefined);
    if (say) build(); else { finished = true; done(); }
  }
  const idx = () => steps.indexOf(sel.step);
  function go(i: number) { sel.step = steps[Math.max(0, Math.min(steps.length - 1, i))]; build(); (el.querySelector<HTMLElement>(".cr-opts .cr-class.on") ?? el.querySelector<HTMLElement>(".cr-opts [data-f]"))?.focus(); }
  function build() {
    const last = idx() === steps.length - 1;
    el.replaceChildren(
      tabs(steps.map((s, i) => `${i + 1}  ${s}`), idx(), (i) => go(i)),
      h("div.cr-main", null,
        h("div.cr-opts", null, ...options()),
        h("div.cr-side", null, view,
          h("div.row.cr-turn", null, h("button.btn", { "data-f": true, "aria-label": "Turn left", onclick: () => { sel.dir = (sel.dir + 7) % 8; void paint(); } }, "◀"), h("span.small.muted", null, "Turn"), h("button.btn", { "data-f": true, "aria-label": "Turn right", onclick: () => { sel.dir = (sel.dir + 1) % 8; void paint(); } }, "▶")),
          h("button.btn.primary", { "data-f": true, "data-next": true, onclick: () => (last ? finish() : go(idx() + 1)) }, last ? (edit ? "Save" : "Begin") : "Next"),
          say ? h("div.state.bad", null, say) : null)));
    void paint();
  }
  build();
  return { title: edit ? `Appearance: ${now?.name ?? ""}` : "New family", el, wide: true, keepOnOutsideClick: true, focus: edit ? ".cr-tile.on, .cr-name, .cr-opts [data-f]" : ".cr-class.on", hints: [{ key: "A", label: "Choose" }, { key: "LB", label: "Step" }, { key: "B", label: "Back" }],
    onTab(d) { go(idx() + d); }, onBack() { if (!finished && idx() > 0) { go(idx() - 1); return true; } return false; } };
}
