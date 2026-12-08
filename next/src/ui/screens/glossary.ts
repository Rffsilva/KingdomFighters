// The Glossary (Info screen) and the "?" help page: every part of glossary.gd with its entries' pictures, ported from
// glossary_view.gd. The text and the icon table are dumped from the Godot source by tools/glossary_dump.gd into
// data/glossary.json, so the wording is the old game's own.
import "../m1.css";
import { h, tinted } from "../dom";
import { bbcode } from "../bbcode";
import type { Screen } from "../stack";

export interface GBlock { kind: string; title: string; text: string; icon?: { i?: string; tint?: string } }
export interface GPart { title: string; icon: string; tint: string; blocks: GBlock[] }
export interface GlossaryData {
  groups: { name: string; parts: string[] }[]; parts: Record<string, GPart>;
  buffs: { key: string; name: string; tint: string; chips: string[] }[];
  attributes: { name: string; icon: string; rows: { id: string; name: string; text: string; icon: string; tint: string; chips: string[] }[] }[];
  lands: { name: string; levels: number[]; emblem: string; god: string; godIcon: string; bosses: { name: string; icon: string }[] }[];
}

let loaded: GlossaryData | undefined;
/** The dumped Glossary, fetched on first use (a separate chunk: the menus' pages do not carry it). */
export async function loadGlossary(): Promise<GlossaryData> { return loaded ??= (await import("../data/glossary.json")).default as unknown as GlossaryData; }

const STAT_MARK: Record<string, string> = { strength: "stat_str", intelligence: "stat_int", dexterity: "stat_pre", spirit: "stat_spi" };
/** The picture file of a dumped icon spec: "stat:strength", "status:burning", "art/castle/map_table" or a name under art/icons. */
export function iconSpec(spec: string): string {
  if (spec.startsWith("stat:")) return `skills/marks/${STAT_MARK[spec.slice(5)] ?? "stat_str"}`;
  if (spec.startsWith("status:")) return `status/${spec.slice(7)}`;
  if (spec.startsWith("art/")) return `${spec.slice(4)}.png`;
  return spec;
}
const pic = (spec: string, tint = "", size = 36, cls = "") => spec ? tinted(iconSpec(spec), tint, size, cls) : h("span.gi.none", { style: { width: `${size}px`, height: `${size}px` } });

const row = (icon: string, tint: string, title: string, text: string, chips: string[] = [], mark = "") =>
  h("div.gl-row", { "data-f": true, tabindex: "0" }, pic(icon, tint, 40),
    h("div.gl-words", null, h("div.gl-name", null, title), text ? h("div.gl-text", null, ...bbcode(text)) : null,
      chips.length ? h("div.chips", null, ...chips.map((c, i) => h("span.chip.gl-chip", null, h("span.pips", null, "◆".repeat(i + 1)), c, mark ? tinted(mark, "#e8b84a", 12) : null))) : null));

/** One part as a column of headings, entries (picture, term, words), paragraphs, picture tables and the lands. */
export function glossaryPage(d: GlossaryData, id: string, skipHeading = false): HTMLElement {
  const part = d.parts[id];
  const col = h("div.gl-page", { "data-part": id });
  let first = true;
  for (const b of part?.blocks ?? []) {
    const skip = first && skipHeading && b.kind === "heading"; first = false;
    if (skip) continue;
    if (b.kind === "heading") col.append(h("h3.gl-h", null, b.title));
    else if (b.kind === "summary") col.append(h("div.gl-summary", null, ...bbcode(b.text)));
    else if (b.kind === "entry") col.append(row(b.icon?.i ?? "", b.icon?.tint ?? "", b.title, b.text));
    else if (b.kind === "para") col.append(h("div.gl-para", { "data-f": true, tabindex: "0" }, ...bbcode(b.text)));
    else if (b.kind === "buff_rows") col.append(...d.buffs.map((r) => row(`ui/buffs/${r.key}.svg`, r.tint, r.name, "", r.chips, "ui/buffs/arrow.svg")));
    else if (b.kind === "attribute_rows") for (const g of d.attributes) col.append(h("h3.gl-h.sm", null, g.name), ...g.rows.map((r) => row(r.icon, r.tint, r.name, r.text, r.chips)));
    else if (b.kind === "lands") {
      col.append(h("h3.gl-h", null, "The lands"), ...d.lands.map((l) => h("div.gl-land", { "data-f": true, tabindex: "0" }, pic(l.emblem, "", 52),
        h("div.grow", null, h("div.gl-name", null, l.name), h("div.small", null, `Levels ${l.levels[0]} to ${l.levels[1]}`), l.god ? h("div.small.gl-god", null, l.god) : null),
        ...l.bosses.map((x) => h("span.gl-face", { title: x.name }, pic(x.icon, "", 48))), l.godIcon ? h("span.gl-face.god", { title: l.god }, pic(l.godIcon, "", 56)) : null)));
    } else col.append(h("div.gl-para", { "data-f": true, tabindex: "0" }, ...bbcode(b.text)));
  }
  return col;
}

/** The Info screen's Glossary: the parts in three groups on the left, the part open on the right (a phone shows the list first, then the part). */
export function glossaryScreen(open = ""): Screen {
  const el = h("div.gl");
  const side = h("div.gl-list"), page = h("div.gl-view");
  el.append(side, page);
  let cur = open, narrow = false;
  const screen: Screen = { title: "Info: the Glossary", el, wide: true, focus: ".gl-item.on", hints: [{ key: "A", label: "Read" }, { key: "B", label: "Back" }],
    onBack() { if (narrow && el.classList.contains("reading")) { el.classList.remove("reading"); el.querySelector<HTMLElement>(".gl-item.on")?.focus(); return true; } return false; } };
  void loadGlossary().then((d) => {
    const show = (id: string, read: boolean) => {
      cur = id;
      narrow = typeof matchMedia !== "undefined" && matchMedia("(max-width:760px)").matches;
      side.querySelectorAll(".gl-item").forEach((b) => b.classList.toggle("on", (b as HTMLElement).dataset.k === id));
      const p = d.parts[id];
      page.replaceChildren(h("div.gl-title", null, pic(p.icon, p.tint, 36), h("h2", null, p.title)), glossaryPage(d, id, true));
      page.scrollTop = 0;
      if (read) { el.classList.add("reading"); page.querySelector<HTMLElement>("[data-f]")?.focus({ preventScroll: true }); }
    };
    side.replaceChildren(...d.groups.flatMap((g) => [h("h2.sec", null, g.name), ...g.parts.map((id) => h("button.gl-item", { "data-f": true, "data-k": id, onfocus: () => { if (!(typeof matchMedia !== "undefined" && matchMedia("(max-width:760px)").matches) && cur !== id) show(id, false); },
      onclick: () => show(id, true) }, pic(d.parts[id].icon, d.parts[id].tint, 30), h("span", null, d.parts[id].title)))]));
    show(cur || d.groups[0].parts[0], false);
    if (open) el.classList.add("reading");
    side.querySelector<HTMLElement>(".gl-item.on")?.focus({ preventScroll: true });
  });
  return screen;
}

/** The "?" help page: one Glossary part beside the word it was asked at. */
export function helpScreen(topic: string): Screen {
  const el = h("div.gl-help");
  void loadGlossary().then((d) => {
    const p = d.parts[topic];
    if (!p) { el.append(h("div.muted", null, "Nothing written about this yet.")); return; }
    el.replaceChildren(h("div.gl-title", null, pic(p.icon, p.tint, 36), h("h2", null, `Help: ${p.title}`)), glossaryPage(d, topic, true));
    el.querySelector<HTMLElement>("[data-f]")?.focus({ preventScroll: true });
  });
  return { title: "Help", el, wide: true, hints: [{ key: "B", label: "Close" }] };
}
