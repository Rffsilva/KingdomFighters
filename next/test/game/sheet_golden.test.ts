// CharacterSheet and AccountStore against Godot: tools/golden/trace_sheet.gd's ops are replayed here and every checkpoint
// (the saved dictionary, the code, the derived numbers, the baked fighter) must be what Godot wrote.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { CharacterSheet } from '../../src/game/character_sheet';
import { AccountStore } from '../../src/game/account_store';
import { AccountChest } from '../../src/sim/account_chest';
import { decode, loadGolden } from '../golden/load';
import { haveData, plain, setup, sorted, summaryDiff } from './setup';

const golden = haveData ? loadGolden('sheet') : null;

function stuff(a: any): any {
  if (typeof a !== 'string') return a;
  if (a.startsWith('skill:')) return G.res(a.slice(6));
  if (a.startsWith('arch:')) return ARCH(a.slice(5));
  if (a === 'rules') return CharacterSheet._default_rules();
  if (a === 'xp') return G.res('res://data/xp_config.tres');
  return a;
}
function ARCH(id: string): any {
  return G.res(`res://data/archetypes/${id}.tres`);
}
const CATALOG = () => G.res('res://data/training_catalog.tres');
const both = (v: any) => sorted(plain(v));
const want = (v: any) => sorted(decode(v));

function apply(sheet: any, op: any): any {
  const args = op.a.map(stuff);
  switch (op.m) {
    case 'learn': {
      const sk = args[0];
      const kind = CATALOG().specials.includes(sk) ? 0 : 1;
      if (!sheet.learned(kind).includes(sk)) {
        sheet.learned(kind).push(sk);
        return true;
      }
      return false;
    }
    case 'spend_stat':
      if (sheet.spent_points() < CharacterSheet.points_at(sheet.level, CharacterSheet._default_rules())) {
        sheet.stats[args[0]] += 1;
        return true;
      }
      return false;
    case 'pick_level':
      sheet.picked_level = sheet.level;
      return sheet.has_pending();
    case 'set_field':
      sheet[args[0]] = args[1];
      return null;
  }
  return sheet[op.m](...args) ?? null;
}

(haveData ? describe : describe.skip)('CharacterSheet and AccountStore against Godot', () => {
  setup();
  for (const sc of golden?.sheets ?? []) {
    it(`sheet scenario ${sc.seed} (${sc.ops[0].a[0]})`, () => {
      const sheet = new CharacterSheet();
      sheet.name = 'Test';
      let c = 0;
      for (let i = 0; i < sc.ops.length; i++) {
        const op = sc.ops[i];
        let ret: any;
        if (op.m === 'start') {
          const a = stuff(op.a[0]);
          sheet.start_as(a);
          sheet.start_fixed_kit(a);
          ret = null;
        } else ret = apply(sheet, op);
        const r = sc.rets[i];
        const wr = r !== null && typeof r === 'object' ? want(r) : decode(r);
        expect(ret !== null && typeof ret === 'object' ? both(ret) : ret, `op ${i} ${op.m} return`).toEqual(wr);
        const ck = sc.checks[c];
        if (ck && ck.after === i) {
          c++;
          expect(both(sheet.to_dict()), `dict after op ${i}`).toEqual(want(ck.dict));
          expect(both(sheet.to_dict(true)), `inline dict after op ${i}`).toEqual(want(ck.dict_inline));
          expect(sheet.to_code(), `code after op ${i}`).toBe(ck.code);
          expect(sheet.spent_points()).toBe(ck.spent);
          expect(sheet.stat_points_owed(CharacterSheet._default_rules())).toBe(ck.owed);
          expect(sheet.levels_to_pick()).toBe(ck.to_pick);
          expect(both(sheet.skill_levels())).toEqual(want(ck.skill_levels));
          expect(summaryDiff(ck.stats_fighter, sheet.fighter_stats()), `fighter_stats after op ${i}`).toBe('');
          const p = sheet.to_preset(CATALOG().presets);
          expect(summaryDiff(ck.preset.fighter, p), `to_preset after op ${i}`).toBe('');
          expect(p.specials.length).toBe(ck.preset.specials.length);
          p.specials.forEach((s: any, k: number) => expect(summaryDiff(ck.preset.specials[k], s)).toBe(''));
          p.supers.forEach((s: any, k: number) => expect(summaryDiff(ck.preset.supers[k], s)).toBe(''));
        }
      }
      expect(c).toBe(sc.checks.length);
    }, 120000);
  }

  it('account dictionaries round trip like Godot', () => {
    for (const ac of golden!.accounts) {
      const chest = new AccountChest();
      AccountStore.from_dict(G.fromPlain ? G.fromPlain(ac.input) : toGd(ac.input), chest);
      expect(both(AccountStore.to_dict(chest))).toEqual(want(ac.output));
      expect(chest.retired_gold).toBe(ac.retired_gold);
      expect(chest.retired_count).toBe(ac.retired_count);
    }
  });

  it('codes: from_code and to_code', () => {
    const rules = CharacterSheet._default_rules();
    for (const c of golden!.codes) {
      const back = CharacterSheet.from_code(c.code, rules);
      if (c.back === null) {
        expect(back).toBeNull();
        continue;
      }
      expect(both(back.to_dict(true))).toEqual(want(c.back));
      if (c.again !== undefined) {
        expect(back.family_color).toBe(c.family);
        expect(back.deep_remote).toBe(c.remote);
        expect(back.to_code()).toBe(c.again);
      }
    }
  });
});

/** A JSON value as GDScript's JSON.parse_string gives it (objects become GDDict). */
function toGd(v: any): any {
  if (Array.isArray(v)) return v.map(toGd);
  if (v !== null && typeof v === 'object') {
    const d = new G.GDDict();
    for (const k of Object.keys(v)) d.set(k, toGd(v[k]));
    return d;
  }
  return v;
}
