// Where the icons are (port of item_icons.gd and skill_icons.gd). Texture names are paths under art/ without the extension, the
// same names the atlas packs use. A Skill has no art of its own: it is the grey glyph of its effect shape, recolored with its
// element's colors by `recolor.ts`. Weapons and armor pieces have an icon each, found by their id.
import { ELEMENT_COLORS, type Pair } from "./palette";

/** The parts of the data this module reads (raw JSON of art/style/effects.tres and art/human/rig.tres, or any look with the same maps). */
export interface LooksData {
  elements: Record<string, string>;
  projectile_shapes: Record<string, string>;
  area_shapes: Record<string, string>;
  melee_shapes: Record<string, string>;
  buff_types: Record<string, string>;
}
export interface RigData { attack_motions: Record<string, string> }

const MOTION_GLYPHS: [string, string][] = [["kick", "kick"], ["knee", "knee"], ["somersault", "kick"], ["headbutt", "crash"],
  ["charge", "dash"], ["dash", "dash"], ["throw", "throw"], ["knife", "throw"], ["bow", "volley"],
  ["shot", "volley"], ["aim", "volley"], ["barrage", "volley"], ["sweep", "sweep"], ["spin", "spin"],
  ["thrust", "thrust"], ["lunge", "thrust"], ["stab", "thrust"], ["jab", "thrust"], ["smite", "smash"],
  ["smash", "smash"], ["slam", "smash"], ["crush", "smash"], ["knock", "smash"], ["bash", "smash"],
  ["club", "smash"], ["mace", "smash"], ["hammer", "smash"], ["maul", "smash"], ["star_", "smash"],
  ["punch", "fist"], ["haymaker", "fist"], ["uppercut", "fist"], ["straight", "fist"], ["palm", "palm"],
  ["slap", "fist"], ["grab", "fist"], ["clap", "clap"], ["slash", "slash"], ["cut", "slash"],
  ["chop", "slash"], ["hack", "slash"], ["cleave", "slash"], ["reap", "slash"], ["whip", "slash"],
  ["hook", "slash"], ["brand", "slash"], ["kris", "thrust"]];
const CLASS_GLYPHS = ["fist", "slash", "magic", "holy", "volley"];

export const weaponIcon = (weaponId: string): string => `icons/weapons/${weaponId}`;
export const armorIcon = (artFolder: string): string => `icons/armor/${artFolder}`;
export const archetypeIcon = (id: string): string => `icons/archetypes/${id}`;
export const menuIcon = (key: string): string => `icons/menu/${key}`;
export const bossPortrait = (unitId: string): string => `icons/bosses/${unitId}`;
export const slotSilhouette = (slot: "main_hand" | "helm" | "gloves" | "chest" | "pants"): string => `icons/slots/${slot}`;
export const jewelIcon = (kind: string): string => `icons/loot/jewel_${kind.toLowerCase()}`;
export const potionIcon = (kind: "health" | "mana"): string => `icons/loot/potion_${kind}`;
export const GOLD_ICON = "icons/loot/gold_coin";
export const statusGlyph = (id: string): string => `icons/status/${id}`;

/** The element of `a`: its own entry in the effect looks, else its next stage's, else its buff's, else blunt. */
export function skillElement(a: any, looks: LooksData): string {
  let stage = a;
  for (let n = 0; n < 6 && stage; n++) {
    if (looks.elements[stage.id]) return looks.elements[stage.id];
    stage = stage.next_action;
  }
  if (a.self_buff && looks.buff_types[a.self_buff.id]) return looks.buff_types[a.self_buff.id];
  return "blunt";
}

/** The glyph file of `a` in art/icons/skills/ (without the folder). */
export function glyphKey(a: any, looks: LooksData, rig: RigData): string {
  if (a.heal > 0 && a.no_hitbox) return a.heal_radius > 0 ? "heal_wave" : "heal";
  if (a.projectile?.familiar && a.projectile.familiar_look) return `familiar_${a.projectile.familiar_look}`;
  if (a.pass_through) return "dash";
  let stage = a;
  for (let n = 0; n < 6 && stage; n++) {
    if (stage.projectile) return looks.projectile_shapes[stage.id] ?? (stage.projectile.speed > 0 ? "orb" : "pillar");
    if (stage.area_radius > 0) return looks.area_shapes[stage.id] ?? "shockwave";
    if (looks.melee_shapes[stage.id]) return looks.melee_shapes[stage.id];
    stage = stage.next_action;
  }
  const motion: string = rig.attack_motions[a.id] ?? "";
  for (const [word, glyph] of MOTION_GLYPHS) if (motion.includes(word)) return glyph;
  return CLASS_GLYPHS[a.required_class] ?? "slash";
}

/** The stat a Skill needs most: an index into STAT_MARKS, or -1. Needs are in the order of the `requires_*` fields. */
const STAT_MARKS = ["stat_str", "stat_int", "stat_pre", "stat_spi", "stat_dex"];
export function mainStat(a: any): number {
  const needs = [a.requires_strength, a.requires_intelligence, a.requires_dexterity, a.requires_spirit];
  let best = -1, most = 0;
  needs.forEach((n, i) => { if (n > most) { best = i; most = n; } });
  return best;
}

export interface SkillIconSpec {
  /** Texture name of the grey glyph. */
  glyph: string;
  /** [glow, core] of its element, to recolor it with. */
  colors: Pair;
  /** Corner marks: the status it inflicts (bottom right) and the stat it needs most (top right). */
  statusMark?: string;
  statMark?: string;
  /** 0 Special, 1 Super, 2 big Super (2+ bars: framed in red). */
  kind: 0 | 1 | 2;
  /** Stable key for caching the recolored result. */
  key: string;
}

export function skillIcon(a: any, looks: LooksData, rig: RigData, accent?: Pair): SkillIconSpec {
  const glyph = glyphKey(a, looks, rig);
  const element = skillElement(a, looks);
  const physical = element === "blunt" || element === "slash" || element === "pierce";
  const colors = physical && accent && (a.poise ?? 0) >= 1 ? accent : (ELEMENT_COLORS[element] ?? ELEMENT_COLORS.blunt);
  const status = a.hit_status?.id ? String(a.hit_status.id) : undefined;
  const stat = mainStat(a);
  const kind: 0 | 1 | 2 = a.super_cost >= 2 || a.cancels_anything ? 2 : a.super_cost >= 1 ? 1 : 0;
  return {
    glyph: `icons/skills/${glyph}`,
    colors,
    statusMark: status ? statusGlyph(status) : undefined,
    statMark: stat >= 0 ? `icons/skills/marks/${STAT_MARKS[stat]}` : undefined,
    kind,
    key: `${glyph}/${element}/${status ?? ""}/${stat}/${colors[0].toString(16)}`,
  };
}
