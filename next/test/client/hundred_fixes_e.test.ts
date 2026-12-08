// The fixes of the last "100 fixes" bundle (E) that have logic to hold: the Online room gives up on a silent server, signing out stops the
// save sync, the throne ledger has a thousands separator, the Skill tree says why a node cannot be taken, the pad has labels for orders,
// the status line survives Hints off, the castle footer follows its page.
import { describe, expect, it } from 'vitest';
import { setup, haveData } from '../game/setup';
import { OnlineRoom } from '../../src/online/client';
import { ledgerLine } from '../../src/ui/views/keep';
import { skillBookData } from '../../src/ui/views/skills';
import { Game } from '../../src/ui/views/game';
import { Input } from '../../src/client/input';
import { stopVaultSync, vaultSync } from '../../src/online/vault_sync';
import * as fs from 'node:fs';

describe('Online room', () => {
  it('gives up when the server takes the socket but never welcomes, and closes it', async () => {
    let closed = 0;
    const ws: any = { readyState: 0, send() {}, close() { closed++; }, addEventListener() {} };
    const room = new OnlineRoom({ url: 'ws://127.0.0.1:1', wsFactory: (() => ws) as any, welcomeMs: 30, rules: {} as any }, {}, 0);
    await expect(room.enter('K', 't')).rejects.toThrow(/did not answer/);
    expect(closed).toBeGreaterThan(0);
  });
});

describe('sign out', () => {
  it('stopVaultSync is safe when nothing runs', () => { stopVaultSync(); expect(vaultSync()).toBeNull(); });
});

describe('throne ledger', () => {
  it('writes a gift with a thousands separator', () => {
    const e = new Map<string, any>([['kind', 'gift'], ['who', 'Ana'], ['amount', 12000]]);
    expect(ledgerLine({ get: (k: string) => e.get(k) })).toBe('Ana gave 12,000 gold.');
  });
});

describe('pad labels', () => {
  it('names the order, map and menu buttons on a pad', () => {
    const i: any = new (Input as any)({ addEventListener() {}, removeEventListener() {} });
    i.device = 'gamepad';
    expect(i.legend('order')).toBe('R3');
    expect(i.legend('map')).toBe('Back');
    expect(i.legend('menu')).toBe('Start');
  });
});

describe('source holds', () => {
  const read = (p: string) => fs.readFileSync(new URL('../../' + p, import.meta.url), 'utf8');
  it('the status line survives Hints off and the footer follows the castle page', () => {
    expect(read('src/client/renderer.ts')).toMatch(/hintIsStatus/);
    expect(read('src/ui/screens/kingdom.ts')).toMatch(/A_LABEL/);
    expect(read('src/modes/kingdom_mode.ts')).toMatch(/Go deeper: Depth/);
  });
});

(haveData ? describe : describe.skip)('Skill tree messages', () => {
  setup();
  it('says why a node cannot be taken', () => {
    const g: any = Game.fresh('barbarian', 'T');
    g.sheet.level = 30;
    for (const x of skillBookData(g).equipped()) g.sheet.skill_xp.set(x.ref.data_path(), 10000000);
    const b = skillBookData(g);
    const s = b.equipped()[0];
    const caps = s.tree.filter((n) => n.kind === 'capstone');
    expect(b.pick(s, caps[0].id)).toBe('');
    const full = b.equipped()[0].tree.find((n) => n.kind === 'plain' && n.rank >= n.ranks)!;
    expect(b.pick(b.equipped()[0], full.id)).toMatch(/already taken/);
    expect(b.pick(b.equipped()[0], caps[1].id)).toMatch(/one capstone/);
  });
});
