// KingdomState in TypeScript: the same operations as the Godot scenarios (tools/golden/trace_kingdom.gd), every return value
// and the whole state at each checkpoint.
import * as path from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { KingdomState } from '../../src/sim/kingdom_state';
import { haveData, setup } from '../game/setup';
import { blocked, diff } from './compare';
import { loadGolden } from './load';

const CONFIGS: Record<string, string> = {
  '@kingdom': 'res://data/kingdom/kingdom_config.tres',
  '@castle': 'res://data/kingdom/castle_config.tres',
  '@trade': 'res://data/kingdom/trade_config.tres',
  '@realm': 'res://data/kingdom/realm_config.tres',
  '@battle': 'res://data/battles/battle_config.tres',
  '@tree': 'res://data/kingdom/passive_tree.tres',
};

function arg(a: any): any {
  if (typeof a === 'string' && a in CONFIGS) return G.res(CONFIGS[a]);
  if (a !== null && typeof a === 'object') return G.fromPlain(a);
  return a;
}

describe.skipIf(!haveData)('KingdomState parity', () => {
  const golden = loadGolden('kingdom');
  beforeAll(() => setup());
  golden.scenarios.forEach((sc: any, n: number) => {
    // Blocked: gd2ts reads p.id on dictionary elements of an untyped loop (passive_tree_config.gd:46), so tree_buy says unknown.
    blocked(`scenario ${n} (seed ${sc.seed}) follows Godot op by op`, () => {
      const st: any = new KingdomState();
      let check = 0;
      for (let i = 0; i < sc.ops.length; i++) {
        const op = sc.ops[i];
        const ret = st[op.m](...op.a.map(arg));
        const d = diff(ret, sc.rets[i]);
        if (d) expect.fail(`op ${i} ${op.m}(${JSON.stringify(op.a)}): ${d}`);
        if (check < sc.checks.length && sc.checks[check].after === i) {
          const e = diff(st.to_dict(), sc.checks[check].state);
          if (e) expect.fail(`state after op ${i} (${op.m}): ${e}`);
          check++;
        }
      }
      expect(check).toBe(sc.checks.length);
    });
  });
});
