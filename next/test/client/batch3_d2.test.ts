// Batch 3, bundle D round 2: server refusals in plain words, boot failure, and the Online page that is told why it was hung up on.
import { afterEach, describe, expect, it, vi } from 'vitest';
import { errorText } from '../../netcode/src/accountClient';
import { WsHubTransport } from '../../netcode/src/wsHubTransport';
import { bootData } from '../../src/client/boot';
import { OnlineSession } from '../../src/online/session';
import { haveData, startServer, wsf, twoFriends, sheetOf, until, type Server } from '../online/harness';

afterEach(() => { vi.unstubAllGlobals(); });

describe('batch 3 D round 2', () => {
  it('every server error has a plain sentence, not "Something went wrong (code)"', () => {
    for (const c of ['not_found', 'bank_full', 'armory_full', 'too_many', 'empty', 'invalid_run', 'server_error', 'unknown_op']) {
      expect(errorText(c)).not.toMatch(/Something went wrong/);
    }
    expect(errorText('nope_never')).toMatch(/Something went wrong/);
  });

  it('the transport keeps the reason the server hung up with', () => {
    let ws: any;
    const t = new WsHubTransport('ws://x', () => (ws = { readyState: 1, send() {}, close() {}, onopen: null, onmessage: null, onclose: null, onerror: null }));
    t.enter('K', 'tok');
    ws.onmessage({ data: 'G|OK|K' });
    ws.onclose({ reason: 'replaced' });
    expect(t.closeReason).toBe('replaced');
  });

  it('a data bundle that never answers fails with a sentence instead of waiting for ever', async () => {
    vi.stubGlobal('fetch', (_u: string, init?: any) => new Promise((_r, rej) => init?.signal?.addEventListener('abort', () => rej(new Error('aborted')))));
    await expect(bootData('x', 20)).rejects.toThrow(/too long/);
  });
});

(haveData ? describe : describe.skip)('batch 3 D round 2: Online', () => {
  let server: Server | null = null;
  afterEach(async () => { await server?.stop(); server = null; });

  it('a window told it was replaced by another window of the same account does not fight to come back', async () => {
    server = await startServer();
    const { ann, code } = await twoFriends(server);
    const mk = () => { const s = new OnlineSession(server!.url, () => sheetOf('Ann'), false, wsf); s.account.token = ann.token; s.retryDelays = [30, 30]; return s; };
    const row = { code, name: 'Home', members: 2, online: 0, role: 'admin' };
    const one = mk(), two = mk();
    expect(await one.enter(row)).toBe(true);
    expect(await two.enter(row)).toBe(true); // the server hangs up on the first window
    await until(() => one.status === 'gone', 5000, 20);
    expect(one.notice).toMatch(/another window/);
    expect(server.gateway.rooms.get(code)!.host.count()).toBe(1);
    one.leave(); two.leave();
  }, 20000);

  it('a member removed from the Kingdom is told so, not left trying for a minute', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const b = new OnlineSession(server.url, () => sheetOf('Bob'), false, wsf); b.account.token = bob.token; b.retryDelays = [30, 30, 30];
    expect(await b.enter({ code, name: 'Home', members: 2, online: 0, role: 'player' })).toBe(true);
    const members: any = await ann.members(code);
    const bobId = members.members.find((m: any) => m.name === 'Bob').id;
    await ann.kick(code, bobId);
    await until(() => b.status === 'gone', 5000, 20);
    expect(b.notice).toMatch(/no longer in this Kingdom/);
    b.leave();
  }, 20000);

  it('a room that fails hangs up on its players, so they enter again instead of sitting in a dead room', async () => {
    server = await startServer();
    const { ann, code } = await twoFriends(server);
    const a = new OnlineSession(server.url, () => sheetOf('Ann'), false, wsf); a.account.token = ann.token; a.retryDelays = [30, 30, 30];
    await a.enter({ code, name: 'Home', members: 2, online: 0, role: 'admin' });
    const first = a.room!;
    const quiet = console.error; console.error = () => {};
    try { server.gateway.rooms.get(code)!.host.tickRoom = () => { throw new Error('broken'); }; await until(() => first.lost() !== '', 3000, 10); }
    finally { console.error = quiet; }
    await until(() => a.status === '' && a.room !== first, 8000, 20);
    expect(a.notice).toBe('Connection won back.');
    a.leave();
  }, 20000);
});
