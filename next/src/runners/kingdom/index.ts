// The Kingdom's state for the Node server and the offline client: a plain API over the transpiled KingdomState,
// RealmState and their configs (scripts/sim/kingdom_state.gd and friends), with no Godot types in the signatures.
// Call `loadKingdomRules(readJson)` once, then `newKingdom()` / `kingdomFromJson(json)`; every operation keeps the
// GDScript name and argument order (build, hire, order_castle, work_stroke, realm_*, tree_buy ...), taking the rules
// object where the GDScript takes a config.
import * as G from '../../gd/runtime';
import { installData } from '../../gd/data';
import { CLASSES } from '../../sim/_registry';
import { GAME_CLASSES } from '../../game/_registry';
import { KingdomState } from '../../sim/kingdom_state';

export interface KingdomRules {
  kingdom: any;
  castle: any;
  trade: any;
  realm: any;
  battle: any;
  tree: any;
}

let installedRoot = '';

/** Reads the data files (the exporter's output, `next/data`) and returns the rules the operations take. */
export function loadKingdomRules(dataRoot: string): KingdomRules {
  if (installedRoot !== dataRoot) {
    installData(dataRoot, { ...CLASSES, ...GAME_CLASSES });
    installedRoot = dataRoot;
  }
  return {
    kingdom: G.res('res://data/kingdom/kingdom_config.tres'),
    castle: G.res('res://data/kingdom/castle_config.tres'),
    trade: G.res('res://data/kingdom/trade_config.tres'),
    realm: G.res('res://data/kingdom/realm_config.tres'),
    battle: G.res('res://data/battles/battle_config.tres'),
    tree: G.res('res://data/kingdom/passive_tree.tres'),
  };
}

/** A fresh Kingdom: no gold, no Renown, an empty castle. */
export function newKingdom(): any {
  return new KingdomState();
}

/** A Kingdom from its saved form (what `kingdomToJson` wrote, or the server's saved record). */
export function kingdomFromJson(json: unknown): any {
  return KingdomState.from_dict(G.fromPlain(json));
}

/** The Kingdom as plain JSON (Vector2i as {"$v2i":[x,y]}). */
export function kingdomToJson(state: any): unknown {
  return G.toPlain(state.to_dict());
}
