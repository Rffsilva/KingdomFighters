// Batch 3, bundle D: input, sound, loading, saves and Online fixes that hold logic.
import { afterEach, describe, expect, it, vi } from 'vitest';
import { Assets } from 'pixi.js';
import { Input, typesText } from '../../src/client/input';
import { GameAudio } from '../../src/client/audio';
import { AssetStore } from '../../src/client/assets';
import { haveData, setup } from '../game/setup';
import { OnlineAccount } from '../../src/online/client';
import { OnlineSession } from '../../src/online/session';
import { haveData as haveServerData, startServer, wsf, account } from '../online/harness';

/** A window that only keeps listeners, so a key can be sent to an Input without a browser. */
const fakeWindow = () => {
  const fns = new Map<string, Set<(e: any) => void>>();
  const w: any = {
    addEventListener: (t: string, f: any) => { (fns.get(t) ?? fns.set(t, new Set()).get(t)!).add(f); },
    removeEventListener: (t: string, f: any) => { fns.get(t)?.delete(f); },
    fire: (t: string, e: any) => { for (const f of [...(fns.get(t) ?? [])]) f({ preventDefault() {}, repeat: false, ...e }); },
    count: () => [...fns.values()].reduce((n, s) => n + s.size, 0),
  };
  return w;
};

describe('input', () => {
  it('a key held down is read, and a key sent with Cmd is not taken (its keyup never comes on a Mac)', () => {
    const w = fakeWindow(); const input = new Input(w);
    w.fire('keydown', { code: 'KeyS', metaKey: true });
    expect(input.poll().moveY).toBe(0);
    w.fire('keydown', { code: 'KeyS', metaKey: false });
    expect(input.poll().moveY).toBe(1);
  });

  it('typing in a text box is not play', () => {
    const w = fakeWindow(); const input = new Input(w);
    w.fire('keydown', { code: 'KeyD', target: { tagName: 'INPUT', type: 'text' } });
    expect(input.poll().moveX).toBe(0);
    expect(typesText({ tagName: 'INPUT', type: 'email' } as any)).toBe(true);
    expect(typesText({ tagName: 'TEXTAREA' } as any)).toBe(true);
    expect(typesText({ tagName: 'INPUT', type: 'range' } as any)).toBe(false);
    expect(typesText({ tagName: 'BUTTON' } as any)).toBe(false);
    expect(typesText(null)).toBe(false);
  });

  it('dispose takes every listener away and lets go of what was held', () => {
    const w = fakeWindow(); const input = new Input(w);
    expect(w.count()).toBeGreaterThan(0);
    w.fire('keydown', { code: 'KeyD' });
    input.dispose();
    expect(w.count()).toBe(0);
    expect(input.poll().moveX).toBe(0);
  });
});

describe('sound', () => {
  afterEach(() => { delete (globalThis as any).window; });
  it('a sound that was closed is not woken by a late first press', () => {
    let made = 0;
    (globalThis as any).window = { AudioContext: class { constructor() { made++; } } };
    const a = new GameAudio();
    a.close();
    a.unlock();
    expect(made).toBe(0);
  });

  it('a sound bank that is cut off does not throw out of the first press', () => {
    const gain = () => ({ connect() {}, gain: { value: 0 } });
    (globalThis as any).window = { AudioContext: class { state = 'running'; destination = {}; createGain() { return gain(); } createBuffer() { return { copyToChannel() {} }; } } };
    const a: any = new GameAudio();
    a.bankBytes = new TextEncoder().encode('KFSB\x02\x00\x40\x1f\x00\x00\x05\x00\x03abc').buffer; // says five sounds, holds none
    expect(() => a.unlock()).not.toThrow();
  });

  it('an interrupted sound (Safari after a call) is resumed by the next press', () => {
    let resumed = 0;
    const gain = () => ({ connect() {}, gain: { value: 0 } });
    (globalThis as any).window = { AudioContext: class { state = 'interrupted'; destination = {}; createGain() { return gain(); } resume() { resumed++; return Promise.resolve(); } } };
    new GameAudio().unlock();
    expect(resumed).toBe(1);
  });
});

describe('art packs', () => {
  it('a pack that failed to download is downloaded again after a moment, and its names are not given up on', async () => {
    const store = new AssetStore();
    store.manifest = { packs: { p: { sheets: ['packs/p-0.json'], names: ['a/b'] } } };
    (store as any).nameToPack.set('a/b', 'p');
    let calls = 0;
    const load = vi.spyOn(Assets, 'load').mockImplementation((async () => {
      calls++;
      if (calls === 1) throw new Error('offline');
      return { textures: { 'a/b': { id: 1 } } };
    }) as any);
    await store.ensurePack('p');
    expect(store.packReady('p')).toBe(false);
    await store.preload(['a/b']); // asked inside the wait: not downloaded again, and not marked missing
    expect((store as any).missing.has('a/b')).toBe(false);
    expect(calls).toBe(1);
    (store as any).packFailedAt.set('p', Date.now() - AssetStore.PACK_RETRY_MS - 1);
    await store.ensurePack('p');
    expect(store.packReady('p')).toBe(true);
    expect(store.has('a/b')).toBe(true);
    load.mockRestore();
  });
});

describe('online', () => {
  it('signing in does not send the token of a sign-in that ended along with the password', async () => {
    const acc = new OnlineAccount({ url: 'ws://none' });
    const sent: any[] = [];
    (acc as any).accounts = { request: async (op: any) => { sent.push(op); return { ok: true, token: 'fresh', account: { id: 1, name: 'Ann' } }; } };
    acc.token = 'ended';
    await acc.login('a@example.com', 'password1');
    expect(sent[0].token).toBeUndefined();
    expect(acc.token).toBe('fresh');
    acc.token = 'ended';
    await acc.register('INVITE', 'b@example.com', 'Bea', 'password1');
    expect(sent[1].token).toBeUndefined();
  });

  it('only a refusal that came after the ask is shown', () => {
    const s: any = new OnlineSession('ws://none', () => ({}), false);
    s.room = { refusals: ['Stand in the gate hall to go down.'], link: { request_descent() {} } };
    expect(s.refusal()).toBe('Stand in the gate hall to go down.'); // nothing asked yet: the old line stands
    s.door = 'dungeon';
    s.go(1);
    expect(s.refusal()).toBe(''); // asked again, no refusal yet
    s.room.refusals.push('A dungeon is live already.');
    expect(s.refusal()).toBe('A dungeon is live already.');
  });
});

(haveData && haveServerData ? describe : describe.skip)('saves and sign-in against a server', () => {
  it('a character is saved back into the slot it was read from', async () => {
    setup();
    const mem: Record<string, string> = {};
    (globalThis as any).localStorage = { getItem: (k: string) => mem[k] ?? null, setItem: (k: string, v: string) => { mem[k] = v; }, removeItem: (k: string) => { delete mem[k]; } };
    const { startCharacter, loadSave, writeSave } = await import('../../src/client/local_save');
    const { selectSlot, slotInfos } = await import('../../src/client/roster');
    startCharacter(0, 'barbarian', 'Ann', 3);
    startCharacter(2, 'wizard', 'Bea', 4);
    selectSlot(0);
    const s = loadSave()!;
    expect(s.sheet.name).toBe('Ann');
    selectSlot(2); // another tab picked another character meanwhile
    s.sheet.level = 9;
    writeSave(s);
    const names = slotInfos().map((c) => c && `${c.name}${c.level}`);
    expect(names).toEqual(['Ann9', null, 'Bea4', null, null]);
  });

  it('a player whose sign-in ended can sign in again with the password', async () => {
    const server = await startServer();
    try {
      const a: any = account(server);
      const reg: any = await a.register(server.state.ensureBootstrap(), 'tok@example.com', 'Tok', 'password1');
      expect(reg.ok).toBe(true);
      const b: any = new OnlineAccount({ url: server.url, wsFactory: wsf });
      expect((await b.resume('ended-token')).ok).toBe(false);
      const again: any = await b.login('tok@example.com', 'password1');
      expect(again.ok).toBe(true);
    } finally { await server.stop(); }
  });
});
