import { describe, expect, it } from 'vitest';
import { DEADZONE, VERTICAL_RATIO, isStickScroll } from '../../src/client/pad_cursor';

describe('the pad cursor and the right stick', () => {
  it('a push mostly up or down, with no cursor shown, scrolls; anything else points', () => {
    expect(isStickScroll(0, 0.9, false)).toBe(true);
    expect(isStickScroll(0.1, 0.9, false)).toBe(true);
    expect(isStickScroll(0.5, 0.9, false)).toBe(false); // a diagonal push shows the cursor
    expect(isStickScroll(0.9, 0, false)).toBe(false);
    expect(isStickScroll(0, DEADZONE - 0.01, false)).toBe(false);
    expect(isStickScroll(0, 0.9, true)).toBe(false); // with the cursor shown the stick is the cursor's
    expect(VERTICAL_RATIO).toBeGreaterThan(1);
  });
});
