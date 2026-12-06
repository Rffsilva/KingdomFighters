import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';

describe('the netcode wire', () => {
  it('var_to_bytes carries a 64-bit seed (Survivors card notes) and a dictionary of them', () => {
    const d = new G.GDDict(); d.set('seed', 9223372036854775000n); d.set('n', 5);
    const back: any = G.bytes_to_var(G.var_to_bytes([d, 123456789012345678901n]));
    expect(back[0].get('seed')).toBe(9223372036854775000n);
    expect(back[0].get('n')).toBe(5);
    expect(back[1]).toBe(123456789012345678901n);
  });
});
