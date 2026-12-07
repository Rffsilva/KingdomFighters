// The map table's page data: the land the Kingdom holds, from KingdomState (no realm map here, see docs/design/realm.md).
import * as G from "../gd/runtime";

export function heldLand(realm: any): { id: number; name: string; gold: number }[] {
  const cfg = G.res("res://data/kingdom/realm_config.tres");
  return [...(realm.map?.held ?? [])].map((id: any) => {
    const t = cfg.territory(id);
    return { id: Number(id), name: String(t?.get?.("name") ?? `Land ${id}`), gold: Number(cfg.pay_of(id)) };
  });
}
