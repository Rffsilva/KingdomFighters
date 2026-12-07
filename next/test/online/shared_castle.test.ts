// The shared castle (docs/design/shared-castle.md): what one member does shows in the other member's courtyard, through the Node server.
import { afterEach, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { haveData, startServer, twoFriends, wsf, type Server } from './harness';
import { SharedKingdom, TOKEN_KEY, CODE_KEY, reportDeed } from '../../src/modes/shared_kingdom';
import { castleSigns, signNear, deedText } from '../../src/modes/castle_signs';
import { signViews } from '../../src/client/signs_view';
import { signKey } from '../../src/client/sign_art';
import * as session from '../../src/online/session';
import { KingdomState } from '../../src/sim/kingdom_state';
import { AccountChest } from '../../src/sim/account_chest';
import { TradeDeskLocal } from '../../src/modes/work';
import { newSheet } from '../../src/client/local_save';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });
const layout = () => G.res('res://data/kingdom/courtyard.tres');
const now = () => Math.floor(Date.now() / 1000);

(haveData ? describe : describe.skip)('the shared castle', () => {
  it('reads the same browser keys as the Online menu', () => {
    expect(TOKEN_KEY).toBe(session.TOKEN_KEY);
    expect(CODE_KEY).toBe(session.KINGDOM_KEY);
  });

  it('shows what a friend did: the store fills, the friend stands at the yard, the trophy carries the name', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const feed = (who: any) => new SharedKingdom({ url: server!.url, token: who.token, code, wsFactory: wsf, pollMs: 0 });
    const annFeed = feed(ann), bobFeed = feed(bob);
    expect(await annFeed.start()).toBe(true);
    expect(await bobFeed.start()).toBe(true);
    expect(bobFeed.name).toBe('Home');
    // Before anything: Bob's castle shows no store, no trophy, nobody at work.
    let seen = castleSigns(bobFeed.realm, layout(), now(), bobFeed.member);
    expect(seen.signs.some((s) => s.line.includes('worked here'))).toBe(false); // a new Kingdom's starting goods are nobody's work
    expect(seen.signs.filter((s) => s.kind === 'trophy')).toHaveLength(0);
    expect(seen.workers).toHaveLength(0);
    // Ann works the woodyard and beats a boss.
    expect(await annFeed.work('work_lumber', 20, 10)).toBe(true);
    expect(await annFeed.deed('boss', 'Grubnash the Fat')).toBe(true);
    expect(await annFeed.deed('nonsense', 'x')).toBe(false);
    // Bob reads the Kingdom again: the timber stack is there, Ann stands at the woodyard, her trophy is on the square.
    expect(await bobFeed.poll()).toBe(true);
    seen = castleSigns(bobFeed.realm, layout(), now(), bobFeed.member);
    const stack = seen.signs.find((s) => s.id === 'pile_timber')!;
    expect(stack.step).toBeGreaterThan(0);
    expect(stack.line).toContain('Ann worked here');
    expect(seen.workers.map((w) => [w.name, w.yard])).toEqual([['Ann', 'work_lumber']]);
    const trophy = seen.signs.find((s) => s.kind === 'trophy')!;
    expect([trophy.label, trophy.by]).toEqual(['Grubnash the Fat', 'Ann']);
    expect(seen.board.map((l) => l.text)).toEqual(expect.arrayContaining(['Ann beat Grubnash the Fat', 'Ann worked at the woodyard']));
    expect(seen.week.find((r) => r.name === 'Ann')).toBeDefined();
    // Ann does not see herself as a friend at work.
    expect(castleSigns(annFeed.realm, layout(), now(), annFeed.member).workers).toHaveLength(0);
    // The views: a prop per sign, a figure and a name plate per worker; the same state gives the same key (nothing is redrawn).
    const v = signViews(seen, null);
    expect(v.props).toHaveLength(seen.signs.length + 1);
    expect(v.figures).toHaveLength(1);
    expect(v.props.some((p) => p.texture === signKey(trophy))).toBe(true);
    expect(castleSigns(bobFeed.realm, layout(), now(), bobFeed.member).key).toBe(seen.key);
    // Standing by the stack, its line is the hint.
    expect(signNear(seen.signs, { x: stack.x + 10, y: stack.y + 10 })!.id).toBe('pile_timber');
    expect(signNear(seen.signs, { x: 5000, y: 5000 })).toBeNull();
  });

  it('a feed with a bad token or no Kingdom says why', async () => {
    server = await startServer();
    const bad = new SharedKingdom({ url: server.url, token: 'nope', wsFactory: wsf, pollMs: 0 });
    expect(await bad.start()).toBe(false);
    expect(bad.problem).toBe('signed_out');
    expect(bad.realm).toBeNull();
  });
});

(haveData ? describe : describe.skip)('the Kingdom\'s deeds and the castle\'s signs on the device', () => {
  it('keeps one line per deed, the newest name, a count, and a cap', async () => {
    server = await startServer(); // loads the data
    const k = new KingdomState(), cfg = G.res('res://data/kingdom/kingdom_config.tres');
    expect(k.note_deed('Ana', 'boss', 'Horned Maw', 100)).toBe(true);
    expect(k.note_deed('Rui', 'boss', 'Horned Maw', 200)).toBe(true);
    expect(k.note_deed('Rui', 'dance', 'Horned Maw', 200)).toBe(false);
    expect(k.note_deed('', 'boss', 'Horned Maw', 200)).toBe(false);
    expect(k.note_deed('Rui', 'boss', '  ', 200)).toBe(false);
    expect(G.toPlain(k.deeds)).toEqual([{ who: 'Rui', kind: 'boss', what: 'Horned Maw', at: 200, times: 2 }]);
    for (let i = 0; i < cfg.deed_lines + 5; i++) k.note_deed('Ana', 'deep', `Depth ${i}`, 300 + i);
    expect(k.deeds.length).toBe(cfg.deed_lines);
    // Saved and read back; an old save has none.
    const back = KingdomState.from_dict(k.to_dict());
    expect(G.toPlain(back.deeds)).toEqual(G.toPlain(k.deeds));
    expect(new KingdomState().to_dict().$has('deeds')).toBe(false);
    expect(deedText({ who: 'Ana', kind: 'land', what: 'scrapmoor farmland' })).toBe('Ana took Scrapmoor farmland');
  });

  it('an empty Kingdom shows only its standards and the board; working a yard and a deed add signs', async () => {
    server = await startServer();
    const chest = new AccountChest(), save = { sheet: newSheet('barbarian', 5, 'Hilda'), chest };
    let seen = castleSigns(chest.realm, layout(), now(), 'me');
    expect(seen.signs.filter((s) => !/^pile_/.test(s.id)).map((s) => s.kind).sort()).toEqual(['board', 'standard', 'standard']);
    const desk = new TradeDeskLocal(chest);
    const told: [string, number, number][] = [];
    desk.onFlush = (y, s, c) => told.push([y, s, c]);
    for (let i = 0; i < 30; i++) desk.stroke('work_quarry', i % 2 === 0);
    desk.flush();
    expect(told).toEqual([['work_quarry', 30, 15]]);
    reportDeed(save, 'god', "Gor'Thak", null, now());
    seen = castleSigns(chest.realm, layout(), now(), 'me');
    expect(seen.signs.find((s) => s.id === 'pile_stone')!.line).toContain('stone');
    expect(seen.signs.find((s) => s.kind === 'trophy')).toMatchObject({ shape: 'mark', by: 'Hilda', label: "Gor'Thak" });
    expect(seen.workers).toHaveLength(0); // the player's own figure is the player
  });
});
