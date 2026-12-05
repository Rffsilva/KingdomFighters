// AccountVault against Godot: tools/golden/trace_vault.gd's cases (a roster with junk slots, a chest, settings, an allowance)
// must clean, tuck, limit and keep exactly what Godot did.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { AccountVault } from '../../src/game/account_vault';
import { decode, loadGolden } from '../golden/load';
import { haveData, plain, setup, sorted, toGd } from './setup';

const golden = haveData ? loadGolden('vault') : null;
const both = (v: any) => sorted(plain(v));
const want = (v: any) => sorted(decode(v));
const gd = (v: any) => toGd(decode(v));

(haveData ? describe : describe.skip)('AccountVault against Godot', () => {
  setup();
  golden?.cases.forEach((c: any, i: number) => {
    it(`case ${i}`, () => {
      expect(both(AccountVault.clean_roster(gd(c.roster))), 'clean_roster').toEqual(want(c.clean_roster));
      expect(both(AccountVault.clean_chest(gd(c.chest))), 'clean_chest').toEqual(want(c.clean_chest));
      const vault = gd({ rev: 3, roster: c.roster, chest: c.chest });
      AccountVault.tuck_spares(vault);
      expect(both(vault), 'tuck_spares').toEqual(want(c.tucked));
      expect(both(AccountVault.clean_settings(gd(c.settings), gd(c.held_settings))), 'clean_settings').toEqual(want(c.clean_settings));
      expect(both(AccountVault.clean_settings(gd(c.settings))), 'clean_settings no hold').toEqual(want(c.clean_settings_nohold));
      const cleaned = AccountVault.clean_roster(gd(c.roster));
      const chestClean = AccountVault.clean_chest(gd(c.chest));
      expect(AccountVault.fits(cleaned, chestClean)).toBe(c.fits);
      expect(AccountVault.fits(gd({ x: 'y'.repeat(700000) }), gd({}))).toBe(c.fits_big);
      const allowA = gd(c.allow);
      expect(both(AccountVault.limit_roster(gd(c.held_roster), cleaned, allowA)), 'limit_roster').toEqual(want(c.limit_roster));
      expect(both(allowA), 'allow after roster').toEqual(want(c.allow_after_roster));
      const allowB = gd(c.allow_after_roster);
      expect(both(AccountVault.limit_chest(gd(c.chest_held), chestClean.$duplicate(true), allowB)), 'limit_chest').toEqual(want(c.limit_chest));
      expect(both(allowB), 'allow after chest').toEqual(want(c.allow_after_chest));
      expect(both(AccountVault.keep_trades(gd(c.chest_held), chestClean.$duplicate(true), true)), 'trades checked').toEqual(want(c.trades_checked));
      expect(both(AccountVault.keep_trades(gd(c.chest_held), chestClean.$duplicate(true), false)), 'trades open').toEqual(want(c.trades_open));
    });
  });
  it('empty vault, total_xp, refilled', () => {
    expect(both(AccountVault.empty())).toEqual(want(golden!.empty));
    for (const t of golden!.total_xp) expect(AccountVault.total_xp(t.level, t.xp)).toBe(t.total);
    const rules = G.res('res://data/server_rules.tres');
    for (const r of golden!.refill) expect(both(AccountVault.refilled(gd(r.allow), rules, r.now))).toEqual(want(r.out));
  });
});

describe('the server codec (createGameVaultCodec)', () => {
  (haveData ? it : it.skip)('cleans pieces and the Armory like Godot, and rosters, chests and spares as plain documents', async () => {
    setup();
    const { createGameVaultCodec } = await import('../../src/game/vaultCodec');
    const codec = createGameVaultCodec();
    const g = golden!;
    expect(codec.kingdomCapacity).toBe(g.pieces.kingdom_capacity);
    for (const r of g.pieces.room) expect(codec.armoryHasRoom(r.n)).toBe(r.room);
    for (const p of g.pieces.cases) {
      const got = codec.cleanPiece(decode(p.input));
      expect(got === null ? {} : sorted(got)).toEqual(want(p.clean));
    }
    for (const c of g.cases) {
      expect(sorted(codec.cleanRoster(decode(c.roster)))).toEqual(want(c.clean_roster));
      expect(sorted(codec.cleanChest(decode(c.chest)))).toEqual(want(c.clean_chest));
      const vault: any = decode({ rev: 3, roster: c.roster, chest: c.chest });
      codec.tuckSpares(vault);
      expect(sorted(vault)).toEqual(want(c.tucked));
    }
  });
});
