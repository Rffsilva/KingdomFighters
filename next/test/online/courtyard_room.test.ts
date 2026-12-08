// The walkable courtyard as the Online room: two clients see each other walk (with names), and the Gatekeeper's order takes the friends in the
// gate hall down any dungeon, not only the Crypt.
import { afterEach, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { SnapshotBuilder } from '../../src/view/snapshot';
import { lookOf } from '../../src/client/look';
import { CourtyardRoom, friendLook } from '../../src/modes/courtyard_room';
import { haveData, startServer, twoFriends, sheetOf, until, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

const walker = (x: number, y: number) => ({ sim: { fighters: [{ pos: new G.V2i(x * 100, y * 100), facing: 2 }] }, friends: null as any });

async function twoRooms(s: Server) {
  const { ann, bob, code } = await twoFriends(s);
  const mk = (who: any, name: string, arch: string) => {
    const sheet = sheetOf(name, arch, 7);
    const r = new CourtyardRoom({ url: s.url, token: who.token, code, wsFactory: wsf, direct: false, save: () => ({ sheet, chest: null as any }) });
    r.viewless = true;
    return r;
  };
  return { a: mk(ann, 'Ann', 'barbarian'), b: mk(bob, 'Bob', 'wizard'), code };
}

(haveData ? describe : describe.skip)('the courtyard as the Kingdom room', () => {
  it('each client sees the other walk, with the real name', async () => {
    server = await startServer();
    const { a, b } = await twoRooms(server);
    expect(await a.start()).toBe(true);
    expect(await b.start()).toBe(true);
    const wa = walker(100, 300), wb = walker(-200, 350);
    const tick = setInterval(() => { a.sync(wa); b.sync(wb); }, 16);
    await until(() => a.figures().fighters.length === 1 && b.figures().fighters.length === 1, 8000);
    wb.sim.fighters[0].pos = new G.V2i(-150 * 100, 360 * 100);
    await until(() => Math.abs(a.figures().fighters[0].x - -150 * 100) < 500, 5000);
    const seen = a.figures();
    expect(seen.fighters[0].name).toBe('Bob');
    expect(seen.fighters[0].parts.length).toBeGreaterThan(2);
    // the friend's figure wears what the friend's sheet wears: a wizard's wand, not the barbarian's hammer
    expect(seen.fighters[0].weapon?.pattern).toBe('weapons/birch_wand/weapon_{d}');
    expect(b.figures().fighters[0].weapon?.pattern).toBe('weapons/stonehead_hammer/weapon_{d}');
    expect(seen.props).toHaveLength(1);
    expect(b.figures().fighters[0].name).toBe('Ann');
    clearInterval(tick);
    expect(a.friends()).toBe(1);
    a.stop(); b.stop();
  }, 30000);

  it('a friend who changes character shows the new one\'s weapon and gear, as that sheet is built for its owner', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    let bobSheet = sheetOf('Bob', 'wizard', 7);
    const mk = (who: any, save: () => any) => { const r = new CourtyardRoom({ url: server!.url, token: who.token, code, wsFactory: wsf, direct: false, save }); r.viewless = true; return r; };
    const a = mk(ann, () => ({ sheet: sheetOf('Ann', 'barbarian', 7), chest: null as any })), b = mk(bob, () => ({ sheet: bobSheet, chest: null as any }));
    await a.start(); await b.start();
    const wa = walker(100, 300), wb = walker(-200, 350);
    const tick = setInterval(() => { a.sync(wa); b.sync(wb); }, 16);
    await until(() => a.figures().fighters.length === 1);
    expect(a.figures().fighters[0].weapon?.pattern).toBe('weapons/birch_wand/weapon_{d}');
    bobSheet = sheetOf('Bob', 'ranger', 7);
    await until(() => a.figures().fighters[0]?.weapon?.pattern === 'weapons/poacher_knives/weapon_{d}', 8000);
    // the same look as the sheet's own figure
    expect(a.figures().fighters[0].parts).toEqual(friendLook(bobSheet).parts);
    clearInterval(tick);
    a.stop(); b.stop();
  }, 30000);

  it('a party descent of a dungeon that is not the Crypt starts for both in the gate hall', async () => {
    server = await startServer();
    const { a, b } = await twoRooms(server);
    await a.start(); await b.start();
    const hall = walker(610, 740);
    const tick = setInterval(() => { a.sync(hall); b.sync(hall); }, 16);
    await until(() => a.friends() === 1 && b.friends() === 1, 8000);
    await new Promise((r) => setTimeout(r, 300));
    expect(a.descend(2, 1)).toBe(true);
    await until(() => !!a.room!.descent && !!b.room!.descent, 8000);
    expect(a.room!.descentKind).toBe('dungeon');
    expect(a.room!.descent.game.run.theme.id).toBe(b.room!.descent.game.run.theme.id);
    expect(String(a.room!.descent.game.run.theme.id)).not.toBe('crypt');
    // The party bars list the friend by name, and neither an empty seat nor anything that is no character.
    const d = a.room!.descent;
    const snap: any = new SnapshotBuilder({ player: d.side, look: lookOf }).build(d.game.sim);
    expect(snap.hud.party.map((p: any) => p.name)).toEqual(['Bob']);
    clearInterval(tick);
    a.stop(); b.stop();
  }, 30000);

  it('a Depth of the Deep reaches the server as a Deep (it asks the unlock the server holds)', async () => {
    server = await startServer();
    const { a, b } = await twoRooms(server);
    await a.start(); await b.start();
    const hall = walker(610, 740);
    const tick = setInterval(() => { a.sync(hall); b.sync(hall); }, 16);
    await until(() => a.friends() === 1 && b.friends() === 1, 8000);
    await new Promise((r) => setTimeout(r, 300));
    expect(a.descend(-1, 1)).toBe(true);
    await until(() => a.room!.refusals.length > 0, 8000);
    expect(a.room!.refusals[0]).toContain('Depth 1 of the Deep');
    clearInterval(tick);
    a.stop(); b.stop();
  }, 30000);

  it('two friends whose characters have opened the Deep descend a Depth together', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    // Level 30 and the Dragon's Roost cleared opens the Deep (DeepRules.unlocked); the character code carries the depth to the room.
    const deep = (name: string, arch: string) => { const s = sheetOf(name, arch, 30); s.record_clear('dragons_roost', 3); return s; };
    const mk = (who: any, sheet: any) => { const r = new CourtyardRoom({ url: server!.url, token: who.token, code, wsFactory: wsf, direct: false, save: () => ({ sheet, chest: null as any }) }); r.viewless = true; return r; };
    const a = mk(ann, deep('Ann', 'barbarian')), b = mk(bob, deep('Bob', 'wizard'));
    await a.start(); await b.start();
    const hall = walker(610, 740);
    const tick = setInterval(() => { a.sync(hall); b.sync(hall); }, 16);
    await until(() => a.friends() === 1 && b.friends() === 1, 8000);
    await new Promise((r) => setTimeout(r, 300));
    expect(a.descend(-1, 1)).toBe(true);
    await until(() => !!a.room!.descent || a.room!.refusals.length > 0 || b.room!.refusals.length > 0, 8000);
    expect([a.room!.refusals, b.room!.refusals]).toEqual([[], []]);
    await until(() => !!a.room!.descent && !!b.room!.descent, 8000);
    const run = a.room!.descent.game.run;
    expect(run.depth).toBe(1);
    expect(b.room!.descent.game.run.depth).toBe(1);
    expect(b.room!.descent.game.run.seed_value).toBe(run.seed_value);
    const d = a.room!.descent;
    const snap: any = new SnapshotBuilder({ player: d.side, look: lookOf }).build(d.game.sim);
    expect(snap.hud.party.map((p: any) => p.name)).toEqual(['Bob']);
    // the Deep's run has its Depth's monsters, and the other machine's game holds the same fighters
    expect(d.game.sim.fighters.length).toBeGreaterThan(2);
    expect(b.room!.descent.game.sim.fighters.length).toBe(d.game.sim.fighters.length);
    clearInterval(tick);
    a.stop(); b.stop();
  }, 30000);

  it('is silent and solo when nobody is signed in, the server is away or the account has no Kingdom', async () => {
    expect(CourtyardRoom.fromBrowser(() => ({ sheet: sheetOf('X'), chest: null as any }))).toBeNull();
    const dead = new CourtyardRoom({ url: 'ws://127.0.0.1:1', token: 'nope', wsFactory: wsf, retryMs: [], save: () => ({ sheet: sheetOf('X'), chest: null as any }) });
    expect(await dead.start()).toBe(false);
    expect(dead.problem).not.toBe('');
    const w = walker(0, 0);
    dead.sync(w);
    expect(dead.figures().fighters).toHaveLength(0);
    expect(dead.friends()).toBe(0);
    expect(dead.descend(0, 1)).toBe(false);
    dead.stop();
    server = await startServer();
    const { ann } = await twoFriends(server);
    // A fresh account with no Kingdom.
    const lone = new CourtyardRoom({ url: server.url, token: 'bad', wsFactory: wsf, retryMs: [], save: () => ({ sheet: sheetOf('X'), chest: null as any }) });
    expect(await lone.start()).toBe(false);
    void ann; lone.stop();
  }, 30000);
});
