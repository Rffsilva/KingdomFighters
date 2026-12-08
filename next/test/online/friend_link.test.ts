import { afterEach, describe, expect, it } from 'vitest';
import { OnlineSession, friendUrl } from '../../src/online/session';
import { OwnerScenario } from '../../src/game/owner_scenario';
import { NetInput } from '../../src/game/net_input';
import { haveData, startServer, sheetOf, until, wsf, OnlineRoom, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

describe('the friend link address', () => {
  it('is the game\'s page with the code, the gate and a test server kept', () => {
    expect(friendUrl('https://play.kingdomfighters.dev/next/online.html', 'ABCD2345')).toBe('https://play.kingdomfighters.dev/next/?join=ABCD-2345');
    expect(friendUrl('https://play.kingdomfighters.dev/next/', 'ABCD2345', 'dungeon')).toBe('https://play.kingdomfighters.dev/next/?join=ABCD-2345&at=dungeon');
    expect(friendUrl('http://127.0.0.1:5189/online.html?kf_server=ws%3A%2F%2F127.0.0.1%3A9&direct=0', 'ABCD2345'))
      .toBe('http://127.0.0.1:5189/?join=ABCD-2345&kf_server=ws%3A%2F%2F127.0.0.1%3A9');
  });
});

(haveData ? describe : describe.skip)('one click brings a friend into the Kingdom', () => {
  const session = (name: string) => new OnlineSession(server!.url, () => sheetOf(name), false, wsf);
  const linkOf = (url: string) => { const u = new URL(url); return { join: u.searchParams.get('join')!, at: u.searchParams.get('at') }; };

  it('a link shared at a gate lands a guest in the courtyard at that gate, and a member follows it with no card', async () => {
    server = await startServer();
    const a = session('Ann');
    expect(await a.register(server.state.ensureBootstrap(), 'ann@example.com', 'Ann', 'password1')).toBe(true);
    expect(await a.found('Greywater')).toBe(true);
    expect(await a.enter(a.kingdoms[0])).toBe(true);
    a.stand('dungeon');
    const url = await a.shareLink('https://play.kingdomfighters.dev/next/online.html');
    expect(url).toMatch(/\/next\/\?join=[A-Z2-9]{4}-[A-Z2-9]{4}&at=dungeon$/);
    const { join, at } = linkOf(url);

    // Bob has no account: the link says who invites, one name makes him a guest, and he stands at Ann's gate
    const b = session('Bob');
    expect(await b.resume()).toBe(false);
    expect(await b.linkInfo(join)).toEqual({ valid: true, kingdom: a.kingdom!.code, kingdomName: 'Greywater', by: 'Ann' });
    expect(await b.playAsGuest(join, 'Bob')).toBe(true);
    expect(b.guest).toBe(true);
    expect(await b.follow(join, at)).toBe(true);
    expect(b.kingdom?.name).toBe('Greywater');
    await until(() => a.players().length === 2 && a.standing('dungeon') === 2);
    expect(a.players().map((p) => p.name).sort()).toEqual(['Ann', 'Bob']);

    // the same link again (a member now): no new member, the room again; a link without a gate leaves him where he enters
    b.leave();
    expect(await b.follow(join)).toBe(true);
    expect(b.door).toBe(null);
    expect(server.state.kingdoms.kingdoms.get(a.kingdom!.code)!.members.size).toBe(2);
    // any member shares the Kingdom's one link
    expect(linkOf(await b.shareLink('https://x.dev/next/')).join).toBe(join);

    // the guest keeps the account
    expect(await b.keep('nope', 'password2')).toBe('');
    expect(b.notice).toMatch(/email/);
    expect(await b.keep('bob@example.com', 'password2')).toMatch(/^[A-Z2-9]{4}(-[A-Z2-9]{4}){3}$/);
    expect(b.guest).toBe(false);
    const c = session('Bob');
    expect(await c.signIn('bob@example.com', 'password2')).toBe(true);
    expect(c.kingdoms.map((k) => k.name)).toEqual(['Greywater']);
    a.leave(); b.leave();
  }, 30000);

  it('a party link opened after the party left goes after it: the friend joins the run under way', async () => {
    server = await startServer();
    const a = session('Ann');
    await a.register(server.state.ensureBootstrap(), 'ann@example.com', 'Ann', 'password1');
    await a.found('Greywater');
    await a.enter(a.kingdoms[0]);
    a.stand('dungeon');
    const { join, at } = linkOf(await a.shareLink('https://play.kingdomfighters.dev/next/'));
    await new Promise((r) => setTimeout(r, 300));
    a.go(5);
    await until(() => !!a.room!.descent, 8000);
    const b = session('Bob');
    await b.playAsGuest(join, 'Bob');
    let ticks = 0;
    const step = (r: OnlineRoom) => { const d = r.descent; if (d) r.stepDescent(NetInput.pack(OwnerScenario.bot(d.game, d.side, 2, ticks))); };
    a.room!.stopPump();
    const loop = setInterval(() => { step(a.room!); if (b.room?.descent) { b.room.stopPump(); step(b.room); } ticks++; }, 1000 / 60);
    try {
      expect(await b.follow(join, at)).toBe(true);
      await until(() => b.runs().length === 1, 5000);
      expect(b.runs()[0]).toMatchObject({ door: 'dungeon', names: ['Ann'], free: 3 });
      expect(await b.chase(at)).toBe(true);
      await until(() => !!b.room!.descent?.ready, 15000);
      const before = b.room!.descent.game.sim.tick;
      await until(() => b.room!.descent.game.sim.tick > before + 120, 10000);
      expect(b.doing()).toBe('dungeon');
      const players = (r: OnlineRoom) => [...r.descent.game.runner.seated].filter(Boolean).length;
      expect(players(a.room!)).toBe(2);
      expect(players(b.room!)).toBe(2);
      // nothing left to join for a third: the list shows the party with one seat fewer
      await until(() => [...a.room!.link.runs.values()][0]?.get('free') === 2, 5000);
    } finally { clearInterval(loop); }
    a.leave(); b.leave();
  }, 60000);

  it('a dead link is refused in words', async () => {
    server = await startServer();
    const b = session('Bob');
    expect((await b.linkInfo('ZZZZ-ZZZZ')).valid).toBe(false);
    expect(await b.playAsGuest('ZZZZ-ZZZZ', 'Bob')).toBe(false);
    expect(b.notice).toMatch(/invite/);
  }, 30000);
});
