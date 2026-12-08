import { describe, expect, it } from 'vitest';
import { PARKED, SYSTEMS, isClassParked, isModeParked, isSpotParked, parkedSign } from '../../src/modes/parked';
import { CLASSES, MODES, openClasses, openModes } from '../../src/modes/registry';

describe('parked systems', () => {
  it('every parked id names a known system, and every system names real modes and classes', () => {
    for (const id of PARKED) expect(SYSTEMS[id], id).toBeTruthy();
    for (const s of Object.values(SYSTEMS)) {
      for (const m of s.modes ?? []) expect(MODES.some((x) => x.id === m), m).toBe(true);
      for (const c of s.classes ?? []) expect(CLASSES.some((x) => x.id === c), c).toBe(true);
      if (s.sign) expect(s.spots).toContain(s.sign.spot);
    }
  });
  it('the list today: Battles, the Duel Pit, the hybrid classes and four trades are parked; the Open World is open', () => {
    expect([...PARKED].sort()).toEqual(['battles', 'duel_pit', 'extra_trades', 'hybrid_classes']);
    expect(openClasses().map((c) => c.id).sort()).toEqual(['barbarian', 'cleric', 'ranger', 'wizard']);
    for (const id of ['world', 'dungeon', 'courtyard', 'survivor', 'online', 'tutorial', 'training']) expect(openModes().some((m) => m.id === id), id).toBe(true);
    for (const id of ['battles', 'duel']) expect(openModes().some((m) => m.id === id), id).toBe(false);
  });
  it('a parked system closes its doors, stops and classes; the rest stay', () => {
    const list = ['open_world', 'duel_pit', 'hybrid_classes'];
    expect(isModeParked('world', list)).toBe(true);
    expect(isModeParked('dungeon', list)).toBe(false);
    expect(isSpotParked('open_world', list)).toBe(true);
    expect(parkedSign('open_world', list)).toBe('The road is closed');
    expect(isSpotParked('duel2', list)).toBe(true);
    expect(isSpotParked('gatekeeper', list)).toBe(false);
    expect(isClassParked('monk', list)).toBe(true);
    expect(isClassParked('wizard', list)).toBe(false);
    expect(isSpotParked('open_world', [])).toBe(false);
  });
  it('the core doors are never parkable and developer pages stay off the door list', () => {
    const parkable = new Set(Object.values(SYSTEMS).flatMap((s) => s.modes ?? []));
    for (const core of ['courtyard', 'dungeon', 'online', 'tutorial', 'survivor']) expect(parkable.has(core), core).toBe(false);
    expect(openModes().some((m) => m.dev)).toBe(false);
    expect(openModes(true).length).toBeGreaterThan(openModes().length);
    expect(openClasses().length).toBe(CLASSES.length - CLASSES.filter((c) => isClassParked(c.id)).length);
  });
});
