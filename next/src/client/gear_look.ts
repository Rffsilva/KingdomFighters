// What a fighter wears and holds besides the layered parts, for the painter: gloves and wraps over the arms, the shield in the off
// hand, a held book, the glow and sparks of gear at its glow level, the family sash, a transformation's crown, an echo charm and the
// pile of bones. Port of the choosing half of character_painter.gd (`_draw_arm`, `_held_in`, `_two_hand_book`, `_glows`,
// `_draw_sparks`, `_draw_sash`, `helm_of`, `_echo_of`). View-side only: it reads the sim and never writes it.
import * as G from "../gd/runtime";
import type { BookView, GearView, PartSpec } from "./contract";
import { viewData } from "./view_data";

/** art/weapons/<id>/arm.png: the wraps and fists worn over the hand (art/weapons/*, listed because the art is looked up by name). */
export const WRAP_ART = new Set(["dawnfist_wraps", "iron_lotus_fists", "novice_wraps", "wraps_of_light"]);
/** art/armor/<token>/body_<dir>: a race's echo charm over the chest of a Race Fighter (character_painter.gd ECHO_CHARMS). */
export const ECHO_CHARMS: Record<string, string> = {
  goblin: "echo_goblin_charm", skeleton: "echo_skeleton_charm", orc: "echo_orc_charm", troll: "echo_troll_charm", demon: "echo_demon_charm", dragonkin: "echo_dragonkin_charm",
};
/** Where the BONES_DROP, BONES_STIR_TICKS and BONES_SHAKE numbers of character_painter.gd live: the painter reads them from here. */
export const BONES = { drop: 11, stirTicks: 60, shakePx: 1.6, shakeSpeed: 1.9 };
const FALLBACK_JEWEL = { glow_from_level: 10, shine_from_level: 3 };

const colorOf = (c: any, fallback = 0xffffff): number => {
  const h = typeof c === "string" ? c : c?.$color;
  return h && h.length >= 7 ? parseInt(h.slice(1, 7), 16) : fallback;
};
/** A list of colors from the rig: an array of {$color}, or the exporter's text for a PackedColorArray, "[(r, g, b, a), ...]". */
export function colorList(v: any): number[] {
  if (Array.isArray(v)) return v.map((c) => colorOf(c));
  if (typeof v !== "string") return [];
  const out: number[] = [];
  for (const m of v.matchAll(/\(([^)]*)\)/g)) {
    const n = m[1].split(",").map((x) => Math.round(Math.max(0, Math.min(1, Number(x))) * 255));
    out.push((n[0] << 16) | (n[1] << 8) | n[2]);
  }
  return out;
}
const num2 = (v: any, d: [number, number]): [number, number] => {
  if (Array.isArray(v) && v.length >= 2) return [Number(v[0]), Number(v[1])];
  if (v?.$v2) return [v.$v2[0], v.$v2[1]];
  if (typeof v === "string") { const n = v.replace(/[()]/g, "").split(",").map(Number); if (n.length >= 2 && n.every((x) => !Number.isNaN(x))) return [n[0], n[1]]; }
  return d;
};

/** The jewel table's level thresholds (gear shows a shine from `shine_from_level` and a glow from `glow_from_level`). */
export function jewelLevels(): { glow_from_level: number; shine_from_level: number } {
  try { const t = G.res("res://data/loot/jewel_table.tres"); return { glow_from_level: Number(t.glow_from_level), shine_from_level: Number(t.shine_from_level) }; } catch { return FALLBACK_JEWEL; }
}

/** The weapon's book entry in the rig (`books`), if its family is one: where it is held and whether both hands hold it. */
export function bookOf(rig: any, w: any): BookView | undefined {
  if (!w) return undefined;
  const e = rig?.books?.[String(w.family_id())];
  if (!e) return undefined;
  return { anchor: num2(e.anchor, [0.5, 0.5]), turns: !!e.turns, both: !!e.both_hands && !!w.two_handed };
}

/** The shield prop a shield weapon carries (shield_prop.gd): its art id, or "" for none. */
export function shieldLookOf(w: any): string {
  return w && w.shield && !w.two_handed && w.shield_look ? String(w.shield_look) : "";
}

/** The pieces a fighter wears and holds, for the glow rules (`_glows`, `_draw_sparks`). */
function pieces(s: any): any[] {
  return [s.helm, s.gloves, s.chest, s.pants, s.weapon].filter(Boolean);
}

/** The glow outline of a fighter: a color and how strong (0..1), or none (rig.glow_colors, preglow_*, the jewel table's thresholds). */
export function glowOf(s: any, rig: any): { color: number; k: number } | null {
  const J = jewelLevels();
  const colors = colorList(rig?.glow_colors);
  const pre = Number(rig?.preglow_level ?? 6);
  let best = 0;
  for (const p of pieces(s)) best = Math.max(best, Number(p.gear_level) || 0);
  if (best < Math.min(J.glow_from_level, pre) || !colors.length) return null;
  if (best < J.glow_from_level) {
    // Fainter the further the piece is from its glow level.
    return { color: colorOf(rig?.preglow_color, 0xfff1c4), k: Number(rig?.preglow_alpha ?? 0.55) * ((best - pre + 1) / Math.max(J.glow_from_level - pre, 1)) };
  }
  return { color: colors[Math.min(best - J.glow_from_level, colors.length - 1)], k: 1 };
}

/** The sparks' color (the best piece's glow color brightened toward white), or undefined below the glow level. */
export function sparksOf(s: any, rig: any): number | undefined {
  const J = jewelLevels();
  const colors = colorList(rig?.glow_colors);
  let best = 0;
  for (const p of pieces(s)) best = Math.max(best, Number(p.gear_level) || 0);
  if (best < J.glow_from_level || !colors.length || !(Number(rig?.spark_ticks) > 0)) return undefined;
  const c = colors[Math.min(best - J.glow_from_level, colors.length - 1)];
  const mix = (v: number) => Math.round(v + (255 - v) * 0.45);
  return (mix((c >> 16) & 255) << 16) | (mix((c >> 8) & 255) << 8) | mix(c & 255);
}

/** The gloves, wraps, shield and sparks of a fighter (character_painter.gd `_draw_arm`, `_held_in`, ShieldProp). */
export function gearOf(s: any): GearView | undefined {
  const rig = viewData()?.rig;
  const g: GearView = {};
  if (s.gloves) g.gloves = { folder: `armor/${s.gloves.art_folder()}`, level: Number(s.gloves.gear_level) || 0 };
  const w = s.weapon;
  if (w && !bookOf(rig, w) && WRAP_ART.has(String(w.id))) g.wrap = { folder: `weapons/${w.id}`, level: Number(w.gear_level) || 0 };
  const sl = shieldLookOf(w);
  if (sl) g.shield = { pattern: `weapons/${sl}/weapon_{d}`, level: 0 };
  const sp = sparksOf(s, rig);
  if (sp !== undefined) g.sparks = sp;
  return g.gloves || g.wrap || g.shield || g.sparks !== undefined ? g : undefined;
}

/** The transformation crown a fighter wears while in a form (`form_crown`, `helm_of`): the art folder under art/armor, or "". */
export function crownOf(f: any): string {
  const b = f.buff;
  if (!b || f.status === 4 /* FighterState.Status.KO */ || !b.is_form?.()) return "";
  try {
    const crown = G.res(`res://data/form_gear/${b.id}_crown.tres`);
    return crown ? String(crown.art_folder()) : "";
  } catch { return ""; }
}

/** The family sash over the chest armor (`_draw_sash`): a part dyed the family color, or none when the family has no color. */
export function sashOf(look: any): PartSpec | undefined {
  const c = look?.family;
  if (!c || !(c.a > 0)) return undefined;
  const to = (v: number) => Math.round(Math.max(0, Math.min(1, v)) * 255);
  return { slot: "sash", pattern: "human/sash/sash_{d}", tint: (to(c.r) << 16) | (to(c.g) << 8) | to(c.b) };
}
