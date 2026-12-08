// Bug batch 3, the parent's last fixes (2026-12-08): a page opened with a wrong address (an old or mistyped link) plays, it never shows an error page.
import { describe, expect, it } from 'vitest';
import { setup, haveData } from '../game/setup';
import { dataExists, intParam, startPreset } from '../../src/modes/registry';
import { validFloor } from '../../src/modes/kingdom_mode';

const q = (s: string) => new URLSearchParams(s);

describe('batch 3 F: numbers from the address', () => {
  it('a seed, level or floor that is not a number is left out, and a number is kept whole and in range', () => {
    expect(intParam(q('seed=abc'), 'seed', 0)).toBeUndefined();
    expect(intParam(q('seed='), 'seed', 0)).toBeUndefined();
    expect(intParam(q(''), 'seed', 0)).toBeUndefined();
    expect(intParam(q('seed=12.7'), 'seed', 0)).toBe(12);
    expect(intParam(q('level=999'), 'level', 1, 30)).toBe(30);
    expect(intParam(q('level=-3'), 'level', 1, 30)).toBe(1);
  });
});

(haveData ? describe : describe.skip)('batch 3 F: names from the address', () => {
  setup();

  it('an unknown class or preset falls back to a fighter that exists', () => {
    expect(startPreset(q('class=wizard'))).not.toBe('wizard');
    expect(dataExists(`res://data/presets/${startPreset(q('class=zzz'))}.tres`)).toBe(true);
    expect(startPreset(q('class=barbarian_war_hammer'))).toBe('barbarian_war_hammer');
    expect(dataExists('res://data/world/regions/nope.tres')).toBe(false);
    expect(dataExists('res://data/world/regions/scrapmoor.tres')).toBe(true);
  });

  it('only a real dungeon floor is entered', () => {
    expect(validFloor(0, 1)).toBe(true);
    expect(validFloor(0, 9)).toBe(false);
    expect(validFloor(99, 1)).toBe(false);
    expect(validFloor(-1, 1)).toBe(false);
    expect(validFloor(Number.NaN, 1)).toBe(false);
  });
});
