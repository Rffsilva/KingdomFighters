import { describe, expect, it } from 'vitest';
import { DOORS } from '../../src/modes/kingdom_mode';
import { MODES } from '../../src/modes/registry';

describe('the courtyard doors', () => {
  it('the Online stop leads to the Online page, which the launcher lists too', () => {
    expect(DOORS.online).toBe('online.html');
    expect(MODES.find((m: any) => m.href === DOORS.online)?.ready).toBe(true);
  });
});
