// A Skill's picture in menus (skill_icons.gd, skill_stand.gd): the grey glyph of its effect recolored with its element's colors, the
// stat it needs most and the status it inflicts as corner marks, its Mana cost (Super bars as pips) and its school.
import "./review_a.css";
import { h, artUrl } from "./dom";
import { skillIcon } from "../client/icons";
import { viewData } from "../client/view_data";
import { ActionData } from "../sim/action_data";

export interface SkillPic { glyph: string; glow: number; core: number; status?: string; stat?: string; kind: 0 | 1 | 2; mana: number; bars: number; school: string; key: string }

/** What a Skill's tile draws (null before the view data is installed: the caller keeps its flat icon). */
export function picOf(a: any): SkillPic | null {
  const vd = viewData();
  if (!vd) return null;
  try {
    const s = skillIcon(a, vd.looks, vd.rig);
    return { glyph: s.glyph, glow: s.colors[0], core: s.colors[1], status: s.statusMark, stat: s.statMark, kind: s.kind, mana: Number(a.mana_cost ?? 0), bars: Number(a.super_cost ?? 0), school: String(ActionData.skill_class_name(a.required_class ?? 0)), key: s.key };
  } catch { return null; }
}

const hex = (c: number) => [(c >> 16) & 255, (c >> 8) & 255, c & 255];
const mix = (a: number[], b: number[], t: number) => a.map((v, i) => v + (b[i] - v) * t);
const cache = new Map<string, string>();
/** The glyph recolored as the HUD does it (recolor.ts): darkest grey near-black of the glow, mid greys the glow, white the core. Set on the img when it has loaded. */
function recolored(img: HTMLImageElement, p: SkillPic) {
  const hit = cache.get(p.key);
  if (hit) { img.src = hit; return; }
  const src = new Image();
  src.onload = () => {
    const S = 96, c = document.createElement("canvas"); c.width = c.height = S;
    const g = c.getContext("2d", { willReadFrequently: true })!;
    g.drawImage(src, 0, 0, S, S);
    const data = g.getImageData(0, 0, S, S), d = data.data, glow = hex(p.glow), core = hex(p.core), dark = glow.map((v) => v * 0.2);
    const ramp: number[][] = [];
    for (let v = 0; v < 256; v++) { const l = Math.min(1, v / 255 / 0.7); ramp.push(l < 0.5 ? mix(dark, glow, l / 0.5) : mix(glow, core, (l - 0.5) / 0.5)); }
    for (let i = 0; i < d.length; i += 4) { if (!d[i + 3]) continue; const q = ramp[Math.round(d[i] * 0.299 + d[i + 1] * 0.587 + d[i + 2] * 0.114)]; d[i] = q[0]; d[i + 1] = q[1]; d[i + 2] = q[2]; }
    g.putImageData(data, 0, 0);
    try { const url = c.toDataURL(); cache.set(p.key, url); img.src = url; } catch { img.src = artUrl(`${p.glyph}.png`); }
  };
  src.onerror = () => { img.style.visibility = "hidden"; };
  src.src = artUrl(`${p.glyph}.png`);
}

const SCHOOL_LETTER: Record<string, string> = { Neutral: "N", Melee: "M", Magic: "I", Holy: "H", Ranged: "R" };
/** The tile picture: `big` adds the stat and status marks (the card and the tree), small keeps the school and the Mana mark. */
export function skillTile(p: SkillPic, big = false, name = ""): HTMLElement {
  const img = h("img.skp-g", { alt: "", draggable: "false" }) as HTMLImageElement;
  recolored(img, p);
  const cost = p.kind ? h("span.skp-cost.bars", { title: `${p.bars || 1} Super bar${(p.bars || 1) === 1 ? "" : "s"}` }, ...Array.from({ length: Math.max(1, p.bars) }, () => h("i"))) : p.mana > 0 ? h("span.skp-cost.mana", { title: `${p.mana} Mana` }, p.mana) : null;
  const tile = h("span.skp" + (p.kind === 2 ? ".big-super" : p.kind === 1 ? ".super" : "") + (big ? ".lg" : ""), { "data-school": p.school, "data-glyph": p.glyph.replace("icons/skills/", ""), title: name || null },
    img, h("span.skp-school", { title: p.school }, SCHOOL_LETTER[p.school] ?? "N"), cost,
    big && p.stat ? h("img.skp-mark.stat", { src: artUrl(p.stat + ".png"), alt: "" }) : null,
    big && p.status ? h("img.skp-mark.status", { src: artUrl(p.status + ".png"), alt: "" }) : null);
  tile.style.setProperty("--glow", "#" + p.glow.toString(16).padStart(6, "0"));
  return tile;
}
