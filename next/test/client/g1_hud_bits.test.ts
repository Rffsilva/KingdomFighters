import { describe, expect, it } from 'vitest';
import { perfLine, PerfReadout, WINDOW_TICKS } from '../../src/client/perf_readout';
import { sizeText } from '../../src/client/loading';
import { POPUPS, popupOf } from '../../src/view/popup_tints';
import { STYLE } from '../../src/client/style';

describe('the perf readout (F3)', () => {
  it('writes its line after a whole window of ticks, with the ticks over budget counted', () => {
    const r = new PerfReadout();
    for (let i = 0; i < WINDOW_TICKS - 1; i++) r.record(1);
    expect(r.text).toBe('');
    r.record(20);
    expect(r.text).toMatch(/tick avg 1\.3 ms  worst 20\.0 ms  over budget 1\/60$/);
    expect(perfLine(60, 120, 4, 0, 60)).toBe('60 fps  tick avg 2.0 ms  worst 4.0 ms  over budget 0/60');
  });
});

describe('the pack loading bar', () => {
  it('says the size of what is coming (pack_loading_bar.gd size_text)', () => {
    expect(sizeText(0)).toBe('');
    expect(sizeText(3 * 1048576)).toBe('3.0 MB');
    expect(sizeText(12 * 1048576 + 400000)).toBe('12 MB');
  });
});

describe('the floating words', () => {
  const sim = { fighters: [{ parry_immunity_ticks: 0, in_invulnerable_frames: () => false }, { status_effect: { id: 'burn', display_name: 'Burning' }, parry_immunity_ticks: 0, in_invulnerable_frames: () => true }] };
  const get = (o: any) => (k: string) => o[k];
  it('knows the events that float words', () => { for (const t of ['dot', 'evade', 'interrupted', 'stagger', 'status', 'hazard']) expect(POPUPS.has(t)).toBe(true); expect(POPUPS.has('hit')).toBe(false); });
  it('a burn tints by its status, a dodge is bone, the name of a status is upper case', () => {
    const type = () => 'fire';
    expect(popupOf('dot', {}, get({ damage: 7, status: 'burn' }), sim, type)).toMatchObject({ text: '-7' });
    expect(popupOf('evade', {}, get({ target: 0 }), sim, type)).toEqual({ text: 'DODGED', color: STYLE.bone });
    expect(popupOf('evade', {}, get({ target: 1 }), sim, type)?.text).toBe('INVULNERABLE');
    expect(popupOf('status', {}, get({ target: 1, status: 'burn' }), sim, type)?.text).toBe('BURNING');
    expect(popupOf('interrupted', {}, get({}), sim, type)).toEqual({ text: 'INTERRUPTED', color: STYLE.grace });
  });
});
