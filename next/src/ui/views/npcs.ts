// View-models of the courtyard's single-job NPCs: Trainer (stat points), Weapon Master (move picks), Celestial Blacksmith
// (upgrade levels with jewels), Kingdom Bank (gold to the treasury, the level reward), and the Info page (the character's numbers).
import { CharacterSheet } from "../../game/character_sheet";
import { CharacterStats } from "../../game/character_stats";
import { WeaponChoice } from "../../game/weapon_choice";
import { GearUpgrade } from "../../sim/gear_upgrade";
import { GearInstance } from "../../sim/gear_instance";
import { LootItem } from "../../sim/loot_item";
import { ChestRoller } from "../../sim/chest_roller";
import { ChestLoot } from "../../sim/chest_loot";
import { PassiveEffects } from "../../sim/passive_effects";
import type { Game } from "./game";
import { archetypeName, autoSpendOwed, pointsAt, recommendedSpread } from "../../modes/auto_spend";
import { WorldRun } from "../../game/world_run";
import { skillBookData, type SkillView } from "./skills";
import { jobOf, sentenceOf } from "../move_diagram";
import { SLOT_NAMES, STAT_NAMES, res } from "./game";
import { GearBest } from "../../game/gear_best";
import type { GearItem } from "../mock";
import { gearItem, compareRows, cutName, iconOf, rarityOf } from "./armory";
import type { CompareData } from "../kit";

// ---- Trainer ----
export interface TrainerData {
  free(): number; perLevel(): number; stats(): { k: string; v: number; cap: number }[]; add(i: number): string;
  /** Auto-spend: the switch, turning it on or off (on spends what is owed at once; returns that line), and the line for what the Trainer spent on opening. */
  auto(): boolean; setAuto(on: boolean): string; onOpen(): string;
  /** Reset points: how many points the picked levels give (all of them go back), the Recommended spread of `left` points over `draft`, and Confirm (writes the stats, sheds armor that became too heavy, saves). */
  respendTotal(): number; recommended(draft: number[], left: number): number[]; confirm(draft: number[]): void;
}
/** The levels whose points are spent count as picked (the level-up count and the story's "Spend your level" read it, as the Godot level-up page sets it). */
export function markPicked(g: Game): void {
  const sh = g.sheet, per = Math.max(1, Number(g.rules.stat_points_per_level));
  const covered = Math.min(sh.level, Math.max(1, Math.floor(sh.spent_points() / per)));
  if (covered > sh.picked()) sh.picked_level = covered >= sh.level ? -1 : covered;
}
const spentLine = (g: Game, n: number) => n > 0 ? `Auto-spend put ${n} stat point${n === 1 ? "" : "s"} on the ${archetypeName(g.sheet)} build.` : "";
export function trainerData(g: Game): TrainerData {
  return {
    free: () => g.sheet.stat_points_owed(g.rules),
    perLevel: () => g.rules.stat_points_per_level,
    stats: () => CharacterSheet.STAT_KEYS.map((_k: string, i: number) => ({ k: STAT_NAMES[i], v: g.sheet.stats[i], cap: Math.max(60, g.sheet.stats[i]) })),
    add(i) {
      if (g.sheet.stat_points_owed(g.rules) <= 0) return "No points to spend: levels give them.";
      g.sheet.stats[i] += 1;
      markPicked(g);
      g.save();
      return "";
    },
    auto: () => !!g.sheet.auto_spend,
    setAuto(on) {
      g.sheet.auto_spend = on;
      const n = on ? autoSpendOwed(g.sheet, g.rules) : 0;
      g.save();
      return spentLine(g, n);
    },
    onOpen() {
      if (!g.sheet.auto_spend) return "";
      const n = autoSpendOwed(g.sheet, g.rules);
      if (n > 0) g.save();
      return spentLine(g, n);
    },
    respendTotal: () => pointsAt(g.sheet.picked(), g.rules),
    recommended: (draft, left) => recommendedSpread(g.sheet, draft, left),
    confirm(draft) {
      for (let k = 0; k < draft.length; k++) g.sheet.stats[k] = draft[k];
      g.sheet.shed_overweight(g.rules);
      markPicked(g);
      g.save();
    },
  };
}

// ---- Weapon Master ----
export interface MovePick { name: string; note: string; cur: boolean; index: number; id: string; job: string; sentence: string; numbers: string; action: any }
export interface MoveView { slot: string; kind: "ender" | "unique"; picks: MovePick[] }
export interface WeaponMasterData { /** The weapon in hand carries a shield (Hammer, Axe, Flail, Club): its Y button strikes on a tap and blocks on a hold. */ shield?(): boolean; cone(): number; weapon(): string; icon(): string; moves(): MoveView[]; pick(kind: "ender" | "unique", index: number): void }
export function weaponMasterData(g: Game): WeaponMasterData {
  const set = () => WeaponChoice.set_for(WeaponChoice.main_hand(g.sheet));
  return {
    cone: () => Number(g.config.normal_cone_percent ?? 100),
    shield: () => !!g.sheet.weapons[0]?.blocks?.(),
    weapon: () => set()?.display_name ?? "",
    icon: () => (g.sheet.weapons[0] ? iconOf(g.sheet.weapons[0]) : "slots/main_hand"),
    moves() {
      const ms = set();
      if (!ms) return [];
      const now = WeaponChoice.picks(g.sheet, ms);
      const mk = (slot: string, kind: "ender" | "unique", list: any[], cur: number): MoveView => ({
        slot, kind, picks: list.map((a: any, index: number) => { const purpose = String((kind === "ender" ? ms.ender_purposes : ms.unique_purposes)[index] ?? ""); return { name: a.display_name, note: String(purpose || a.description || ""), cur: index === cur, index, id: String(a.id), job: jobOf(purpose, a), sentence: sentenceOf(purpose), numbers: `Frames ${a.startup}/${a.active}/${a.recovery}   Damage ${a.damage_percent}%${a.stamina_cost > 0 ? `   Stamina ${a.stamina_cost}` : ""}${a.health_cost_percent > 0 ? `   Health ${a.health_cost_percent}%` : ""}`, action: a }; }),
      });
      return [mk("Combo ender", "ender", ms.enders, now[0]), mk("Unique", "unique", ms.uniques, now[1])];
    },
    pick(kind, index) {
      const ms = set();
      if (ms && WeaponChoice.pick(g.sheet, ms, kind, index)) g.save();
    },
  };
}

// ---- Celestial Blacksmith ----
export interface ForgePiece { tier?: number; attrs?: number; cut?: string; id: string; ref: any; icon: string; name: string; level: number; rarity: string; where: string; worn: boolean }
export interface BlacksmithData {
  pieces(): ForgePiece[];
  jewels(): { name: string; kind: string; n: number }[];
  card(p: ForgePiece): { card: CompareData; chance: number; cost: number[]; fail: string; next: string; can: string };
  upgrade(p: ForgePiece, roll?: number): string;
}
const JEWEL_NAMES = ["Jewel of Power", "Jewel of Chance", "Jewel of Chaos", "Jewel of Upgrade", "Jewel of Shuffle"];
export function blacksmithData(g: Game): BlacksmithData {
  const forge = new GearUpgrade(g.jewels, g.chest);
  const wornSlot = (p: any) => { const base = GearInstance.is_instance(p) ? p : null; for (let k = 0; k < SLOT_NAMES.length; k++) if (g.gearOf(k) === p || (base && g.gearOf(k) === base)) return k; return -1; };
  const nameOf = (p: any) => (p instanceof LootItem ? p.display_name() : p.display_name);
  const pieces = (): ForgePiece[] => [
    ...g.sheet.owned.map((p: any) => ({ p, where: "worn" })), ...g.chest.pieces.map((p: any) => ({ p, where: "Armory" })),
  ].map(({ p, where }, i) => {
    const base = p instanceof LootItem ? p.item : p;
    return { tier: Number((p instanceof LootItem ? p.to_instance() : p).tier ?? 0), attrs: ((p.attributes ?? []).length), cut: cutName(p), id: `${where}:${i}`, ref: p, icon: iconOf(p instanceof LootItem ? p.to_instance() : p), name: nameOf(p), level: p.gear_level, rarity: rarityOf(p instanceof LootItem ? p : p), where, worn: wornSlot(p) >= 0 && base != null };
  });
  const failText = (level: number) => { const to = g.jewels.failed_level(level); return to < 0 ? "the piece is destroyed" : to === level ? `it stays +${to}` : `it goes back to +${to}`; };
  return {
    pieces,
    jewels: () => [0, 1, 2].map((k) => ({ name: JEWEL_NAMES[k], kind: ["power", "chance", "chaos"][k], n: g.chest.jewels[k] })),
    card(p) {
      const piece = p.ref;
      const kind = forge.next_jewel(piece);
      const chance = kind < 0 ? 0 : forge.chance(piece, []);
      const k = piece instanceof LootItem ? -1 : wornSlot(piece);
      const base = piece instanceof LootItem ? piece.to_instance() : piece;
      let rows: any[] = [];
      if (kind >= 0 && k >= 0) {
        const up = base.$duplicate(); up.gear_level += 1;
        rows = compareRows(g, k, up);
      }
      const why = kind < 0 ? "At the top level." : forge.can_upgrade(piece, [], false) === GearUpgrade.Result.OK ? "" : "No such jewel in the pouch.";
      const wp = p.name;
      return {
        card: { icon: p.icon, name: wp, sub: `${p.rarity} · +${piece.gear_level}${kind >= 0 ? ` → +${piece.gear_level + 1}` : ""}`, rows, reqs: kind >= 0 ? [{ label: JEWEL_NAMES[kind], have: g.chest.jewels[kind], need: 1 }] : [], state: why ? { text: why, kind: "bad" as const } : { text: `${JEWEL_NAMES[kind]}: ${chance}%`, kind: "good" as const } },
        chance, cost: forge.cost(piece, []), fail: kind < 0 ? "" : `Fails: ${failText(piece.gear_level)}`, next: kind < 0 ? "" : JEWEL_NAMES[kind], can: why,
      };
    },
    upgrade(p, roll = Math.floor(Math.random() * 100)) {
      let piece = p.ref;
      if (!(piece instanceof LootItem) && !GearInstance.is_instance(piece)) { const copy = GearInstance.own(piece); g.sheet.replace_item(piece, copy); piece = copy; }
      const r = forge.upgrade(piece, [0, 0, 0], roll, false);
      const R = GearUpgrade.Result;
      if (r === R.DESTROYED) {
        if (piece instanceof LootItem) g.chest.pieces.splice(g.chest.pieces.indexOf(piece), 1);
        else { for (let k = 0; k < SLOT_NAMES.length; k++) if (g.gearOf(k) === piece) g.place(k, null); g.sheet.owned.splice(g.sheet.owned.indexOf(piece), 1); }
      }
      if (r === R.UPGRADED) g.sheet.bump_quest("upgrades_done");
      g.save();
      return r === R.UPGRADED ? `Success: ${nameOf(piece)} is now +${piece.gear_level}.` : r === R.FAILED ? `The jewel failed: ${nameOf(piece)} is +${piece.gear_level}.` : r === R.DESTROYED ? `The Jewel of Chaos failed: ${nameOf(piece)} was destroyed.` : r === R.MAXED ? "It is at the top upgrade level." : "No such jewel in the Armory.";
    },
  };
}

// ---- Kingdom Bank ----
export interface BankData {
  purse(): number; treasury(): number; level(): number; renown(): number;
  /** The jewel choices of the level reward that waits, or []. */
  reward(): { level: number; kinds: { kind: number; name: string }[] };
  give(amount: number): string;
  claim(kind: number): string;
  /** The Gear tab: the Armory's pieces, the Kingdom Bank's pieces and its capacity; `online` when the Kingdom shown is a server Kingdom (its gear is not reached from here yet). */
  online(): boolean;
  gear(): { armory: BankPiece[]; bank: BankPiece[]; capacity: number; armoryCapacity: number };
  /** Armory to the Kingdom Bank / back: "" when it moved, else the sentence why not. */
  put(piece: BankPiece): string;
  take(piece: BankPiece): string;
}
export type BankPiece = GearItem & { piece: any };
export function bankData(g: Game): BankData {
  const k = () => g.kingdom, cfg = g.kingdomConfig;
  return {
    purse: () => g.chest.gold, treasury: () => k().treasury, level: () => k().level(cfg), renown: () => k().renown,
    reward() {
      const lvl = k().reward_waiting(g.who, cfg);
      return lvl === 0 ? { level: 0, kinds: [] } : { level: lvl, kinds: cfg.reward_options(lvl).map((kind: number) => ({ kind, name: JEWEL_NAMES[kind] })) };
    },
    give(amount) {
      if (amount <= 0 || g.chest.gold < amount) return "You don't have that much gold.";
      g.chest.gold -= amount;
      k().give(g.who, amount, g.clock(), cfg);
      g.save();
      return "";
    },
    online: () => g.onlineKingdom,
    gear() {
      const attrTable = res("res://data/attributes/attribute_table.tres"), pref = g.sheet.owns_gear() ? GearBest.preferred_cut(g.sheet) : "";
      const view = (list: any[], tag: string): BankPiece[] => list.map((piece, n) => {
        const it = piece.to_instance(), k = it.slot === undefined ? 0 : it.slot + 1;
        return { ...gearItem(g, attrTable, k, it, g.gearOf(k), pref, `${tag}:${n}:${it.id}`), piece };
      });
      return { armory: view([...g.chest.pieces], "a"), bank: view([...g.chest.kingdom], "b"), capacity: g.chestConfig.kingdom_capacity + PassiveEffects.bank_slots(k().tree_ranks()), armoryCapacity: g.chestConfig.armory_capacity };
    },
    put(b) {
      if (g.onlineKingdom) return "The shared bank's gear is not in this client yet.";
      if (!g.chest.move_to_kingdom(b.piece, g.chestConfig, PassiveEffects.bank_slots(k().tree_ranks()))) return g.chest.pieces.includes(b.piece) ? "The Kingdom Bank is full." : "That piece isn't in the Armory.";
      g.save();
      return "";
    },
    take(b) {
      if (g.onlineKingdom) return "The shared bank's gear is not in this client yet.";
      if (!g.chest.move_to_account(b.piece, g.chestConfig)) return g.chest.kingdom.includes(b.piece) ? "The Armory is full." : "That piece isn't in the Kingdom Bank.";
      g.save();
      return "";
    },
    claim(kind) {
      const lvl = k().reward_waiting(g.who, cfg);
      if (lvl === 0 || !cfg.reward_options(lvl).includes(kind)) return "No reward waits for you.";
      k().claim(g.who, kind, cfg);
      g.chest.jewels[kind] += 1;
      g.save();
      return "";
    },
  };
}

// ---- Info: the character's numbers ----
export interface InfoGear { slot: string; icon: string; name: string; sub: string }
export interface InfoSkill { pic?: SkillView["pic"]; icon: string; name: string; facts: string; text: string }
export interface InfoData { name: string; gear: InfoGear[]; skills: { title: string; list: InfoSkill[] }[]; groups: { title: string; rows: { label: string; value: string; mood?: number }[] }[] }
export function infoData(g: Game): InfoData {
  const rows = CharacterStats.rows(g.fighter(), g.rules, g.config);
  const groups: InfoData["groups"] = [];
  for (const title of CharacterStats.GROUPS) {
    const mine = rows.filter((r: any) => r.get("group") === title).map((r: any) => ({ label: String(r.get("label")), value: CharacterStats.format(r.get("value"), r.get("fmt")) }));
    if (mine.length) groups.push({ title, rows: mine });
  }
  // Gear worn (character_page.gd _build_overview) and the Skills in the slots (_build_skills).
  const gear: InfoGear[] = [];
  for (let k = 0; k < 5; k++) { const it = g.gearOf(k); gear.push({ slot: k < 1 ? "Weapon" : SLOT_NAMES[k] ?? "", icon: it ? iconOf(it) : "", name: it ? it.display_name : "Empty", sub: it ? `${rarityOf(it)} · tier ${it.tier ?? 0}` : "" }); }
  const book = skillBookData(g), lists: InfoData["skills"] = [];
  for (const [title, pick] of [["Specials", (s: any) => !s.isSuper], ["Super", (s: any) => s.isSuper]] as const) {
    const list = book.slots().map((x) => x.skill).filter((x): x is SkillView => !!x && pick(x)).map((x) => ({ pic: x.pic, icon: x.icon, name: x.name, facts: [x.slot, x.purpose, x.level ? `Level ${x.level}` : ""].filter(Boolean).join(" · "), text: x.text }));
    if (list.length) lists.push({ title, list });
  }
  return { name: g.sheet.name, gear, skills: lists, groups };
}

// ---- World desk ----
export interface LandView { id: string; name: string; levels: string; emblem: string; open: boolean; bosses: string[]; /** the field bosses with their portrait (art/icons/<portrait>) and whether each has fallen (a lit brazier) */ yards: { id: string; name: string; portrait: string; beaten: boolean }[]; god: string; godState: "beaten" | "open" | "sealed"; href: string }
export interface WorldDeskData { lands(): LandView[] }
const EMBLEMS: Record<string, string> = { crypt: "menu/dungeon_crypt", graveyard: "menu/dungeon_graveyard", warcamp: "menu/dungeon_warcamp", "ember forge": "menu/dungeon_ember_forge", "troll caverns": "menu/dungeon_troll_caverns", "dragon's roost": "menu/dungeon_dragons_roost" };
/** The land picker of the world desk (world_desk.gd): the six lands with their field bosses and god, open by level. */
export function worldDeskData(g: Game): WorldDeskData {
  return { lands: () => WorldRun.zones_by_level().map((z: any) => {
    const open = WorldRun.is_open(z, g.sheet.level), god = z.arena?.god ?? null;
    const bosses = (z.boss_camps ?? []).map((id: string) => String(z.boss_names?.get?.(id) ?? WorldRun.SHORT_NAMES.get(id) ?? id.charAt(0).toUpperCase() + id.slice(1)));
    const fallen = [...WorldRun.beaten_of(g.sheet, z)].map(String);
    const yards = (z.boss_camps ?? []).map((id: any, i: number) => ({ id: String(id), name: bosses[i], portrait: `bosses/${z.unit_prefix}${id}`, beaten: fallen.includes(String(id)) }));
    return { id: String(z.id), name: String(z.name), levels: `Levels ${z.levels.x} to ${z.levels.y}`, emblem: EMBLEMS[String(z.dungeon_name ?? "").toLowerCase()] ?? "menu/battle", open, bosses, yards,
      god: god ? String(god.display_name) : "", godState: !god ? "sealed" : WorldRun.god_beaten(g.sheet, z) ? "beaten" : open ? "open" : "sealed", href: `world.html?land=${z.id}` };
  }) };
}

// ---- Gambler ----
export interface GamblerData {
  price(): number; purse(): number; slots: string[];
  /** Pays for a piece of `slot` (0 weapon, 1 to 4 armor), puts it in the Armory; returns the words to show and the card of the prize. */
  gamble(slot: number, seed?: number): { ok: boolean; message: string; card?: CompareData };
}
export function gamblerData(g: Game): GamblerData {
  const pool = res("res://data/loot/gear_pool.tres");
  const ranks = () => g.kingdom.tree_ranks();
  const price = () => PassiveEffects.less(ranks(), "artisan_price", g.chestConfig.gamble_price(g.sheet.level));
  return {
    slots: SLOT_NAMES, price, purse: () => g.chest.gold,
    gamble(slot, seed = Math.floor(Math.random() * 0x3fffffff)) {
      if (g.chest.gold < price()) return { ok: false, message: "Not enough gold." };
      const piece = ChestRoller.gamble(g.chestConfig, pool, g.sheet.archetype, slot, g.sheet.level, seed, g.sheet.fighter_stats(), PassiveEffects.percent(ranks(), "artisan_gamble"));
      if (piece == null) return { ok: false, message: "Nothing for that slot today." };
      g.chest.gold -= price();
      const loot = new ChestLoot();
      loot.gear.push(piece);
      const result = g.chest.receive(loot, g.chestConfig);
      g.sheet.bump_quest("gambles_done");
      g.save();
      const inst = piece.to_instance();
      const worn = g.gearOf(slot);
      const rows = compareRows(g, slot, inst);
      return { ok: true, message: result.get("sold").length === 0 ? "It is in your Armory." : `Your Armory was full: it was sold for ${result.get("gold")} gold.`,
        card: { icon: iconOf(inst), name: inst.display_name, sub: `${rarityOf(inst)} · ${SLOT_NAMES[slot].toLowerCase()} · tier ${inst.tier}${worn ? "" : ""}`, rows, reqs: [], state: { text: result.get("sold").length === 0 ? "In your Armory" : "Sold: the Armory was full", kind: result.get("sold").length === 0 ? undefined : "bad" as const } } };
    },
  };
}
