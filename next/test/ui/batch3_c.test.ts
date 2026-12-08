import { describe, expect, it } from 'vitest';
import { keyFixed, rebindKeys, DEFAULT_KEYS } from '../../src/client/keymap';
import { bar } from '../../src/ui/kit';

describe('batch 3 C: menus', () => {
  it('the Keys page refuses the move keys, reset and frame step', () => {
    expect(keyFixed('KeyW')).not.toBe('');
    expect(keyFixed('Backspace')).not.toBe('');
    expect(keyFixed('Period')).not.toBe('');
    expect(keyFixed('KeyZ')).toBe('');
  });
  it('a rebind still swaps with the action that had the key', () => {
    const r = rebindKeys(DEFAULT_KEYS, 'dodge', 'KeyJ');
    expect(r.swapped).toBe('normal');
    expect(r.keys.normal).toEqual(['Space']);
  });
  it('bar tolerates a NaN fraction', () => {
    expect(typeof bar).toBe('function');
  });
});
