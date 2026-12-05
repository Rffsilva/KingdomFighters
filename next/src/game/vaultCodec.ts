// The game's own save code behind the Node server's vault: what AccountVault, AccountStore and CharacterSheet do in Godot,
// for plain JSON documents (the server keeps plain objects; the game logic works on GDDict). It fits the server's
// `VaultCodec` (next/server/src/vault.ts): pass `createGameVaultCodec()` where the server builds its state.
// Call `installData` and `installGameExternals` first (see test/game/setup.ts).
import * as G from '../gd/runtime';
import { AccountVault } from './account_vault';
import { AccountStore } from './account_store';

type Doc = Record<string, any>;

const toGd = (v: any): any => G.fromPlain(v);
const toDoc = (v: any): any => G.toPlain(v);

export interface GameVaultCodec {
  cleanRoster(d: Doc): Doc;
  cleanChest(d: Doc): Doc;
  tuckSpares(vault: Doc): void;
  cleanPiece(piece: unknown): Doc | null;
  armoryHasRoom(count: number): boolean;
  kingdomCapacity: number;
}

export function createGameVaultCodec(): GameVaultCodec {
  const config = G.res('res://data/loot/chest_config.tres');
  return {
    cleanRoster: (d) => toDoc(AccountVault.clean_roster(toGd(d ?? {}))),
    cleanChest: (d) => toDoc(AccountVault.clean_chest(toGd(d ?? {}))),
    tuckSpares(vault) {
      const gd = toGd(vault);
      AccountVault.tuck_spares(gd);
      const out = toDoc(gd);
      vault.roster = out.roster;
      vault.chest = out.chest;
    },
    cleanPiece(piece) {
      if (piece === null || typeof piece !== 'object' || Array.isArray(piece)) return null;
      const loaded: any[] = [];
      AccountStore._pieces_from_array([toGd(piece)], loaded);
      return loaded.length === 0 ? null : toDoc(AccountStore._pieces_to_array(loaded)[0]);
    },
    armoryHasRoom: (count) => !!config.armory_has_room(count),
    kingdomCapacity: config.kingdom_capacity,
  };
}
