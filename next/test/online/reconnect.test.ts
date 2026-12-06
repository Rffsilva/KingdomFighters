import { afterEach, describe, expect, it } from 'vitest';
import { OnlineSession } from '../../src/online/session';
import { haveData, startServer, twoFriends, sheetOf, until, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

(haveData ? describe : describe.skip)('the Online session wins the room back when the connection drops', () => {
  it('a dropped link is entered again and the friend is seen again', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const mk = (name: string, tok: string) => { const s = new OnlineSession(server!.url, () => sheetOf(name), false, wsf); s.account.token = tok; s.retryDelays = [50, 100, 200]; return s; };
    const a = mk('Ann', ann.token), b = mk('Bob', bob.token);
    const row = { code, name: 'Home', members: 2, online: 0, role: 'admin' };
    expect(await a.enter(row)).toBe(true);
    expect(await b.enter({ ...row, role: 'player' })).toBe(true);
    await until(() => a.players().length === 2);
    const first = a.room!;
    (first.transport as any).closed.$emit();
    expect(first.lost()).not.toBe('');
    await until(() => a.status === '' && a.room !== first && a.players().length === 2, 8000);
    expect(a.notice).toBe('Connection won back.');
    expect(a.attempts).toBeGreaterThan(0);
    a.leave(); b.leave();
  }, 30000);

  it('gives up after its tries and says so, and leaving stops it', async () => {
    server = await startServer();
    const { ann, code } = await twoFriends(server);
    const a = new OnlineSession(server.url, () => sheetOf('Ann'), false, wsf);
    a.account.token = ann.token; a.retryDelays = [30, 30];
    await a.enter({ code, name: 'Home', members: 2, online: 0, role: 'admin' });
    await server.stop(); server = null;
    (a.room!.transport as any).closed.$emit();
    await until(() => a.status === 'gone', 15000, 20);
    expect(a.notice).toMatch(/lost/);
    a.leave();
    expect(a.status).toBe('');
  }, 30000);
});
