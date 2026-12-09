// Armory view-model: the gear of one character and its Armory, with the compare card of each piece (the same numbers the
// Godot Armory shows: CharacterStats rows before and after wearing it, GearBest's locks and verdicts).
import * as G from "../../gd/runtime";
import { CharacterStats } from "../../game/character_stats";
import { GearBest } from "../../game/gear_best";
import { AccountChest } from "../../sim/account_chest";
import { GearInstance } from "../../sim/gear_instance";
import { GearRecut } from "../../sim/gear_recut";
import { StatMarks } from "../../game/stat_marks";
import { CutView } from "../../game/cut_view";
import type { Game } from "./game";
import { SLOT_NAMES, res } from "./game";
import type { GearItem, Rarity } from "../mock";
import type { StatRow } from "../kit";

export interface ArmoryData {
  slots: string[];
  /** Every piece the character wears or could wear, per slot, worn first. */
  items(): GearItem[];
  /** Wears `item`; returns "" or why not (the Armory is full). */
  wear(item: GearItem): string;
  /** "Equip best": how many slots changed. */
  best(): number;
  totals(): string;
  /** The totals as rows: Defense (Armor), Barrier, Weight carried / capacity, Health. */
  totalRows(): { k: string; v: string; icon?: string }[];
  /** The set bonuses as short chips (cut and pieces) with the full sentence for the focus. */
  bonusChips(): { chip: string; full: string }[];
  /** The set bonuses on now (2 and 4 pieces of one cut), one line each. */
  bonuses(): string[];
  /** Pieces the Armory holds but could not be worn (locked or too heavy). */
}

const RARITY: Rarity[] = ["common", "uncommon", "rare", "unique"];
export const rarityOf = (it: any): Rarity => (it.unique_id ? "unique" : RARITY[Math.max(0, Math.min(2, it.rarity ?? 0))]);
export const iconOf = (it: any): string => {
  const base = GearInstance.base_of(it);
  return "id" in base && base.slot !== undefined && base.art_folder ? `armor/${base.art_folder()}` : `weapons/${base.id}`;
};
/** The cut stamped on a piece of class armor ("" for none and for weapons). */
export const cutName = (p: any): string => { const x = p?.to_instance ? p.to_instance() : p; return x && x.slot !== undefined ? String(CutView.chip_name(CutView.cut_of(x)) ?? "") : ""; };
const kindOf = (k: number) => (k < 1 ? "Weapon" : SLOT_NAMES[k]);

/** The numbers worth a card: what the piece changes, in the order the Godot card shows them. */
const KEYS = ["Armor", "Barrier", "Weight carried", "Combo hit 1", "Combo hit 2", "Combo hit 3", "Unique", "Max Mana", "Health"];
export function compareRows(g: Game, k: number, item: any): StatRow[] {
  const before = CharacterStats.rows(g.fighter(), g.rules, g.config);
  const worn = g.gearOf(k);
  g.place(k, item);
  const after = CharacterStats.rows(g.fighter(), g.rules, g.config);
  g.place(k, worn);
  const rows = CharacterStats.compare(before, after);
  const out: StatRow[] = [];
  for (const r of rows) {
    const label = r.get("label");
    if (!KEYS.includes(label)) continue;
    const d = r.get("delta");
    if (d === 0 && label !== "Weight carried") continue;
    const fmt = r.get("fmt");
    if (["Armor", "Barrier"].includes(label) && r.get("value") === 0 && r.get("after") === 0) continue;
    const mood = label === "Weight carried" ? -Math.sign(r.get("delta")) : r.get("mood");
    out.push({ key: label === "Weight carried" ? "Weight" : label, old: CharacterStats.format(r.get("value"), fmt), now: CharacterStats.format(r.get("after"), fmt), lowerBetter: r.get("better") === 0, mood });
  }
  return out;
}

/** What wearing `item` in slot `k` does to the set bonuses: "Gains ..." / "Loses ..." per bonus (CutView.bonus_changes). */
function bonusChanges(g: Game, k: number, item: any): string[] {
  const before = g.fighter().active_armor();
  const worn = g.gearOf(k);
  g.place(k, item);
  const after = g.fighter().active_armor();
  g.place(k, worn);
  return CutView.bonus_changes(before, after).map((b: any) => `${b.get("gained") ? "Gains" : "Loses"} ${CutView.bonus_text(b)}`);
}

function lockText(g: Game, k: number, item: any): string {
  if (!GearBest.meets(g.sheet, item)) {
    const stats = g.sheet.fighter_stats();
    for (const [key, need] of StatMarks.requirements_of(GearInstance.base_of(item))) if (stats[key] < need) return `Needs ${need} ${StatMarks.NAMES.get(key)}`;
    return "Needs more stats";
  }
  return "";
}

/** One piece as the Armory shows it (tile and compare card against what is worn in slot k). Shared with the Kingdom Bank's gear tab. */
export function gearItem(g: Game, attrTable: any, k: number, it: any, current: any, preferred: string, id: string): GearItem {
    const worn = it === current;
    const meets = GearBest.meets(g.sheet, it);
    const fits = (k < 1 ? GearBest.fits_weapon(g.sheet, g.rules, it) : GearBest.fits(g.sheet, g.rules, it, k - 1));
    const stats = g.sheet.fighter_stats();
    const reqs = StatMarks.requirements_of(GearInstance.base_of(it)).map(([key, need]: any) => ({ label: StatMarks.NAMES.get(key), have: stats[key] ?? 0, need }));
    let why = "";
    if (!meets) why = lockText(g, k, it);
    else if (!fits) why = `Too heavy: ${GearBest.weight_with_item(g.sheet, k, it)} of ${g.rules.carry_capacity(stats)}`;
    const mine = GearBest.score(it, preferred), now = GearBest.score(current, preferred);
    const verdict: GearItem["verdict"] = worn ? "" : !meets || !fits ? "lock" : mine > now ? "up" : mine < now ? "down" : "";
    const attrs: string[] = [];
    for (const code of it.attributes ?? []) attrs.push(attrTable.name_of(code));
    const cut = it.slot !== undefined ? String(CutView.chip_name(CutView.cut_of(it)) ?? "") : "";
    // The cut with its two stat lines, then the set bonuses this piece would switch on or off (2 and 4 pieces of one cut), as the Godot card says them.
    if (cut) { const lines = String(CutView.lines_text(it)); attrs.unshift(lines ? `${cut}: ${lines}` : cut); }
    if (!worn && k >= 1) for (const c of bonusChanges(g, k, it)) attrs.push(c);
    const rarity = rarityOf(it);
    return {
      ref: { item: it, k }, tier: Number(it.tier ?? 0), attrs: (it.attributes ?? []).length, cut, id, icon: iconOf(it), name: it.display_name, slot: kindOf(k), rarity, level: it.gear_level ?? 0, worn, verdict,
      card: {
        icon: iconOf(it), name: it.display_name, sub: `${rarity} · ${kindOf(k).toLowerCase()} · tier ${it.tier}`,
        rows: worn ? compareRows(g, k, it).map((r) => ({ ...r, old: r.now, mood: 0 })) : compareRows(g, k, it), reqs, attrs,
        state: worn ? { text: "Worn now" } : why ? { text: why, kind: "bad" } : verdict === "up" ? { text: "Better for you", kind: "good" } : verdict === "down" ? { text: "Worse than what you wear", kind: "bad" } : { text: "Same as what you wear" },
      },
    };
}

export function armoryData(g: Game): ArmoryData {
  const attrTable = res("res://data/attributes/attribute_table.tres");
  const build = (): GearItem[] => {
    const preferred = g.sheet.owns_gear() ? GearBest.preferred_cut(g.sheet) : "";
    const copies = g.armoryCopies();
    const out: GearItem[] = [];
    for (let k = 0; k < SLOT_NAMES.length; k++) {
      const current = g.gearOf(k);
      const pool: any[] = [];
      for (const it of [...g.sheet.owned, ...copies.keys()]) {
        if (pool.includes(it) || it == null) continue;
        const isWeapon = it.slot === undefined;
        if ((k < 1) !== isWeapon) continue;
        if (k >= 1 && it.slot !== k - 1) continue;
        pool.push(it);
      }
      if (current && !pool.includes(current)) pool.unshift(current);
      for (const it of pool) out.push(gearItem(g, attrTable, k, it, current, preferred, `${k}:${it.id}:${out.length}`));
    }
    return out;
  };
  return {
    slots: SLOT_NAMES,
    items: build,
    wear(item) {
      const { item: it, k } = item.ref;
      const copies = g.armoryCopies();
      const fromArmory = copies.get(it);
      if (!GearBest.wearable(g.sheet, g.rules, k, it)) return "You can't wear that yet.";
      const before = { w: g.sheet.weapons.slice(), a: g.sheet.armor.slice(), owned: g.sheet.owned.slice() };
      if (fromArmory) g.sheet.owned.push(it);
      g.place(k, it);
      // What is no longer worn goes back to the Armory, which must have the room (the piece taken out left one).
      const spares = AccountChest.spares(g.sheet);
      const room = g.chest.free_slots(g.chestConfig) + (fromArmory ? 1 : 0);
      if (spares.length > room) {
        g.sheet.weapons = before.w; g.sheet.armor = before.a; g.sheet.owned = before.owned;
        return "The Armory is full: make room first.";
      }
      if (fromArmory) g.chest.pieces.splice(g.chest.pieces.indexOf(fromArmory), 1);
      for (const s of spares) { g.sheet.owned.splice(g.sheet.owned.indexOf(s), 1); g.chest.pieces.push(g.lootOf(s)); }
      g.save();
      return "";
    },
    best() {
      let n = 0;
      const pref = GearBest.preferred_cut(g.sheet);
      for (let k = 0; k < SLOT_NAMES.length; k++) {
        const cur = g.gearOf(k);
        let top: GearItem | undefined;
        for (const c of build().filter((x) => x.ref.k === k && !x.worn && x.verdict === "up")) if (!top || GearBest.score(c.ref.item, pref) > GearBest.score(top.ref.item, pref)) top = c;
        if (top && GearBest.is_better(top.ref.item, cur, pref) && this.wear(top) === "") n++;
      }
      return n;
    },
    bonusChips: () => CutView.active_bonuses(g.fighter().active_armor()).map((b: any) => ({ chip: `${CutView.chip_name(b.get("cut"))} ${b.get("need")}`, full: CutView.bonus_text(b) })),
    totalRows() {
      const rows = CharacterStats.rows(g.fighter(), g.rules, g.config);
      const v = (l: string) => rows.find((r: any) => r.get("label") === l)?.get("value") ?? 0;
      return [{ k: "Defense", v: String(v("Armor")) }, { k: "Barrier", v: String(v("Barrier")) }, { k: "Weight", v: `${v("Weight carried")} of ${v("Carry capacity")}` }, { k: "Health", v: String(v("Health")), icon: "loot/potion_health" }];
    },
    bonuses: () => CutView.active_bonuses(g.fighter().active_armor()).map((b: any) => CutView.bonus_text(b)),
    totals() {
      const rows = CharacterStats.rows(g.fighter(), g.rules, g.config);
      const v = (l: string) => rows.find((r: any) => r.get("label") === l)?.get("value") ?? 0;
      return `Armor ${v("Armor")} · Barrier ${v("Barrier")} · Weight ${v("Weight carried")} / ${v("Carry capacity")}`;
    },
  };
}
