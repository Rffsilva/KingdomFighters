import * as path from 'node:path';
import { describe, expect, it } from 'vitest';
import { kingdomFromJson, kingdomToJson, loadKingdomRules, newKingdom } from '../src/runners/kingdom';
import { haveData } from './game/setup';

describe.skipIf(!haveData)('Kingdom facade', () => {
  it('builds, saves and loads a Kingdom', () => {
    const rules = loadKingdomRules(path.resolve(path.dirname(new URL(import.meta.url).pathname), '../data'));
    const k = newKingdom();
    k.add_renown(5000, rules.kingdom);
    k.give('ana', 1000, 1800000000, rules.kingdom);
    expect(k.treasury).toBe(1000);
    const json = kingdomToJson(k) as any;
    const again = kingdomFromJson(JSON.parse(JSON.stringify(json)));
    expect(again.treasury).toBe(1000);
    expect(kingdomToJson(again)).toEqual(json);
  });
});
