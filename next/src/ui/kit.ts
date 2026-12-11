// Shared building blocks: the compare card, chips, tabs, tiles, bars. Every menu uses these so
// "something picked or worn" always looks the same (green up, red down, have / need chips).
import { h, icon, artUrl } from "./dom";
import "./review_a.css";
import { GOLD_ICON, jewelIcon } from "../client/icons";
import { glyph } from "../client/legend";

export interface StatRow { key: string; old: number | string; now: number | string; /** true when a bigger number is worse (weight) */ lowerBetter?: boolean; /** 1 better, -1 worse, 0 same: set when the numbers are already formatted text */ mood?: number }
export interface Req { label: string; have: number; need: number }

export function statRow(r: StatRow) {
  const a = Number(r.old), b = Number(r.now);
  const better = r.mood !== undefined ? r.mood : isNaN(a) || isNaN(b) || a === b ? 0 : (b > a ? 1 : -1) * (r.lowerBetter ? -1 : 1);
  if (r.old === r.now) return h("div.stat", { style: { gridTemplateColumns: "1fr auto" } }, h("span.k", null, r.key), h("span.new", null, r.now));
  return h("div.stat" + (better > 0 ? ".up" : better < 0 ? ".down" : ""), null,
    h("span.k", null, r.key), h("span.old", null, r.old), h("span.arrow", null, "→"), h("span.new", null, r.now));
}
/** The picture before a requirement: the stat's mark (Strength, Intelligence, Agility, Spirit, Dexterity) or the jewel's picture. */
const STAT_OF: [string, string][] = [["strength", "stat_str"], ["intelligence", "stat_int"], ["agi", "stat_pre"], ["precision", "stat_pre"], ["spirit", "stat_spi"], ["dexterity", "stat_dex"]];
/** The mark file of a requirement label ("Agility 30", "Agi", "Strength"), or "" (the label says Agility, the mark file keeps its old name stat_pre). */
export const statMarkOf = (label: string): string => { const l = label.toLowerCase(); return STAT_OF.find(([n]) => l.startsWith(n))?.[1] ?? ""; };
export function reqMark(label: string): HTMLElement | null {
  const l = label.toLowerCase();
  const stat = statMarkOf(label);
  if (stat) return h("img.req-ic", { src: artUrl(`icons/skills/marks/${stat}.png`), alt: "", draggable: "false" });
  const jewel = /jewel of (\w+)/.exec(l);
  return jewel ? h("img.req-ic", { src: artUrl(`${jewelIcon(jewel[1])}.png`), alt: "", draggable: "false" }) : null;
}
export const reqChips = (reqs: Req[]) =>
  h("div.chips", null, ...reqs.map((r) => h("span.chip " + (r.have >= r.need ? "have" : "need"), { title: r.label }, reqMark(r.label), r.label, " ", h("span.n", null, r.have), "/", r.need)));

export interface CompareData {
  icon: string; name: string; sub: string; rows: StatRow[]; reqs: Req[]; attrs?: string[]; state: { text: string; kind?: "good" | "bad" };
}
export function compareCard(d: CompareData) {
  return h("div.card", null,
    h("div.head", null, icon(d.icon, "lg"), h("div", null, h("div.name", null, d.name), h("div.sub", null, d.sub))),
    h("div", null, ...d.rows.map(statRow)),
    d.reqs.length ? reqChips(d.reqs) : null,
    d.attrs?.length ? h("div.chips", null, ...d.attrs.map((a) => h("span.chip.have", { style: { color: "var(--grace-pale)", borderColor: "#8c6a2c" } }, a))) : null,
    h("div.state" + (d.state.kind ? "." + d.state.kind : ""), null, d.state.text));
}

export function tabs(names: string[], on: number, pick: (i: number) => void) {
  return h("div.tabs", null,
    ...names.map((n, i) => h("button.tab" + (i === on ? ".on" : ""), { "data-f": true, onclick: () => { pick(i); /* the page redrew its tabs: the one just chosen keeps the focus */ const on = document.querySelectorAll<HTMLElement>(".kf-menu .tabs .tab.on"); on[on.length - 1]?.focus(); } }, n)),
    h("span.pad-hint.grow.tabkeys", { style: { textAlign: "right" } }, h("span.on-keys", null, "Q / E"), h("span.on-pad", null, `${glyph("LB")} / ${glyph("RB")}`)));
}
export const bar = (frac: number, cls = "") => h("div.bar" + (cls ? "." + cls : ""), null, h("i", { style: { width: `${Math.round(Math.max(0, Math.min(1, Number.isFinite(frac) ? frac : 0)) * 100)}%` } }));
export const gold = (n: number) => h("span.gold", { title: "Gold" }, h("img.coin", { src: artUrl(`${GOLD_ICON}.png`), alt: "", draggable: "false" }), n.toLocaleString("en-US"));
export const sec = (t: string) => h("h2.sec", null, t);

/** A tile that previews on focus and acts on click: with a finger the first tap on a tile that is not on show only previews it (the tap focuses it, so the click would act at once), the second acts. */
export function tapToPreview(isShown: () => boolean) {
  let first = false;
  return {
    down: (e: PointerEvent) => { first = e.pointerType === "touch" && !isShown(); },
    act: (fn: () => void) => () => { if (first) { first = false; return; } fn(); },
  };
}

/** What a gear tile carries besides its picture (icon_frame.gd): the tier as diamonds, one stone per attribute, the +level, a mark for its cut. */
export interface TileInfo { tier?: number; attrs?: number; level?: number; cut?: string }
export function tileMarks(t: TileInfo): HTMLElement[] {
  const out: HTMLElement[] = [];
  if (t.tier && t.tier > 0) out.push(h("span.pips", { title: `Tier ${t.tier}`, "data-tier": t.tier }, ...Array.from({ length: Math.min(4, t.tier) }, () => h("i.pip"))));
  if (t.attrs && t.attrs > 0) out.push(h("span.stones", { title: `${t.attrs} attribute${t.attrs === 1 ? "" : "s"}`, "data-attrs": t.attrs }, ...Array.from({ length: Math.min(6, t.attrs) }, () => h("i.stone"))));
  if (t.level && t.level > 0) out.push(h("span.lvl", null, "+" + t.level));
  if (t.cut) out.push(h("span.cutmark", { title: t.cut }, t.cut.trim().charAt(0).toUpperCase()));
  return out;
}
/** A rarity-rimmed gear tile's inner picture and marks (the caller makes the button). */
export const tileFace = (iconName: string, t: TileInfo): HTMLElement[] => [icon(iconName), ...tileMarks(t)];

/** The Blacksmith's chance as a bar (odds_gauge.gd): the success share in gold with its percent, the failure share in red, and the failure's outcome at the red end. */
export function oddsGauge(percent: number, failText: string) {
  const p = Math.max(0, Math.min(100, Math.round(percent)));
  const t = failText.toLowerCase(), outcome = /destroy|lost|broken|gone/.test(t) ? "destroyed" : /back|drop|down|lower|loses|falls/.test(t) ? "drops" : "stays";
  const mark = outcome === "stays" ? "=" : outcome === "drops" ? "▼" : "✕";
  return h("div.odds", { role: "img", "aria-label": `${p}% chance. On failure: ${failText || "nothing changes"}` },
    h("div.odds-bar", null, h("i.win", { style: { width: `${p}%` } }), h("i.lose", { style: { width: `${100 - p}%` } }), h("b", null, `${p}%`)),
    h("div.odds-out." + outcome, { title: failText || "Nothing is lost" }, mark));
}
