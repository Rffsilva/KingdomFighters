// What the Kingdom's table and tree add to a run's pay (scripts/game/kingdom_dues.gd, feast_effects.gd, passive_effects.gd): the ranks of the
// Great Tree plus the dish the member is fed with (key "_fed"). Read when a run pays; a solo feast is used up when the courtyard is reached
// again (`settleFed`). Local first: the device's Kingdom holds the table.
import { CharacterSheet } from "../game/character_sheet";
import { FeastEffects } from "../sim/feast_effects";
import { PassiveEffects } from "../sim/passive_effects";
import { LOCAL_MEMBER } from "./work";

/** The tree ranks every roll reads, with the fed dish added. */
export function myRanks(chest: any): any {
  const ranks = chest.realm.tree_ranks();
  const dish = String(chest.realm.fed_of(LOCAL_MEMBER));
  if (dish !== "") ranks.set(FeastEffects.KEY, dish);
  return ranks;
}

// The mark survives a page change (the Survive, Open World and Battle pages pay on their own pages and the courtyard settles after).
const PENDING = "kf.next.fed.pending";
const store = (): Storage | null => { try { return localStorage; } catch { return null; } };
let memory = false;
const isPending = (): boolean => memory || store()?.getItem(PENDING) === "1";
const setPending = (on: boolean): void => { memory = on; try { if (on) store()?.setItem(PENDING, "1"); else store()?.removeItem(PENDING); } catch { /* private mode */ } };
/** A run is being paid: Honey cake's Renown percent is set for the next gain_xp and the feast waits to be used up. Returns the XP tenths more. */
export function xpTenthsPay(chest: any): number {
  const ranks = myRanks(chest);
  CharacterSheet.feast_renown = FeastEffects.percent(ranks, "renown");
  if (FeastEffects.dish(ranks) !== "") setPending(true);
  return Number(PassiveEffects.xp_tenths(ranks));
}
/** The courtyard is reached after a paid run: the feast read for it is used up. True when one was. */
export function settleFed(chest: any): boolean {
  if (!isPending()) return false;
  setPending(false);
  return String(chest.realm.use_fed(LOCAL_MEMBER)) !== "";
}
/** The perks a dungeon chest reads (the Tree's Delver passives and the dish's gold and cart percent). */
export const dungeonPerks = (chest: any, deep: boolean): any => PassiveEffects.dungeon_perks(myRanks(chest), deep);
/** Survivor's coins raised by the tree and the dish. */
export const survivorCoins = (chest: any, coins: number): number => Number(FeastEffects.more_gold(myRanks(chest), PassiveEffects.more(myRanks(chest), "survivor_coins", coins)));
/** The perks Survivor's chest reads (Lucky find, Loot sack, the dish). */
export function survivorPerks(chest: any): any {
  const ranks = myRanks(chest), perks = PassiveEffects.survivor_perks(ranks);
  perks.set("gold", Number(perks.get("gold") ?? 0) + Number(PassiveEffects.percent(ranks, "survivor_lump")));
  return perks;
}
/** The perks an Open World chest reads (Camp spoils, Rare find, Boss jewel, the dish). */
export const worldPerks = (chest: any): any => PassiveEffects.world_perks(myRanks(chest));
/** The ticks a Survivor run must last for its chest: the config's, less Early chest's seconds. */
export const survivorChestTicks = (chest: any, base: number): number => Math.max(base - Number(PassiveEffects.percent(myRanks(chest), "survivor_chest")) * 60, 0);
