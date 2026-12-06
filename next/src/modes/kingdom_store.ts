// The browser's Kingdom (army, treasury, Renown, the next siege threat) beside the character save: localStorage `kf.next.kingdom.v1`, the KingdomState as plain JSON.
import * as G from "../gd/runtime";
import { KingdomState } from "../sim/kingdom_state";

export const KINGDOM_KEY = "kf.next.kingdom.v1";
const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

export function loadKingdom(): any {
  const raw = store()?.getItem(KINGDOM_KEY);
  if (raw) {
    try { return KingdomState.from_dict(G.fromPlain(JSON.parse(raw))); } catch (e) { console.warn("the Kingdom could not be read", e); }
  }
  return new KingdomState();
}

export function saveKingdom(k: any): void {
  try { store()?.setItem(KINGDOM_KEY, JSON.stringify(G.toPlain(k.to_dict()))); } catch (e) { console.warn("could not save the Kingdom", e); }
}
