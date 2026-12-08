// The picture of a Survivor run-level card (card_icons.gd): each kind says what it does before its words are read.
// Empower: its axis glyph in the axis's color with the Skill's own icon as a badge; upgrade and evolve: the Skill's icon with an up chevron or
// a crown in the corner; stat: the stat's mark in its color; Magnet and the boons: a glyph each; Second Breath: the Health potion.
import { h, tinted } from "./dom";
import "./m1.css";
import { ELEMENT_COLORS } from "../client/palette";
import { skillIcon } from "../client/icons";
import { viewData } from "../client/view_data";

/** The element color each card glyph takes (CardIcons.TINTS). */
export const CARD_TINTS: Record<string, string> = {
  axis_damage: "rage", axis_cast: "lightning", axis_range: "pierce", axis_area: "nature", axis_poise: "blunt", axis_duration: "ice", axis_knock: "slash",
  axis_cost: "arcane", axis_heal: "sacred", boon_speed: "ki", boon_area: "fire", boon_recovery: "arcane", magnet: "lightning", stat_health: "rage",
  mark_up: "holy", mark_evolve: "holy", skill_point: "holy",
};
const STAT_KEYS = ["str", "int", "pre", "spi"], STAT_COLOR = ["#d2504f", "#4a7fd0", "#6fbf5a", "#e8b84a"];
const hex = (n: number) => "#" + n.toString(16).padStart(6, "0");
const el = (e: string) => hex((ELEMENT_COLORS[e] ?? ELEMENT_COLORS.blunt)[0]);

export interface CardPic { base: { spec: string; tint: string }; badge?: { spec: string; tint: string }; mark?: { spec: string; tint: string } }

/** The glyph id of a card (CardIcons.glyph_of): "" for a kind with no picture. */
export function glyphOf(card: any): string {
  const g = (k: string) => (card.get ? card.get(k) : card[k]);
  switch (String(g("kind"))) {
    case "empower": return `axis_${g("axis")}`;
    case "upgrade": return "mark_up";
    case "evolve": return "mark_evolve";
    case "boon": return `boon_${g("boon")}`;
    case "magnet": return "magnet";
    case "heal": return "potion_health";
    case "stat": { const k = Number(g("stat") ?? -1); return k >= 0 && k < 4 ? `stat_${["strength", "intelligence", "dexterity", "spirit"][k]}` : k === 5 ? "stat_health" : ""; }
  }
  return "";
}

/** What to draw for a card (null when its kind has none). */
export function cardPic(card: any): CardPic | null {
  const id = glyphOf(card);
  if (!id) return null;
  const g = (k: string) => (card.get ? card.get(k) : card[k]);
  const skill = g("skill");
  const vd = viewData();
  const skillPic = (): { spec: string; tint: string } | undefined => {
    if (!skill || !vd) return undefined;
    try { const s = skillIcon(skill, vd.looks, vd.rig); return { spec: s.glyph.replace(/^icons\//, ""), tint: hex(s.colors[0]) }; } catch { return undefined; }
  };
  const kind = String(g("kind"));
  if (id === "potion_health") return { base: { spec: "loot/potion_health", tint: "" } };
  if (kind === "stat" && id !== "stat_health") { const i = ["strength", "intelligence", "dexterity", "spirit"].indexOf(id.slice(5)); return { base: { spec: `skills/marks/stat_${STAT_KEYS[i]}`, tint: STAT_COLOR[i] } }; }
  const own = { spec: `cards/${id}`, tint: el(CARD_TINTS[id] ?? "holy") };
  if (kind === "empower") return { base: own, badge: skillPic() };
  if (kind === "upgrade" || kind === "evolve") { const sk = skillPic(); return sk ? { base: sk, mark: own } : { base: own }; }
  return { base: own };
}

/** The card's picture as an element: the glyph, a Skill badge on a dark disc bottom right, a mark top left. */
export function cardArt(card: any, size = 72): HTMLElement | null {
  const p = cardPic(card);
  if (!p) return null;
  const disc = (c: { spec: string; tint: string }, px: number, pos: Record<string, string>) => h("span.cpic-disc", { style: { width: `${px + 6}px`, height: `${px + 6}px`, ...pos } }, tinted(c.spec, c.tint, px));
  return h("div.cpic", { style: { width: `${size}px`, height: `${size}px` }, "data-glyph": glyphOf(card) }, tinted(p.base.spec, p.base.tint, size),
    p.badge ? disc(p.badge, Math.round(size * 0.34), { right: "-6px", bottom: "-6px" }) : null, p.mark ? disc(p.mark, Math.round(size * 0.46), { left: "-8px", top: "-8px" }) : null);
}
