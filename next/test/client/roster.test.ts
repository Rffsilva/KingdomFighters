// The browser save's roster of five, its one-time migration from the single-character save, and the Godot save takeover's parser.
import { describe, expect, it, beforeEach } from 'vitest';
import { setup, haveData } from '../game/setup';
import { loadSave, writeSave, newSheet, startCharacter, loadRoster, saveOrNew } from '../../src/client/local_save';
import { SAVE_KEY, OLD_SAVE_KEY, SLOTS, readRoster, slotInfos, selectSlot, deleteSlot, firstEmptySlot } from '../../src/client/roster';
import { DONE_KEY, ACCOUNT_KEY, CHARACTERS_KEY, parseGodotSave, recordText, importGodotSave } from '../../src/client/godot_import';
import { AccountChest } from '../../src/sim/account_chest';
import * as G from '../../src/gd/runtime';

let m: Record<string, string>;
beforeEach(() => { m = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; });

(haveData ? describe : describe.skip)('the roster', () => {
  it('moves the old one-character save into slot 0, once and silently', () => {
    setup();
    const sheet = G.toPlain(newSheet('wizard', 9, 'Old').to_dict(true));
    m[OLD_SAVE_KEY] = JSON.stringify({ sheet, chest: { gold: 77 } });
    const back = loadSave()!;
    expect(back.sheet.name).toBe('Old');
    expect(back.chest.gold).toBe(77);
    expect(m[OLD_SAVE_KEY]).toBeUndefined();
    expect(JSON.parse(m[SAVE_KEY]).slots).toHaveLength(SLOTS);
    expect(slotInfos()[0]).toMatchObject({ name: 'Old', classId: 'wizard', level: 9 });
  });

  it('keeps five characters, plays the active one and leaves the others alone', () => {
    setup();
    startCharacter(0, 'barbarian', 'Ann');
    startCharacter(2, 'wizard', 'Bea', 4);
    expect(readRoster()!.active).toBe(2);
    const s = loadSave()!;
    expect(s.sheet.name).toBe('Bea');
    s.sheet.level = 6; s.chest.gold = 50;
    writeSave(s);
    expect(slotInfos().map((c) => c && c.name)).toEqual(['Ann', null, 'Bea', null, null]);
    expect(slotInfos()[2]!.level).toBe(6);
    selectSlot(0);
    expect(loadSave()!.sheet.name).toBe('Ann');
    expect(loadSave()!.chest.gold).toBe(50); // the chest is the account's, shared
    expect(firstEmptySlot()).toBe(1);
    expect(loadRoster().slots.filter(Boolean)).toHaveLength(2);
  });

  it('a new character in an empty slot does not erase the others; delete empties its slot and moves on', () => {
    setup();
    startCharacter(0, 'ranger', 'One'); startCharacter(1, 'monk', 'Two');
    expect(loadSave()!.sheet.name).toBe('Two');
    deleteSlot(1);
    expect(slotInfos().map((c) => c && c.name)).toEqual(['One', null, null, null, null]);
    expect(loadSave()!.sheet.name).toBe('One'); // the active slot moved to a character that is left
    deleteSlot(0);
    expect(loadSave()).toBeNull();
    expect(saveOrNew('barbarian', 1).sheet.level).toBe(1);
  });

  it('stamps saved_at only when a character changes', () => {
    setup();
    startCharacter(0, 'cleric', 'Cy');
    const first = readRoster()!.slots[0]!.saved_at;
    expect(first).toBeGreaterThan(0);
    const s = loadSave()!;
    s.sheet.saved_at = 5; // an old stamp
    m[SAVE_KEY] = JSON.stringify({ ...readRoster(), slots: [{ ...readRoster()!.slots[0], saved_at: 5 }, null, null, null, null] });
    writeSave(loadSave()!); // unchanged content keeps the stamp
    expect(readRoster()!.slots[0]!.saved_at).toBe(5);
  });
});

(haveData ? describe : describe.skip)('the Godot save takeover', () => {
  const godotFiles = () => {
    setup();
    const a = G.toPlain(newSheet('druid', 12, 'Fern').to_dict());
    const b = G.toPlain(newSheet('monk', 3, 'Kai').to_dict());
    return { characters: JSON.stringify({ slots: [null, a, null, { name: 'Old', stats_v: 0 }, b] }), account: JSON.stringify({ gold: 321 }) };
  };

  it('reads a FILE_DATA record as text', () => {
    expect(recordText({ timestamp: 1, mode: 33206, contents: new TextEncoder().encode('{"slots":[]}') })).toBe('{"slots":[]}');
    expect(recordText({})).toBeNull();
    expect(CHARACTERS_KEY).toBe('/userfs/godot/app_userdata/Kingdom Fighters/characters.json');
    expect(ACCOUNT_KEY.endsWith('/account.json')).toBe(true);
  });

  it('turns characters.json and account.json into a roster, keeping slot numbers, dropping what the game no longer reads', () => {
    const doc = parseGodotSave(godotFiles())!;
    expect(doc.slots.map((s) => s && s.name)).toEqual([null, 'Fern', null, null, 'Kai']);
    expect(doc.active).toBe(1);
    expect(doc.chest!.gold).toBe(321);
    expect(parseGodotSave({ characters: '{"slots":[null]}' })).toBeNull();
    expect(parseGodotSave({ characters: 'not json' })).toBeNull();
  });

  it('imports once into an empty roster and never over a character', () => {
    const files = godotFiles();
    expect(importGodotSave(files)).toBe(true);
    expect(slotInfos().map((c) => c && c.name)).toEqual([null, 'Fern', null, null, 'Kai']);
    expect(loadSave()!.sheet.name).toBe('Fern');
    expect(m[DONE_KEY]).toBeTruthy();
    deleteSlot(1); deleteSlot(4);
    expect(importGodotSave(files)).toBe(false); // done: it does not come back
    m = {}; Object.assign(m, {}); (globalThis as any).localStorage.setItem(SAVE_KEY, JSON.stringify({ slots: [{ name: 'Mine', archetype: 'res://data/archetypes/wizard.tres', level: 2 }, null, null, null, null], chest: null, active: 0 }));
    expect(importGodotSave(files)).toBe(false); // a character is there
    expect(slotInfos()[0]!.name).toBe('Mine');
    void AccountChest;
  });
});
