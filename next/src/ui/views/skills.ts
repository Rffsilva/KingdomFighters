// Skill book view-model: the equipped Skills, every learned one, their trees (nodes with ranks, paid from the points the
// Skill's level earns), and the Skill quests. All of it from CharacterSheet, SkillUpgrades and SkillQuests.
import * as G from "../../gd/runtime";
import { SkillUpgrades } from "../../game/skill_upgrades";
import { SkillQuests } from "../../game/skill_quests";
import { SkillPurposes } from "../../game/skill_purposes";
import { agilityWord, type Game } from "./game";
import { CharacterSheet } from "../../game/character_sheet";
import { StatMarks } from "../../game/stat_marks";
import { ActionData } from "../../sim/action_data";
import { picOf, type SkillPic } from "../skill_pic";

export interface SkillNode { parent: string; id: string; icon: string; name: string; text: string; kind: "plain" | "capstone"; rank: number; ranks: number; /** can be taken now */ open: boolean; /** parent not taken yet */ locked: boolean; default?: boolean; style?: string }
export interface SkillView {
  /** the recolored picture spec (null before the view data is installed) and the school ("Neutral", "Melee", "Magic", "Holy", "Ranged") */ pic: SkillPic | null; school: string;
  purposeText: string; chart: Record<string, number>; ref: any; /** a Super (the Super slot), else a Special */ isSuper: boolean; id: string; icon: string; name: string; slot: string; purpose: string; level: number; mana: number; /** bars of the Super gauge a Super costs, 0 for a Special */ bars: number; cast: string; text: string;
  rows: [string, number | string][]; tree: SkillNode[]; points: [number, number]; xp: number;
}
export interface QuestView { icon: string; name: string; text: string; have: number; need: number }
export interface SkillBookData {
  equipped(): SkillView[];
  learned(): SkillView[];
  quests(): QuestView[];
  /** Spends a point on a node (with the nodes it hangs from). Returns "" or why not. */
  pick(skill: SkillView, nodeId: string): string;
  reset(skill: SkillView): void;
  /** Puts a learned Skill in set slot `slot` (0 to 3). */
  equip(skill: SkillView, slot: number): string;
  slotNames: string[];
  /** The four Skill slots in the order the book shows them (Special 1, Special 2, Special 3, Super), each with what it holds. */
  slots(): SlotView[];
  /** The learned Skills a slot can take, each with why it cannot be worn yet ("" when it can) and where else it is worn. */
  choices(slot: number): ChoiceView[];
  /** Puts a Skill (or nothing) in a slot (skill_stand.gd `put_skill`); a Skill worn in another slot moves here and the one here goes there. Returns "" or why not. */
  put(slot: number, skill: SkillView | null): string;
  /** The saved recommended Skill for a slot is not a thing in Godot; the recommended build is stats (Trainer). */
}
export interface SlotView { slot: number; name: string; isSuper: boolean; skill: SkillView | null }
export interface ChoiceView { skill: SkillView; why: string; worn: boolean; elsewhere: string }
/** The slots in the order the Godot book lays them out (characters_screen.gd SKILL_SLOT_ORDER). */
export const SLOT_ORDER = [0, 1, 3, 2];

export const SLOT_NAMES = ["Special 1", "Special 2", "Super", "Special 3"];
/** A glyph from art/icons/skills/ for a Skill: what it does, else its weapon class (the Godot icon's rule, without the effect looks). */
export function skillGlyph(a: any): string {
  if (a.heal > 0 && a.no_hitbox) return a.heal_radius > 0 ? "heal_wave" : "heal";
  if (a.projectile?.familiar && a.projectile.familiar_look) return `familiar_${a.projectile.familiar_look}`;
  if (a.pass_through) return "dash";
  const id = String(a.id);
  for (const [w, glyph] of [["frost", "frost"], ["fire", "fireball"], ["flame", "flames"], ["meteor", "meteor"], ["lightning", "lightning"], ["thunder", "lightning"], ["quake", "quake"], ["root", "roots"], ["thorn", "thorns"], ["nova", "nova"], ["arrow", "arrow"], ["volley", "volley"], ["smite", "holy_light"], ["holy", "holy"], ["heal", "heal"], ["whirl", "spin"], ["spin", "spin"], ["charge", "dash"], ["dash", "dash"], ["throw", "throw"], ["knife", "knife"], ["slash", "slash"], ["sweep", "sweep"], ["slam", "smash"], ["smash", "smash"], ["punch", "fist"], ["kick", "kick"], ["roar", "roar"], ["shock", "shockwave"], ["bolt", "spark"], ["orb", "orb"], ["rune", "rune"], ["sigil", "sigil"], ["chain", "chain"], ["tornado", "tornado"], ["gale", "gale"], ["trap", "crawl_rune"]])
    if (id.includes(w)) return glyph;
  if (a.projectile) return "missile";
  if (a.area_radius > 0) return "nova";
  return ["fist", "slash", "magic", "holy", "volley"][a.required_class] ?? "neutral";
}
const iconOfSkill = (a: any) => `skills/${skillGlyph(a)}`;

function nodeView(skill: any, n: any, picks: string[], styles: Map<string, string>): SkillNode {
  const id = String(n.get("id")), ranks = n.get("ranks") ?? 1, cap = SkillUpgrades.is_capstone(n);
  const rank = SkillUpgrades.rank_of(picks, id);
  const parent = String(n.get("parent") ?? "");
  const open = SkillUpgrades.choices(skill, picks).includes(id);
  const icon = String(n.get("icon") ?? "");
  return {
    parent, id, icon: icon || iconOfSkill(skill), name: String(n.get("name")), text: String(n.get("text")),
    kind: cap ? "capstone" : "plain", rank, ranks, open, locked: !open && rank === 0 && parent !== "" && SkillUpgrades.rank_of(picks, parent) === 0,
    default: cap && SkillUpgrades.default_capstone(skill) === id, style: cap ? (styles.get(String(n.get("style") ?? "")) ?? "") : undefined,
  };
}

/** A Skill's star chart scores (data/skill_charts.json, by the Skill's resource path); {} when it has none. */
let charts: any;
function chartOf(a: any): Record<string, number> {
  if (!charts) { try { charts = JSON.parse(String(G.ext("FileAccess").get_file_as_string("res://data/skill_charts.json")) || "{}"); } catch { charts = {}; } }
  return charts[a.data_path()] ?? {};
}

function xpFraction(xp: number): number { const p = SkillUpgrades.progress(xp); return p.y ? p.x / p.y : 1; }

function view(g: Game, a: any, slot: string): SkillView {
  const styles = new Map<string, string>(SkillUpgrades.styles(g.sheet.archetype).map((x: any) => [String(x.get("id")), String(x.get("name"))] as [string, string]));
  const level = g.sheet.skill_level(a);
  const picks: string[] = g.sheet.upgrade_picks(a).map(String);
  const effective = SkillUpgrades.effective(a, picks, level).map(String);
  const nums = SkillUpgrades.numbers(SkillUpgrades.bake(a, effective));
  const rows: [string, number | string][] = [];
  for (const k of nums.keys()) {
    if (["Startup", "Recovery", "Poise", "Mana"].includes(k)) continue;
    rows.push([String(k), k.endsWith(" lasts") ? `${(nums.get(k) / 60).toFixed(1)} s` : nums.get(k)]);
  }
  return {
    pic: picOf(a), school: String(ActionData.skill_class_name(a.required_class ?? 0)), ref: a, isSuper: g.sheet.supers.includes(a), id: a.id, icon: iconOfSkill(a), name: a.display_name, slot, purpose: String(SkillPurposes.name_for(a) ?? ""), purposeText: String(SkillPurposes.text_of(SkillPurposes.id_for(a)) ?? ""), chart: chartOf(a), level, mana: a.mana_cost, bars: G.int(a.super_cost ?? 0), cast: `${(a.startup / 60).toFixed(1)} s`, text: agilityWord(String(a.description ?? "")),
    rows, tree: SkillUpgrades.has_tree(a) ? SkillUpgrades.nodes(a).map((n: any) => nodeView(a, n, picks, styles)) : [],
    points: [picks.length, SkillUpgrades.points_at(level)], xp: xpFraction(G.int(g.sheet.skill_xp.get(a.data_path()) ?? 0)),
  };
}

export function skillBookData(g: Game): SkillBookData {
  return {
    slotNames: SLOT_NAMES,
    equipped: () => g.sheet.set_skills.map((a: any, i: number) => (a ? view(g, a, SLOT_NAMES[i]) : null)).filter(Boolean) as SkillView[],
    learned: () => [...g.sheet.specials, ...g.sheet.supers].filter((a: any) => !g.sheet.set_skills.includes(a)).map((a: any) => view(g, a, "Learned")),
    quests() {
      const out: QuestView[] = [];
      for (const t of SkillQuests.visible_themes(g.sheet)) {
        const step = SkillQuests.next_step(g.sheet, t);
        if (step.$is_empty()) continue;
        const a = SkillQuests.skill_of(step);
        const goal = SkillQuests.goal(g.sheet, t, step);
        out.push({ icon: a ? iconOfSkill(a) : "skills/neutral", name: a ? a.display_name : String(t.get("name") ?? t.get("id")), text: SkillQuests.quest_text_for(g.sheet, t, step), have: goal.x, need: goal.y });
      }
      return out;
    },
    pick(skill, id) {
      const node = skill.tree.find((n) => n.id === id);
      // Why a node cannot be taken, in words (a full node, the second capstone and a node too far down are three different answers).
      if (node && node.rank >= node.ranks) return `${node.name} is already taken.`;
      if (node?.kind === "capstone" && skill.tree.some((n) => n.kind === "capstone" && n.rank > 0)) return "A Skill has one capstone. Reset the tree to take another.";
      if (!g.sheet.points_left(skill.ref)) return "No points left: this Skill levels by use.";
      if (!g.sheet.pick_toward(skill.ref, id)) return node?.kind === "capstone" ? `A capstone opens after ${SkillUpgrades.capstone_points()} points in the nodes.` : "Not enough points for the nodes above it.";
      g.save();
      return "";
    },
    reset(skill) { g.sheet.reset_tree(skill.ref); g.save(); },
    slots: () => SLOT_ORDER.map((k) => { const a = g.sheet.set_skills[k]; return { slot: k, name: SLOT_NAMES[k], isSuper: k === 2, skill: a ? view(g, a, SLOT_NAMES[k]) : null }; }),
    choices(slot) {
      const p = g.fighter(), hands = CharacterSheet.hands(p);
      const list: any[] = slot === 2 ? g.sheet.supers : g.sheet.specials;
      return list.map((a: any) => {
        let why = "";
        if (!CharacterSheet.meets(a, p)) {
          const miss = StatMarks.requirements_of(a).filter(([key, need]: any) => Number((p as any)[key] ?? 0) < need).map(([key, need]: any) => `${StatMarks.NAMES.get(key)} ${need} (you have ${Number((p as any)[key] ?? 0)})`);
          why = `Locked: needs ${miss.join(", ")}`;
        } else if (!CharacterSheet.usable(a, hands)) why = `Locked: needs a ${ActionData.skill_class_name(a.required_class)} weapon in hand`;
        const at = g.sheet.set_skills.findIndex((x: any, k: number) => k !== slot && x === a);
        return { skill: view(g, a, at >= 0 ? SLOT_NAMES[at] : "Learned"), why, worn: g.sheet.set_skills[slot] === a, elsewhere: at >= 0 ? SLOT_NAMES[at] : "" };
      });
    },
    put(slot, skill) {
      if (skill) {
        const kind: any[] = slot === 2 ? g.sheet.supers : g.sheet.specials;
        if (!kind.includes(skill.ref)) return "Not learned yet: see the Quests tab.";
        const c = this.choices(slot).find((x) => x.skill.ref === skill.ref);
        if (c?.why) return c.why;
        const at = g.sheet.set_skills.findIndex((x: any, k: number) => k !== slot && x === skill.ref);
        // A Skill worn in another slot moves here; what was here takes its place (a swap), so no slot is emptied by accident.
        if (at >= 0) g.sheet.set_skills[at] = g.sheet.set_skills[slot] ?? null;
      }
      g.sheet.set_skills[slot] = skill ? skill.ref : null;
      g.save();
      return "";
    },
    equip(skill, slot) {
      const kind = slot === 2 ? 1 : 0;
      if ((kind === 1 ? g.sheet.supers : g.sheet.specials).includes(skill.ref) === false) return slot === 2 ? "That slot takes a Super." : "That slot takes a Special.";
      g.sheet.set_skills[slot] = skill.ref;
      g.save();
      return "";
    },
  };
}
