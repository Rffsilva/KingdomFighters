// What the Open World, Survivor and Battles pay into the browser save (kf.next.save.v2, shared with the courtyard): XP to the character, gold and gear to
// the account's chest. Local first, like the dungeons' payChest. A page started with ?class= is a test play and pays nothing; otherwise the saved
// character plays (a new Barbarian is made when there is none).
import * as G from "../gd/runtime";
import { AccountVault } from "../game/account_vault";
import { AccountChest } from "../sim/account_chest";
import { xpTenthsPay, survivorCoins } from "./feast";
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

export function payXp(save: Save, xp: number): number {
  if (xp <= 0) return 0;
  return Number(save.sheet.gain_xp(xp, AccountVault.rules(), G.res("res://data/xp_config.tres"), xpTenthsPay(save.chest)));
}

/** A rolled chest into the account: its gold and gear. */
export function payLoot(save: Save, loot: any): Paid {
  const r = save.chest.receive(loot, cfg());
  const items = (loot.gear ?? []).map(itemName);
  return { xp: 0, levels: 0, gold: Number(r.get("gold") ?? 0), items };
}

/** Survivor's coins as the Tree and the fed dish raise them. */
export const coinsOf = (save: Save, coins: number): number => survivorCoins(save.chest, coins);

export function payGold(save: Save, gold: number): void { if (gold > 0) save.chest.gold += gold; }

export const store = (save: Save): void => writeSave(save);

export function line(p: Paid): string {
  const bits = [p.xp ? `+${p.xp} XP${p.levels > 0 ? ` (level up x${p.levels})` : ""}` : "", p.gold ? `+${p.gold} gold` : "", ...p.items];
  return bits.filter(Boolean).join(", ");
}
