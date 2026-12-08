// Stand-in data in the shape the menus need. Phase 1's data layer replaces this: each screen takes
// its data as an argument, so only these objects change when the real game feeds them.
import type { CompareData } from "./kit";

export type Rarity = "common" | "uncommon" | "rare" | "epic" | "legendary" | "unique";
export interface GearItem { ref?: any; tier?: number; attrs?: number; cut?: string; id: string; icon: string; name: string; slot: string; rarity: Rarity; level: number; worn?: boolean; verdict: "up" | "down" | "lock" | ""; card: CompareData }

const mk = (id: string, ic: string, name: string, slot: string, rarity: Rarity, level: number, verdict: GearItem["verdict"], worn: boolean, rows: [string, number, number, boolean?][], need: [string, number, number][], attrs: string[], state: GearItem["card"]["state"]): GearItem => ({
  id, icon: ic, name, slot, rarity, level, worn, verdict,
  card: { icon: ic, name, sub: `${rarity} · ${slot} · tier ${1 + (level > 6 ? 1 : 0)}`, rows: rows.map(([key, old, now, lowerBetter]) => ({ key, old, now, lowerBetter })), reqs: need.map(([label, have, need]) => ({ label, have, need })), attrs, state },
});

export const gear: GearItem[] = [
  mk("chest1", "armor_acolyte_chest", "Acolyte Vestments", "Chest", "rare", 4, "", true, [["Defense", 42, 42], ["Barrier", 30, 30], ["Weight", 6, 6, true]], [["Spirit", 18, 14]], ["+Spirit", "Healing"], { text: "Worn now" }),
  mk("chest2", "armor_acolyte_chest", "Warden Plate", "Chest", "epic", 8, "up", false, [["Defense", 42, 71], ["Barrier", 30, 12], ["Weight", 6, 14, true]], [["Strength", 22, 20], ["Carry", 30, 26]], ["+Poise", "Thorns"], { text: "Better: +29 Defense, but 8 heavier", kind: "good" }),
  mk("chest3", "armor_acolyte_chest", "Cinder Robe", "Chest", "uncommon", 3, "down", false, [["Defense", 42, 28], ["Barrier", 30, 44], ["Weight", 6, 3, true]], [["Intelligence", 11, 14]], ["+Mana"], { text: "Worse for you: Intelligence 11 / 14 needed", kind: "bad" }),
  mk("chest4", "armor_acolyte_chest", "Gravewalker Mail", "Chest", "legendary", 12, "lock", false, [["Defense", 42, 120], ["Barrier", 30, 40], ["Weight", 6, 22, true]], [["Strength", 22, 40], ["Level", 14, 24]], ["+Life steal", "+Poise", "Fear"], { text: "Needs Strength 40 and level 24", kind: "bad" }),
  mk("helm1", "armor_acolyte_helm", "Acolyte Hood", "Helm", "common", 1, "", true, [["Defense", 10, 10], ["Weight", 1, 1, true]], [], [], { text: "Worn now" }),
  mk("gl1", "slots_gloves", "Mender's Gloves", "Gloves", "rare", 5, "up", false, [["Defense", 6, 9], ["Barrier", 4, 10], ["Weight", 1, 1, true]], [["Spirit", 18, 12]], ["+Healing"], { text: "Better in every number", kind: "good" }),
  mk("st1", "weapons_staff", "Acolyte Staff", "Weapon", "common", 2, "", true, [["Damage", 20, 20], ["Spell power", 8, 8], ["Weight", 5, 5, true]], [["Spirit", 18, 8]], [], { text: "Worn now" }),
  mk("st2", "weapons_staff2", "Archmage Staff", "Weapon", "epic", 9, "up", false, [["Damage", 20, 34], ["Spell power", 8, 22], ["Weight", 5, 9, true]], [["Intelligence", 11, 24], ["Carry", 30, 18]], ["+Mana", "Chain"], { text: "Needs Intelligence 24 (you have 11)", kind: "bad" }),
];

export interface SkillNode { icon: string; name: string; text: string; kind: "plain" | "capstone"; taken: boolean; cost: number; default?: boolean; style?: string }
export interface Skill { id: string; icon: string; name: string; slot: string; purpose: string; level: number; mana: number; cast: string; rows: [string, number | string][]; tree: SkillNode[]; budget: [number, number] }
export const skills: Skill[] = [
  { id: "s1", icon: "skills_fireball", name: "Fireball", slot: "Special 1", purpose: "Ranged finisher", level: 9, mana: 25, cast: "0.6 s", rows: [["Damage", 120], ["Range", 9], ["Area", 2], ["Cooldown", "none"]], budget: [6, 8],
    tree: [
      { icon: "nodes_burst", name: "Hotter", text: "+12% damage", kind: "plain", taken: true, cost: 1 },
      { icon: "nodes_blink", name: "Quick hands", text: "Cast 0.1 s faster", kind: "plain", taken: true, cost: 1 },
      { icon: "nodes_burst", name: "Wider blast", text: "+1 area", kind: "plain", taken: true, cost: 2 },
      { icon: "nodes_ally", name: "Cheap flame", text: "-3 Mana", kind: "plain", taken: false, cost: 2 },
      { icon: "skills_fireball", name: "Meteor", text: "Cast 1.4 s, triple damage, huge area", kind: "capstone", taken: false, cost: 4, style: "Destroyer" },
      { icon: "skills_frost", name: "Instant", text: "No cast time, 6 s cooldown", kind: "capstone", taken: false, cost: 4, style: "Skirmisher", default: true },
      { icon: "skills_holy", name: "Chain fire", text: "Jumps to 3 more foes", kind: "capstone", taken: false, cost: 4, style: "Crowd" },
    ] },
  { id: "s2", icon: "skills_frost", name: "Frost Nova", slot: "Special 2", purpose: "Control", level: 5, mana: 30, cast: "0.4 s", rows: [["Damage", 60], ["Range", 4], ["Slow", "2 s"], ["Cooldown", "8 s"]], budget: [3, 8], tree: [] },
  { id: "s3", icon: "skills_heal", name: "Mending Light", slot: "Special 3", purpose: "Heal", level: 12, mana: 35, cast: "0.8 s", rows: [["Heal", 140], ["Range", 6], ["Targets", 1]], budget: [5, 8], tree: [] },
  { id: "su", icon: "skills_holy", name: "Dawnbreak", slot: "Super", purpose: "Burst, 2 bars", level: 3, mana: 0, cast: "1.2 s", rows: [["Damage", 400], ["Area", 5], ["Bars", 2]], budget: [2, 6], tree: [] },
];
export const quests = [
  { icon: "skills_arrow", name: "Rain of arrows", text: "Hit 20 foes with a Special from afar", have: 12, need: 20 },
  { icon: "skills_fist", name: "Fists of the Ashen Monk", text: "Win a Training fight with Combo only", have: 0, need: 1 },
  { icon: "skills_charge", name: "Charge!", text: "Knock back 10 goblins", have: 10, need: 10 },
];

export const buildings = [
  { id: "keep", icon: "castle_keep", name: "Keep", level: 4, max: 10, cost: { gold: 4200, timber: 80, stone: 120 }, secs: 5400, note: "Opens plots and outbuildings" },
  { id: "barracks", icon: "castle_barracks", name: "Barracks", level: 2, max: 8, cost: { gold: 900, timber: 40, stone: 20 }, secs: 1200, note: "More troops in a siege" },
  { id: "market", icon: "castle_market", name: "Market", level: 3, max: 8, cost: { gold: 1500, timber: 60, stone: 30 }, secs: 2100, note: "Cheaper goods" },
  { id: "walls", icon: "castle_walls", name: "Walls", level: 1, max: 8, cost: { gold: 600, timber: 20, stone: 80 }, secs: 900, note: "Raids hurt less" },
  { id: "watch", icon: "castle_watchtower", name: "Watchtower", level: 0, max: 5, cost: { gold: 800, timber: 30, stone: 60 }, secs: 1500, note: "See raids coming" },
  { id: "workshop", icon: "castle_workshop", name: "Workshop", level: 2, max: 6, cost: { gold: 1100, timber: 50, stone: 40 }, secs: 1800, note: "Siege kits" },
];
export const stock = { gold: 8420, food: 310, timber: 140, stone: 95 };
export const queue = [{ name: "Market 3 → 4", left: 840, total: 2100, who: "Mira" }, { name: "Walls 1 → 2", left: 1500, total: 1800, who: "Tobin" }];

export const rooms = [
  { id: "r1", name: "Greywater", members: 5, online: 3, level: 7, mine: true },
  { id: "r2", name: "The Long Table", members: 12, online: 6, level: 11, mine: true },
  { id: "r3", name: "Ash & Oak", members: 3, online: 0, level: 2, mine: false },
];
export const party = [{ name: "Ricardo", cls: "Cleric", lvl: 14, ready: true, host: true }, { name: "Mira", cls: "Barbarian", lvl: 16, ready: true }, { name: "Tobin", cls: "Ranger", lvl: 11, ready: false }, null];

export const stats = [{ k: "Strength", v: 22 }, { k: "Precision", v: 14 }, { k: "Intelligence", v: 11 }, { k: "Spirit", v: 18 }, { k: "Carry", v: 30 }];
export const moves = [
  { slot: "Light", icon: "skills_fist", picks: [{ name: "Jab", note: "Fast, short", cur: true }, { name: "Cross", note: "Slower, more damage" }, { name: "Sweep", note: "Wide" }] },
  { slot: "Medium", icon: "skills_charge", picks: [{ name: "Thrust", note: "Long reach", cur: true }, { name: "Slam", note: "Pushes foes" }] },
  { slot: "Heavy", icon: "skills_axe", picks: [{ name: "Overhead", note: "Big hit", cur: true }, { name: "Spin", note: "All around" }] },
];
export const jewels = [{ name: "Ruby", n: 3 }, { name: "Opal", n: 1 }, { name: "Jade", n: 0 }];
export const wares = [{ icon: "armor_acolyte_helm", name: "Hood of the Gambler", price: 600 }, { icon: "weapons_staff", name: "Rowan Staff", price: 900 }, { icon: "slots_gloves", name: "Thief's Gloves", price: 750 }];
export const lore = [
  { title: "How to fight", text: "Combo on X, Unique on Y. Dodge with B. Specials spend Mana, hits refill it." },
  { title: "Your family", text: "Every fighter starts at level 1 and peaks at 30. Levels give stats only." },
  { title: "The Kingdom", text: "Everyone builds. Renown grows the Kingdom, never your power." },
];
export const looks = { hair: ["Short", "Long", "Braid", "Bald"], skin: ["#f1c9a5", "#d9a374", "#a8704a", "#6b4630"], classes: ["Barbarian", "Wizard", "Ranger", "Cleric", "Gladiator", "Crusader", "Druid", "Assassin", "Scholar", "Monk"] };
