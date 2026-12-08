// Batch 4, bundle D: the Online room's listeners are replaced when it hooks the link again (not added a second time).
import { describe, it, expect } from 'vitest';
import * as G from '../../src/gd/runtime';
import { OnlineRoom } from '../../src/online/client';

describe('batch 4 D: OnlineRoom.hook', () => {
  it('hooked again after every run, a refusal, a said line and a duel result are still heard once', () => {
    const room: any = new OnlineRoom({ url: 'ws://x' } as any, {}, 0);
    const link: any = {};
    for (const k of ['ended', 'descent_started', 'descent_refused', 'server_said', 'duel_started', 'duel_packet', 'duel_ended']) link[k] = new G.Signal();
    room.link = link;
    room.hook(); room.hook(); room.hook();
    link.descent_refused.$emit('Not here');
    link.server_said.$emit('Hello');
    link.duel_ended.$emit(1, [1, 2]);
    expect(room.refusals).toEqual(['Not here']);
    expect(room.said).toEqual(['Hello']);
    expect(room.duelResults.length).toBe(1);
    link.ended.$emit('closed');
    expect(room.endedReason).toBe('closed');
  });
});

import { vi } from 'vitest';
import { AssetStore } from '../../src/client/assets';

describe('batch 4 D: the pack manifest', () => {
  it('one dropped connection while the manifest is asked for does not cost the session its art', async () => {
    vi.stubGlobal('location', { search: '' });
    let calls = 0;
    vi.stubGlobal('fetch', async () => {
      if (++calls === 1) throw new TypeError('network');
      return { ok: true, json: async () => ({ packs: { core: { sheets: [], names: ['a/b'] } } }) };
    });
    const store = new AssetStore('');
    await store.init();
    expect(calls).toBe(2);
    expect(store.packOf('a/b')).toBe('core');
    vi.unstubAllGlobals();
  });
});
