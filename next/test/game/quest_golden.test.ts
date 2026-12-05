// QuestBook against Godot: tools/golden/trace_quests.gd's calls (quest chain, accepting, tracking, progress, refresh and pay) are
// replayed on characters and contexts rebuilt from the saved dictionaries; every return value and changed sheet or chest must match.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { CharacterSheet } from '../../src/game/character_sheet';
import { GAME_CLASSES } from '../../src/game/_registry';
import { AccountStore } from '../../src/game/account_store';
import { AccountChest } from '../../src/sim/account_chest';
import { QuestBook } from '../../src/game/quest_book';
import { Context } from '../../src/game/context';
import { Quest } from '../../src/game/quest';
import { decode, loadGolden } from '../golden/load';
import { haveData, plain, setup, sorted, toGd } from './setup';

const golden = haveData ? loadGolden('quests') : null;

/** The chest stamps the wall clock (saved_at): drop it on both sides. */
function noTime(v: any): any {
  if (v && typeof v === 'object' && !Array.isArray(v) && !(v instanceof Map)) {
    const o: any = {};
    for (const k of Object.keys(v)) if (k !== 'saved_at') o[k] = noTime(v[k]);
    return o;
  }
  return Array.isArray(v) ? v.map(noTime) : v;
}

/** A return value as the trace writes it: a Resource is its path ("@anon" without one), other objects "@obj". */
function enc(v: any): any {
  if (v === null || v === undefined) return null;
  if (v instanceof Quest) return 'quest:' + v.id;
  if (v instanceof G.Resource) return v.resource_path !== '' ? v.resource_path : '@anon';
  if (v instanceof G.GDDict) {
    const o: Record<string, any> = {};
    for (const k of v.keys()) o[String(k)] = enc(v.get(k));
    return sorted(o);
  }
  if (Array.isArray(v)) return v.map(enc);
  if (v instanceof G.V2i) return { x: v.x, y: v.y };
  if (typeof v === 'object' && !(v instanceof Map)) return '@obj';
  return v;
}

(haveData ? describe : describe.skip)('QuestBook against Godot', () => {
  it('replays every call', () => {
    setup();
    const g = golden!;
    const pool = g.pool.map((d: any) => CharacterSheet.from_dict(toGd(decode(d))));
    const ctxs = g.ctx.map((d: any, i: number) => {
      const c = new Context();
      const chest = new AccountChest();
      AccountStore.from_dict(toGd(decode(d.chest)), chest);
      c.chest = chest;
      for (const [k, v] of decode(d.tutorial) as Map<number, any>) c.tutorial.set(k, new G.V2i(v.x, v.y));
      c.tour = new G.V2i(decode(d.tour).x, decode(d.tour).y);
      return c;
    });
    const rules = CharacterSheet._default_rules();
    const cfg = G.res('res://data/sim_config.tres');
    const arg = (a: any): any => {
      if (typeof a === 'string') {
        if (a.startsWith('sheet:')) return pool[Number(a.slice(6))];
        if (a.startsWith('stats:')) return pool[Number(a.slice(6))].fighter_stats();
        if (a.startsWith('item:') || a.startsWith('skill:')) return G.res(a.slice(a.indexOf(':') + 1));
        if (a === 'rules') return rules;
        if (a === 'cfg') return cfg;
        if (a.startsWith('ctx:')) return ctxs[Number(a.slice(4))];
        if (a.startsWith('quest:')) return QuestBook.find(a.slice(6));
        if (a.startsWith('chest:')) return ctxs[Number(a.slice(6))].chest;
        if (a === 'xp') return G.res('res://data/xp_config.tres');
        return a;
      }
      if (a && typeof a === 'object' && 'ints' in a) return a.ints.slice();
      return a;
    };
    const bad: string[] = [];
    g.calls.forEach((call: any, i: number) => {
      const args = call.a.map(arg);
      let got: any;
      try {
        got = enc(call.c === '@sheet' ? args[0][call.m](...args.slice(1)) : GAME_CLASSES[call.c][call.m](...args));
      } catch (e: any) {
        bad.push(`#${i} ${call.c}.${call.m}: threw ${e.message}`);
        return;
      }
      const want = sorted(decode(g.rets[i]));
      if (JSON.stringify(sorted(got)) !== JSON.stringify(want)) {
        bad.push(`#${i} ${call.c}.${call.m} ${JSON.stringify(call.a).slice(0, 120)}: want ${JSON.stringify(want).slice(0, 200)} got ${JSON.stringify(sorted(got)).slice(0, 200)}`);
      }
      for (const w of call.w) {
        const have = noTime(w.startsWith('sheet:') ? sorted(plain(pool[Number(w.slice(6))].to_dict(true))) : sorted(plain(AccountStore.to_dict(ctxs[Number(w.slice(4))].chest))));
        if (JSON.stringify(have) !== JSON.stringify(noTime(sorted(decode(g.states[i][w]))))) { const hv = JSON.stringify(have), wv = JSON.stringify(noTime(sorted(decode(g.states[i][w])))); let j = 0; while (j < hv.length && hv[j] === wv[j]) j++; bad.push(`#${i} ${call.c}.${call.m}: state of ${w} differs at ${j}: got ...${hv.slice(Math.max(j - 60, 0), j + 80)} want ...${wv.slice(Math.max(j - 60, 0), j + 80)}`); }
      }
    });
    if (bad.length) console.log(bad.length + " bad\n" + bad.slice(0, 40).join("\n"));
    expect(bad.length).toBe(0);
  }, 120000);
});
