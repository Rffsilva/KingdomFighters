// What the Open World, Survivor and Battles pay into the browser save (kf.next.save.v2, shared with the courtyard): XP to the character, gold and gear to
// the account's chest. Local first, like the dungeons' payChest. A page started with ?class= is a test play and pays nothing; otherwise the saved
// character plays (a new Barbarian is made when there is none).
import { autoSpendOnLevel } from "./auto_spend";
import * as G from "../gd/runtime";
import { AccountVault } from "../game/account_vault";
import { AccountChest } from "../sim/account_chest";
import { XpRules } from "../sim/xp_rules";
import { xpTenthsPay, survivorCoins } from "./feast";
import { GearBest } from "../game/gear_best";
import { LootItem } from "../sim/loot_item";
import { loadSave, newSheet, writeSave, type Save } from "../client/local_save";

/** The save a mode page plays with: none for a ?class= test play, else the stored one (made fresh when missing). */
export function pageSave(q: URLSearchParams): Save | undefined {
  if (q.has("class")) return undefined;
  return loadSave() ?? { sheet: newSheet("barbarian", 1), chest: new AccountChest() };
}

/** The player's fighter built from the saved character (gear, Skills, stats), as the courtyard does. */
export function heroStats(save: Save): any {
  const cat = G.res("res://data/training_catalog.tres");
  return save.sheet.to_preset(cat.presets, G.res("res://data/fighters/player.tres"));
}

const cfg = () => G.res("res://data/loot/chest_config.tres");
const pool = () => G.res("res://data/loot/gear_pool.tres");
export const lootConfig = cfg, gearPool = pool;

/** A gear piece's name for the results line (display_name is a method on a gear piece, a plain field on a record). */
export function itemName(g: any): string {
  const n = typeof g?.display_name === "function" ? g.display_name() : g?.display_name ?? g?.name ?? g?.id;
  return String(n || "Gear");
}

export interface Paid { xp: number; levels: number; gold: number; items: string[] }
export const nothing = (): Paid => ({ xp: 0, levels: 0, gold: 0, items: [] });

/** The XP a payment really gives: none at the top level, so a result line never promises XP that was not added. */
export function xpGiven(save: Save, xp: number): number {
  return save.sheet.level >= Number(AccountVault.rules().max_level) ? 0 : Math.max(0, xp);
}

export function payXp(save: Save, xp: number): number {
  if (xp <= 0) return 0;
  const levels = Number(save.sheet.gain_xp(xp, AccountVault.rules(), G.res("res://data/xp_config.tres"), xpTenthsPay(save.chest)));
  autoSpendOnLevel(save.sheet, levels);
  return levels;
}

/** The XP strip of the HUD for a saved character: what the sheet holds plus `pending` (this outing's XP, not yet paid), as a fraction of the way to the next level. */
export function xpFraction(save: Save | undefined, pending = 0): number {
  if (!save) return 0;
  const need = Number(XpRules.xp_to_next(G.res("res://data/xp_config.tres"), save.sheet.level, AccountVault.rules().max_level));
  return need > 0 ? Math.max(0, Math.min(1, (Number(save.sheet.xp) + Math.max(0, pending)) / need)) : 1;
}

/** The mark on a result line of a piece that was put on at once. */
export const WORN_MARK = " (now worn)";

/** Zero configuration: a piece a chest just paid that is plainly better than what is worn in its slot (GearBest: tier, then upgrade level,
 *  then the worn cut, then attributes) and that the character can wear goes on at once; what it replaces goes to the Armory in its place.
 *  Only the chest's own pieces (`fresh`, the LootItems the Armory kept): older pieces in the Armory stay the player's choice. Returns the worn ones. */
export function wearBetter(save: Save, fresh: any[]): any[] {
  const sheet = save.sheet, chest = save.chest, rules = AccountVault.rules(), worn: any[] = [];
  for (const piece of fresh ?? []) {
    const at = chest.pieces.indexOf(piece);
    if (at < 0) continue; // the Armory was full: the piece was not kept
    const it = piece.to_instance(), k = Number(GearBest.slot_of(it));
    const current = k < 1 ? sheet.weapons[k] : sheet.armor[k - 1];
    const preferred = sheet.owns_gear() ? GearBest.preferred_cut(sheet) : "";
    if (!GearBest.is_better(it, current, preferred) || !GearBest.wearable(sheet, rules, k, it)) continue;
    sheet.owned.push(it);
    if (k < 1) sheet.weapons[k] = it; else sheet.armor[k - 1] = it;
    chest.pieces.splice(at, 1);
    // What is no longer worn takes the room the new piece left.
    for (const s of AccountChest.spares(sheet)) { sheet.owned.splice(sheet.owned.indexOf(s), 1); chest.pieces.push(LootItem.from_instance(s, sheet.archetype)); }
    worn.push(piece);
  }
  return worn;
}

/** The result lines of a chest's gear: each piece by name, the ones put on at once marked. */
export function gearLines(save: Save, gear: any[]): string[] {
  const names = (gear ?? []).map(itemName), worn = wearBetter(save, gear ?? []);
  return names.map((n: string, i: number) => (worn.includes(gear[i]) ? n + WORN_MARK : n));
}

/** A rolled chest into the account: its gold and gear. */
export function payLoot(save: Save, loot: any): Paid {
  const r = save.chest.receive(loot, cfg());
  const items = gearLines(save, [...(loot.gear ?? [])]);
  return { xp: 0, levels: 0, gold: Number(r.get("gold") ?? 0), items };
}

/** Survivor's coins as the Tree and the fed dish raise them. */
export const coinsOf = (save: Save, coins: number): number => survivorCoins(save.chest, coins);

export function payGold(save: Save, gold: number): void { if (gold > 0) save.chest.gold += gold; }

export const store = (save: Save): void => writeSave(save);

export function line(p: Paid): string {
  const n = (v: number): string => Number(v).toLocaleString("en-US");
  const bits = [p.xp ? `+${n(p.xp)} XP${p.levels > 0 ? ` (level up x${p.levels})` : ""}` : "", p.gold ? `+${n(p.gold)} gold` : "", ...p.items];
  return bits.filter(Boolean).join(", ");
}
