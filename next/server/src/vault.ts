import type { Doc } from "./store.js";
import type { ServerRules } from "./rules.js";

export const SLOTS = 5;
export const MAX_BYTES = 600000;
export const MAX_LEVEL = 30;
export const AUTO_FLAGS_ALL = 15;
export const TRADES = ["field_hand", "builder", "cook", "angler", "merchant", "armourer", "smith"];
const PROGRESS_LISTS = ["lessons", "tour_done", "tips"];
const MAX_NAMES = 300;
const MAX_NAME_LENGTH = 64;

/**
 * What the server knows of the game's save formats. The Godot server loaded every character
 * through CharacterSheet to clean it; the Node server keeps the documents as the device sends
 * them (the device is trusted, vault_check is off) and only bounds what is cheap to bound.
 * The game can plug in stricter versions when its own sheet code exists in TypeScript.
 */
export interface VaultCodec {
  cleanRoster(d: Doc): Doc;
  cleanChest(d: Doc): Doc;
  /** Moves spare pieces of characters into the chest (the Armory migration); returns whether it changed anything. */
  tuckSpares(vault: Doc): void;
  cleanPiece(piece: unknown): Doc | null;
  armoryHasRoom(count: number): boolean;
  kingdomCapacity: number;
}

const isObj = (v: unknown): v is Doc => !!v && typeof v === "object" && !Array.isArray(v);

export const defaultCodec: VaultCodec = {
  cleanRoster(d) {
    const saved = Array.isArray(d.slots) ? d.slots : [];
    const out: unknown[] = [];
    for (let k = 0; k < SLOTS; k++) {
      const e = saved[k];
      if (!isObj(e) || String(e.name ?? "").trim() === "") {
        out.push(null);
        continue;
      }
      const c: Doc = { ...e };
      c.name = String(c.name).trim().slice(0, 24);
      if (typeof c.level === "number") c.level = Math.min(Math.max(Math.trunc(c.level), 1), MAX_LEVEL);
      if (Array.isArray(c.stats)) c.stats = c.stats.map((s: unknown) => Math.min(Math.max(Math.trunc(Number(s) || 0), 0), MAX_LEVEL * 6));
      out.push(c);
    }
    return { slots: out };
  },
  cleanChest(d) {
    return isObj(d) ? d : {};
  },
  tuckSpares() {},
  cleanPiece(piece) {
    return isObj(piece) && Object.keys(piece).length > 0 ? piece : null;
  },
  armoryHasRoom() {
    return true; // armory_capacity 0 in data/loot/chest_config.tres: unlimited
  },
  kingdomCapacity: 200,
};

export function emptyVault(codec: VaultCodec = defaultCodec): Doc {
  return { rev: 0, roster: codec.cleanRoster({}), chest: codec.cleanChest({}) };
}

/** JSON text with sorted keys, to compare two pieces. */
export function stable(v: unknown): string {
  if (Array.isArray(v)) return "[" + v.map(stable).join(",") + "]";
  if (isObj(v)) return "{" + Object.keys(v).sort().map((k) => JSON.stringify(k) + ":" + stable(v[k])).join(",") + "}";
  return JSON.stringify(v);
}

export function fits(roster: Doc, chest: Doc): boolean {
  return JSON.stringify(roster).length + JSON.stringify(chest).length <= MAX_BYTES;
}

export function cleanTrades(raw: unknown): Record<string, number> {
  const out: Record<string, number> = {};
  if (isObj(raw)) for (const t of TRADES) if (Math.trunc(Number(raw[t] ?? 0)) > 0) out[t] = Math.trunc(Number(raw[t]));
  return out;
}

/** The family's trade XP after a device's save: the higher of the two stands (the server alone raises it when `checked`). */
export function keepTrades(held: Doc, chest: Doc, checked: boolean): Doc {
  const before = cleanTrades(held.trades);
  const now = cleanTrades(chest.trades);
  const out: Record<string, number> = {};
  for (const t of TRADES) {
    const xp = checked ? (before[t] ?? 0) : Math.max(before[t] ?? 0, now[t] ?? 0);
    if (xp > 0) out[t] = xp;
  }
  if (Object.keys(out).length === 0) delete chest.trades;
  else chest.trades = out;
  return chest;
}

function cleanProgress(d: unknown, held: unknown): Doc {
  const out: Doc = {};
  const was: Doc = isObj(held) ? held : {};
  const now: Doc = isObj(d) ? d : {};
  for (const key of PROGRESS_LISTS) {
    const names: string[] = [];
    for (const list of [was[key], now[key]]) {
      if (!Array.isArray(list)) continue;
      for (const n of list) if (typeof n === "string" && n.length <= MAX_NAME_LENGTH && !names.includes(n) && names.length < MAX_NAMES) names.push(n);
    }
    if (names.length) out[key] = names.sort();
  }
  if ((now.tour_offered === true) || was.tour_offered === true) out.tour_offered = true;
  const gate = now.gate !== undefined ? now.gate : was.gate;
  if (Array.isArray(gate) && gate.length === 2 && gate.every((x) => typeof x === "number")) {
    out.gate = gate.map((x: number) => Math.min(Math.max(Math.trunc(x), 0), 99));
  }
  return out;
}

/** The settings the vault carries: known keys only, bounded (AccountVault.clean_settings). */
export function cleanSettings(d: unknown, held: Doc = {}): Doc {
  const out: Doc = {};
  if (!isObj(d)) return out;
  if (typeof d.auto_flags === "number") out.auto_flags = Math.min(Math.max(Math.trunc(d.auto_flags), 0), AUTO_FLAGS_ALL);
  if (typeof d.asked === "boolean") out.asked = d.asked;
  const progress = cleanProgress(d.progress, held.progress);
  if (Object.keys(progress).length) out.progress = progress;
  return out;
}

/** The allowance of the vault check (off by default): AccountVault.refilled. */
export function refilled(allow: Doc, rules: ServerRules & Doc, now: number): Doc {
  if (!allow || Object.keys(allow).length === 0) return { xp: rules.allow_xp_start ?? 0, gold: rules.allow_gold_start ?? 0, at: now };
  return allow;
}
