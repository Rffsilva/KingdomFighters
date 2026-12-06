import { describe, expect, it } from 'vitest';
import * as G from '../src/gd/runtime';
import { haveData, setup } from './game/setup';

describe.skipIf(!haveData)('EffectLooks', () => {
  it('loads art/style/effects.tres through the exporter', () => {
    setup();
    const looks = G.res('res://art/style/effects.tres');
    expect(looks).toBeTruthy();
    expect(looks.constructor.name).toBe('EffectLooks');
  });
});
