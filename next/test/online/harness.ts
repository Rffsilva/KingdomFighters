// A local Node game server (accounts + Kingdoms + the game's own realm and vault rules) and clients of it, for the online tests.
import { mkdtempSync, existsSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { WebSocket } from 'ws';
import { Gateway } from '../../server/src/gateway';
import { ServerState } from '../../server/src/serverState';
import { SaveStore } from '../../server/src/store';
import { DEFAULT_RULES } from '../../server/src/rules';
import { GameRealm } from '../../server/src/game/gameRealm';
import { createGameVaultCodec } from '../../src/game/vaultCodec';
import { OnlineAccount, OnlineRoom } from '../../src/online/client';
import { CharacterSheet } from '../../src/game/character_sheet';
import { haveData, setup, REPO, DATA_ROOT } from '../game/setup';
import * as G from '../../src/gd/runtime';

export { haveData };

export type Server = { url: string; gateway: Gateway; state: ServerState; stop: () => Promise<void> };

export async function startServer(): Promise<Server> {
  setup();
  const dir = mkdtempSync(join(tmpdir(), 'kf-online-'));
  const state = new ServerState(new SaveStore(dir), { ...DEFAULT_RULES, password_rounds: 20 });
  state.codec = createGameVaultCodec();
  state.realmEngine = new GameRealm(state.store, DATA_ROOT, (id) => String(state.accounts.accounts.get(id)?.name ?? ''), () => state.now(),
    (c, id) => state.kingdoms.roleOf(c, id), (id) => state.vault(id), (id, ch) => state.grant(id, ch));
  const gateway = new Gateway(state);
  const port = await gateway.listen(0, '127.0.0.1');
  const timer = setInterval(() => gateway.tick(), 1000 / 60);
  return { url: `ws://127.0.0.1:${port}`, gateway, state, stop: async () => { clearInterval(timer); await gateway.close(); } };
}

export const wsf = (u: string) => new WebSocket(u) as any;

export function account(server: Server): OnlineAccount {
  return new OnlineAccount({ url: server.url, wsFactory: wsf });
}

/** A level-`level` character of an archetype, as a vault slot would hold it. */
export function sheetOf(name: string, archetype = 'barbarian', level = 5): any {
  const s = new CharacterSheet();
  s.name = name;
  const a = G.res(`res://data/archetypes/${archetype}.tres`);
  s.start_as(a);
  s.start_fixed_kit(a);
  s.level = level;
  return s;
}

export async function until(pred: () => boolean, ms = 5000, step = 5): Promise<void> {
  const t0 = Date.now();
  while (!pred()) {
    if (Date.now() - t0 > ms) throw new Error('timeout');
    await new Promise((r) => setTimeout(r, step));
  }
}

/** Two members of a new Kingdom: the owner's account, a friend joined by invite, and the Kingdom's code. */
export async function twoFriends(server: Server) {
  const boot = server.state.ensureBootstrap();
  const ann = account(server);
  const reg: any = await ann.register(boot, 'ann@example.com', 'Ann', 'password1');
  if (!reg.ok) throw new Error('register ' + JSON.stringify(reg));
  const code = await ann.createKingdom('Home');
  const inv: any = await ann.makeInvite(code);
  const bob = account(server);
  const reg2: any = await bob.register(inv.token ?? inv.invite ?? inv.code, 'bob@example.com', 'Bob', 'password2');
  if (!reg2.ok) throw new Error('register2 ' + JSON.stringify(reg2));
  return { ann, bob, code };
}

export { OnlineRoom, REPO };
