// Batch 6, bundle G: the shell, saves, Online (what the built game and a party run met).
import { describe, expect, it, beforeEach, afterEach } from 'vitest';
import { setup, haveData } from '../game/setup';
import * as G from '../../src/gd/runtime';
import { VaultMerge } from '../../src/game/vault_merge';
import { SkillUpgrades } from '../../src/game/skill_upgrades';
import { OwnerSession } from '../../src/game/owner_session';
import { loadSave, newSheet, writeSave, sheetOfDict } from '../../src/client/local_save';
import { SAVE_KEY, writeRoster, emptyDoc } from '../../src/client/roster';
import { AccountChest } from '../../src/sim/account_chest';
import { REBINDABLE } from '../../src/client/keymap';
import { CourtyardRoom } from '../../src/modes/courtyard_room';
import { readFileSync } from 'node:fs';

let m: Record<string, string>;
beforeEach(() => { m = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; });

describe('the sync card (account and device differ)', () => {
  it('says when each copy was saved instead of throwing', () => {
    expect(G.Time.get_datetime_string_from_unix_time(1796934000, true)).toBe('2026-12-10 20:20:00');
    expect(G.Time.get_datetime_string_from_unix_time(0)).toBe('1970-01-01T00:00:00');
    expect(VaultMerge.when(G.dict([['saved_at', 1796934000]]))).toBe('saved 2026-12-10 20:20 UTC');
    expect(VaultMerge.when(G.dict([]))).toBe('saved before times were kept');
  });
});

(haveData ? describe : describe.skip)('a party with an upgraded Skill', () => {
  it('names the Skill and reads the name back (var_to_str, str_to_var)', () => {
    setup();
    expect(G.str_to_var(G.var_to_str(G.dict([['damage', 10], ['pierce', true], ['name', 'x']])))).toEqual(G.dict([['damage', 10], ['pierce', true], ['name', 'x']]));
    expect(G.str_to_var('{not json')).toBeNull();
    const sk = G.res('res://data/specials/ember_motes.tres');
    const baked = SkillUpgrades.from_fx(sk, G.dict([['damage', 10]]));
    const os: any = Object.create((OwnerSession as any).prototype);
    const key = os._key_of(baked);
    expect(key).toBe('@baked|res://data/specials/ember_motes.tres|{"damage":10}');
    const back = os._action_of(key);
    expect(back.baked_from).toBe('res://data/specials/ember_motes.tres');
    expect(G.toPlain(back.baked_fx)).toEqual({ damage: 10 });
  });
});

(haveData ? describe : describe.skip)('a saved character with a field the game cannot read', () => {
  const put = (sheet: any, chest: any = null) => { m[SAVE_KEY] = JSON.stringify({ slots: [sheet, null, null, null, null], chest, active: 0 }); };
  it('keeps the fighter, its level and its other fields', () => {
    setup();
    const good = G.toPlain(newSheet('wizard', 9, 'Wren').to_dict(true));
    put({ ...good, stats: 'garbage', specials: null });
    const s = loadSave()!;
    expect(s).not.toBeNull();
    expect(s.sheet.name).toBe('Wren');
    expect(s.sheet.level).toBe(9);
  });
  it('keeps the chest gold when a list in the chest is broken', () => {
    setup();
    const good = G.toPlain(newSheet('wizard', 9, 'Wren').to_dict(true));
    put(good, { gold: 321, pieces: null, kingdom: 5, jewels: 'x' });
    expect(loadSave()!.chest.gold).toBe(321);
  });
  it('makes a level and a name that make sense', () => {
    setup();
    const good = G.toPlain(newSheet('wizard', 9, 'Wren').to_dict(true));
    expect(sheetOfDict({ ...good, level: 99 }).level).toBe(30);
    expect(sheetOfDict({ ...good, level: -4 }).level).toBe(1);
    expect(sheetOfDict({ ...good, name: null }).name).toBe('Hero');
  });
  it('still reads a good save', () => {
    setup();
    writeSave({ sheet: newSheet('cleric', 4, 'Cy'), chest: new AccountChest() });
    expect(loadSave()!.sheet.name).toBe('Cy');
  });
});

describe('a browser that will not take the save', () => {
  const made: any[] = [];
  const old = { document: (globalThis as any).document, addEventListener: (globalThis as any).addEventListener };
  beforeEach(() => {
    made.length = 0;
    (globalThis as any).document = { body: { appendChild: (e: any) => made.push(e) }, createElement: () => ({ style: {}, setAttribute() {}, addEventListener() {}, remove() {} }) };
  });
  afterEach(() => { (globalThis as any).document = old.document; });
  it('says so once, in a bar, when the storage is full', async () => {
    (globalThis as any).localStorage = { getItem: () => null, setItem: () => { throw new Error('QuotaExceededError'); }, removeItem() {} };
    const mod = await import('../../src/client/roster');
    mod.writeRoster(emptyDoc()); mod.writeRoster(emptyDoc());
    expect(made.length).toBe(1);
    expect(String(made[0].textContent)).toMatch(/cannot save/);
  });
});

describe('the Keys page', () => {
  it('does not list the Battles key (parked)', () => {
    expect(REBINDABLE.map((r) => r.action)).not.toContain('order');
    expect(REBINDABLE.map((r) => r.label)).toContain('Map');
  });
});

describe('a run on screen when the connection is lost', () => {
  it('the courtyard room is entered again at once, not when the run view happens to be gone', () => {
    const room: any = new CourtyardRoom({ url: 'ws://x', token: 't', code: 'c', direct: false, save: () => ({}) as any, wsFactory: (() => { throw new Error('no network'); }) as any, retryMs: [] });
    let closed = false;
    const old: any = { lost: () => 'The server closed.', transport: { ws: { closeReason: '' } }, close: () => { closed = true; }, refusals: [] };
    room.room = old; room.view = { stop() {} };
    room.poll();
    expect(room.room).toBeNull();
    expect(closed).toBe(true);
    room.stop();
  });
});

describe('the service worker', () => {
  it('answers a page asked for under a new address with the page cached under its name', () => {
    const sw = readFileSync(new URL('../../public/sw.js', import.meta.url), 'utf8');
    expect(sw).toMatch(/ignoreSearch: true/);
  });
});
