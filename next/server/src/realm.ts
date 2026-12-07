import type { Result } from "./kingdomBook.js";
import type { Doc } from "./store.js";
import type { SiegeSettler } from "./rooms/keepers.js";

/** What a realm op may touch of the server (the vault of an account, the Kingdom's saved documents). */
export interface RealmContext {
  code: string;
  account: Doc;
  now: number;
  isAdmin: boolean;
  /** Changes an account's vault on the server's own say (gold, jewels, trade XP); returns what `change` returns. */
  grant<T>(accountId: number, change: (vault: Doc) => T): T | null;
  vault(accountId: number): Doc;
}

/**
 * The Kingdom's rules on the server (treasury, castle, army, trades, realm map, sieges): the
 * `realm_*` ops, and the kits a siege or attack starts from. Needs the Kingdom rules ported to
 * TypeScript (scripts/sim/kingdom_state.gd and its configs); until then `NoRealm` answers
 * "unavailable" and rooms refuse sieges.
 */
export interface RealmEngine extends SiegeSettler {
  /** Handles one realm_* op; returns the answer. */
  op(name: string, op: Doc, ctx: RealmContext): Result;
  /** Extra Armory slots of the Kingdom bank (the Great Tree's artisan vault). */
  bankSlots(code: string): number;
  /** A siege's kit for `threat`, or an error ({ok:false,error}). */
  siegeKit(code: string, threat: number): Result;
  attackKit(code: string, territory: number): Result;
  defenceKit(code: string): Result;
  /** The Kingdom's documents are gone (deleted Kingdom). */
  forget(code: string): void;
  /** Every realm op name this engine answers. */
  readonly ops: ReadonlySet<string>;
}

export const REALM_OPS = [
  "realm_get", "realm_give", "realm_renown", "realm_tree_buy", "realm_tree_refund", "realm_tree_recommend", "realm_claim",
  "realm_hire", "realm_siege", "realm_battle", "realm_build", "realm_order_cancel", "realm_estate_build", "realm_estate_clear",
  "realm_swap", "realm_swear", "realm_unswear", "realm_cart", "realm_work", "realm_shift", "realm_eat", "realm_temper_use", "realm_deed",
  "realm_map", "realm_collect", "realm_attack", "realm_settle_attack", "realm_upgrade", "realm_govern", "realm_ungovern",
  "realm_defend", "realm_settle_defence",
] as const;

export class NoRealm implements RealmEngine {
  readonly ops: ReadonlySet<string> = new Set(REALM_OPS);
  op(): Result { return { ok: false, error: "unavailable" }; }
  bankSlots() { return 0; }
  settleSiege(): Result { return { ok: false, error: "unavailable" }; }
  settleAttack(): Result { return { ok: false, error: "unavailable" }; }
  settleDefence(): Result { return { ok: false, error: "unavailable" }; }
  siegeKit(): Result { return { ok: false, error: "unavailable" }; }
  attackKit(): Result { return { ok: false, error: "unavailable" }; }
  defenceKit(): Result { return { ok: false, error: "unavailable" }; }
  forget() {}
}
