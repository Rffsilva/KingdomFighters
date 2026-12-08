// Account recovery by key, the recovery key shown once, and the Kingdom admin tools (members, roles, kick, new invite code), through
// OnlineSession against the local Node server.
import { afterEach, describe, expect, it } from 'vitest';
import { OnlineSession } from '../../src/online/session';
import { haveData, startServer, sheetOf, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

(haveData ? describe : describe.skip)('account recovery and Kingdom admin tools', () => {
  const session = (name: string) => new OnlineSession(server!.url, () => sheetOf(name), false, wsf);

  it('a new account shows its recovery key once; the key gets the player back in with a new password and a new key', async () => {
    server = await startServer();
    const a = session('Ann');
    expect(await a.register(server.state.ensureBootstrap(), 'ann@example.com', 'Ann', 'password1')).toBe(true);
    const key = a.pendingKey;
    expect(key).toMatch(/\S{8,}/);
    const b = session('Ann');
    expect(await b.recover('ann@example.com', 'WRONG-KEY', 'newpassword1')).toBe(false);
    expect(b.notice).toMatch(/recovery/i);
    expect(await b.recover('ann@example.com', key, 'newpassword1')).toBe(true);
    expect(b.pendingKey).toMatch(/\S{8,}/);
    expect(b.pendingKey).not.toBe(key);
    const c = session('Ann');
    expect(await c.signIn('ann@example.com', 'password1')).toBe(false);
    expect(await c.signIn('ann@example.com', 'newpassword1')).toBe(true);
    // no mail on the test server: the code route says so
    expect(await session('x').forgot('ann@example.com')).toBe(false);
  });

  it('the owner promotes and demotes, an admin kicks and makes an invite code, a player can do none of it', async () => {
    server = await startServer();
    const ann = session('Ann'), bob = session('Bob'), cy = session('Cy');
    await ann.register(server.state.ensureBootstrap(), 'ann@example.com', 'Ann', 'password1');
    await ann.found('Greywater');
    const code = ann.kingdoms[0].code;
    for (const [s, mail, name] of [[bob, 'bob@example.com', 'Bob'], [cy, 'cy@example.com', 'Cy']] as const) {
      expect(await s.register(await ann.invite(code), mail, name, 'password1')).toBe(true);
    }
    const rows = await ann.members(code);
    expect(rows.map((m) => `${m.name}:${m.owner ? 'owner' : m.role}`).sort()).toEqual(['Ann:owner', 'Bob:player', 'Cy:player']);
    expect(rows.find((m) => m.me)!.name).toBe('Ann');
    const bobId = rows.find((m) => m.name === 'Bob')!.id, cyId = rows.find((m) => m.name === 'Cy')!.id;

    // a player can not kick, promote or make a code
    expect(await bob.kick(code, cyId)).toBe(false);
    expect(await bob.setRole(code, cyId, 'admin')).toBe(false);
    expect(await bob.invite(code)).toBe('');

    expect(await ann.setRole(code, bobId, 'admin')).toBe(true);
    expect((await ann.members(code)).find((m) => m.name === 'Bob')!.role).toBe('admin');
    expect(await bob.invite(code)).toMatch(/\S{6,}/);
    expect(await bob.kick(code, cyId)).toBe(true);
    expect((await ann.members(code)).map((m) => m.name).sort()).toEqual(['Ann', 'Bob']);
    await cy.loadKingdoms();
    expect(cy.kingdoms).toHaveLength(0);
    // an admin does not kick the owner; the owner demotes
    expect(await bob.kick(code, (await ann.members(code)).find((m) => m.owner)!.id)).toBe(false);
    expect(await ann.setRole(code, bobId, 'player')).toBe(true);
    expect(await bob.kick(code, bobId)).toBe(false);
  }, 30000);
});
