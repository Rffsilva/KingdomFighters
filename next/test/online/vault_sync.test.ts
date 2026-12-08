// The roster of five against a local game server: two "devices" (two browser storages) see the same characters, and a conflict resolves.
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { haveData, startServer, account, wsf, until, type Server } from './harness';
import { setup } from '../game/setup';
import { AccountClient } from '../../netcode/src/accountClient';
import { VaultSync, STATE_KEY } from '../../src/online/vault_sync';
import { startCharacter, loadSave, writeSave } from '../../src/client/local_save';
import { readRoster, slotInfos, writeRoster } from '../../src/client/roster';
import { SettingsStore, SETTINGS_KEY } from '../../src/ui/views/settings';
import { markLesson, markTour, readProgress } from '../../src/modes/progress_store';
import { takeTip } from '../../src/modes/guidance';

type Mem = Record<string, string>;
let current: Mem = {};
/** Makes `mem` the browser storage of the "device" that acts now. */
const device = (mem: Mem) => { current = mem; (globalThis as any).localStorage = { getItem: (k: string) => current[k] ?? null, setItem: (k: string, v: string) => { current[k] = v; }, removeItem: (k: string) => { delete current[k]; } }; };

(haveData ? describe : describe.skip)('vault sync', () => {
  let server: Server; let token = '';
  beforeAll(async () => {
    setup(); AccountClient.wakeMs = 0;
    server = await startServer();
    const a: any = account(server);
    const reg: any = await a.register(server.state.ensureBootstrap(), 'sync@example.com', 'Syd', 'password1');
    token = a.token; expect(reg.ok).toBe(true);
  });
  afterAll(async () => { await server.stop(); });

  /** Two "devices" share this process and every sync hears every save, so a device may only take over once no sync has a send
   *  pending or under way: an answer that lands after the switch would be written into the other device's storage. */
  const idle = (...syncs: VaultSync[]) => until(() => syncs.every((x: any) => !x.busy && !x.timer));

  const sync = (chooser?: any, onReplaced?: () => void) => new VaultSync({ url: server.url, token, wsFactory: wsf, debounceMs: 20, chooser, onReplaced });

  it('sends a device\'s characters, and a second device takes them', async () => {
    const one: Mem = {}; device(one);
    startCharacter(0, 'barbarian', 'Ann', 5); startCharacter(3, 'wizard', 'Bea', 8);
    const s1 = sync(); await s1.pull();
    expect(server.state.vault(1).rev).toBeGreaterThan(0);
    expect(server.state.vault(1).roster.slots.filter(Boolean)).toHaveLength(2);

    const two: Mem = {}; device(two);
    let replaced = 0;
    const s2 = sync(undefined, () => { replaced++; }); await s2.pull();
    expect(slotInfos().map((c) => c && c.name)).toEqual(['Ann', null, null, 'Bea', null]);
    expect(replaced).toBe(1);
    expect(loadSave()!.sheet.name).toBe('Ann');

    // a save on device two is pushed (debounced) and device one finds it
    const s = loadSave()!; s.sheet.level = 9; s.chest.gold = 400; writeSave(s);
    await until(() => server.state.vault(1).chest.gold === 400);
    await idle(s1, s2);
    s2.stop(); // one device acts at a time here
    device(one); await s1.pull();
    expect(loadSave()!.chest.gold).toBe(400);
    expect(slotInfos()[0]!.level).toBe(9);
    s1.stop();
  });

  it('a send that finds the server ahead keeps this device\'s own characters and takes the server\'s', async () => {
    const one: Mem = {}; device(one);
    const s1 = sync(); await s1.pull();
    const before = server.state.vault(1).rev;
    const two: Mem = {}; device(two);
    const s2 = sync(); await s2.pull();
    await until(() => !!loadSave());
    const t = loadSave()!; t.chest.gold = 999; writeSave(t); await until(() => server.state.vault(1).rev > before);
    await idle(s1, s2);
    s2.stop(); device(one);
    const u = loadSave()!; u.chest.gold = 1; writeSave(u); // device one saves without having pulled device two's change
    startCharacter(2, 'monk', 'Made here', 4); // a character made on device one, never synced
    await until(() => /brought together/.test(s1.status));
    expect(loadSave()!.chest.gold).toBe(999);
    expect(slotInfos().map((c) => c && c.name)).toContain('Made here');
    await until(() => server.state.vault(1).roster.slots.some((x: any) => x?.name === 'Made here'));
    await idle(s1);
    // clean up for the tests after this one
    const doc = readRoster()!; doc.slots[2] = null; writeRoster(doc);
    await until(() => !server.state.vault(1).roster.slots.some((x: any) => x?.name === 'Made here'));
    await idle(s1);
    s1.stop();
  });

  it('two different characters in one slot ask which to keep, per slot', async () => {
    const fresh: Mem = {}; device(fresh);
    startCharacter(0, 'ranger', 'Local', 3); // the server holds Ann in slot 0
    const asked: any[] = [];
    const s = sync(async (plan: any) => { asked.push(plan.get('conflicts')); return { '0': 'device' }; });
    await s.pull();
    expect(asked).toHaveLength(1);
    expect(asked[0]).toContain('slot 0');
    expect(slotInfos().map((c) => c && c.name)).toEqual(['Local', null, null, 'Bea', null]); // device's slot 0 kept, the account's slot 3 comes along
    await until(() => server.state.vault(1).roster.slots[0]?.name === 'Local');
    s.stop();

    const other: Mem = {}; device(other);
    startCharacter(0, 'monk', 'Other', 2);
    const s2 = sync(async () => ({ '0': 'account' })); await s2.pull();
    expect(slotInfos()[0]!.name).toBe('Local');
    s2.stop();
  });

  it('the combat options and the tutorial, tour and tip progress go along, and a second device gets them', async () => {
    const one: Mem = {}; device(one);
    const s1 = sync(); await s1.pull();
    new SettingsStore().setMask(5); // Combo and Specials fire by themselves
    markLesson(0); markLesson(1); markTour('bank'); takeTip('first_feast', true);
    await until(() => server.state.vault(1).settings?.auto_flags === 5);
    expect(server.state.vault(1).settings.progress).toEqual({ lessons: ['attacks', 'move'], tour_done: ['bank'], tips: ['first_feast'] });
    await idle(s1);
    s1.stop();

    const two: Mem = {}; device(two);
    markTour('pen'); // this device knows a stop the account does not: the two join
    let replaced = 0;
    const s2 = sync(undefined, () => { replaced++; }); await s2.pull();
    const saved = JSON.parse(two[SETTINGS_KEY]);
    expect([saved.autoCombo, saved.autoUnique, saved.autoSpecials, saved.autoSupers]).toEqual([true, false, true, false]);
    expect(readProgress().lessons.sort()).toEqual([0, 1]); expect(readProgress().tour.sort()).toEqual(['bank', 'pen']);
    expect(JSON.parse(two['kf.next.tips.v1'])).toEqual(['first_feast']);
    expect(replaced).toBeGreaterThan(0);
    await until(() => (server.state.vault(1).settings?.progress?.tour_done ?? []).includes('pen'));
    // a change on device two reaches the account: Supers on as well
    new SettingsStore().setMask(13);
    await until(() => server.state.vault(1).settings?.auto_flags === 13);
    await idle(s2);
    s2.stop();
  });

  it('offline or signed out: local only, no error', async () => {
    const lone: Mem = {}; device(lone);
    startCharacter(0, 'monk', 'Solo');
    const s = new VaultSync({ url: 'ws://127.0.0.1:1', token: 'x', wsFactory: wsf });
    await s.pull();
    expect(s.status).toMatch(/can't be reached/);
    expect(loadSave()!.sheet.name).toBe('Solo');
    expect(readRoster()!.slots[0]!.name).toBe('Solo');
    expect(lone[STATE_KEY]).toBeUndefined();
    s.stop();
  });
});
