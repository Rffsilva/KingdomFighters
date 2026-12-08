// The courtyard's painted look (view-side): the castle table's stage by building level, art for every stop, deterministic NPC life.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { setup, haveData } from '../game/setup';
import { stageOf, tableTextures, tableProps } from '../../src/client/castle_growth';
import { STOP_ART } from '../../src/client/courtyard_stops';
import { npcLife, actProgress, DEFS } from '../../src/client/npc_motion';

describe('castle growth', () => {
  it('stages the buildings by level', () => {
    expect([0, 1, 3, 4, 7, 8, 10].map(stageOf)).toEqual([0, 1, 1, 2, 2, 3, 3]);
  });
  it('picks each piece by its building level', () => {
    const t = tableTextures({ keep: 9, walls: 2, farm: 0 });
    expect(t[0]).toBe('castle/table_base');
    expect(t).toContain('castle/piece_keep_3');
    expect(t).toContain('castle/piece_walls_1_back');
    expect(t).toContain('castle/piece_walls_1_front');
    expect(t).toContain('castle/piece_farm_0');
    expect(tableProps({ x: 0, y: 0, w: 100, h: 100 }, {})).toHaveLength(t.length);
  });
});

(haveData ? describe : describe.skip)('stop art', () => {
  it('has an art entry for every stop that has furniture or a figure', () => {
    setup();
    const layout = G.res('res://data/kingdom/courtyard.tres');
    const ids: string[] = layout.spots().map((s: any) => String(s.get('id')));
    // Stops that are a place to stand, a door painted by its building, or a yard painted by its own work props.
    const other = new Set(['hearth', 'feast', 'tree', 'map', 'table', 'roll', 'stands', 'duel_pit', 'duel0', 'duel1', 'marshal', 'open_world', 'dungeon_gate']);
    const missing = ids.filter((id) => !STOP_ART.includes(id as any) && !other.has(id) && !id.startsWith('work_'));
    expect(missing).toEqual([]);
    for (const id of STOP_ART) expect(ids).toContain(id);
  });
});

describe('npc life', () => {
  it('is a pure function of the tick', () => {
    const run = () => Array.from({ length: 400 }, (_, i) => npcLife('gatekeeper', i * 7, { x: 0, y: 0 }, { x: 900, y: 900 }, false));
    expect(run()).toEqual(run());
  });
  it('faces a near player and acts on its schedule', () => {
    const a = npcLife('blacksmith', 100, { x: 0, y: 0 }, { x: 100, y: 0 }, true);
    expect(a.facing).toBe(0);
    expect(Object.keys(DEFS)).toContain('blacksmith');
    expect(actProgress('blacksmith', 10)).toBe(0);
  });
});

describe('work picture', () => {
  it('closes the ring over a stroke and fades the floats', async () => {
    const { ringRadius, floatLook, RING_START, RING_END } = await import('../../src/client/courtyard_work_view');
    expect(ringRadius(0)).toBe(RING_START);
    expect(ringRadius(120)).toBe(RING_END);
    expect(ringRadius(60)).toBeCloseTo((RING_START + RING_END) / 2);
    expect(floatLook(0)).toEqual({ rise: 0, alpha: 1 });
    expect(floatLook(109).alpha).toBeLessThan(0.1);
  });
});
