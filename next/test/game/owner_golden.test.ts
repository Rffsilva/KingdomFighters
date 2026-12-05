// The owner-decides netcode in TypeScript against Godot: tools/golden/trace_owner.gd's parties (2, 3 and 4 machines on a perfect and
// on a bad fake link, bots in the Crypt room) must show the same fighters, session counters and datagram counts every few ticks.
// Byte counts are not compared: the TypeScript wire is not Godot's binary (var_to_bytes is JSON, compress a copy).
import { describe, expect, it } from 'vitest';
import { OwnerSession } from '../../src/game/owner_session';
import { OwnerFakeNet } from '../../src/game/owner_fake_net';
import { OwnerScenario } from '../../src/game/owner_scenario';
import { loadGolden } from '../golden/load';
import { diff } from '../golden/compare';
import { haveData, setup } from './setup';

const golden = haveData ? loadGolden('owner') : null;
const STRIDE = 5;

function fighters(g: any): number[][] {
  return g.sim.fighters.map((f: any) => [f.pos.x, f.pos.y, f.health_milli, Number(f.status)]);
}

(haveData ? describe : describe.skip)('Owner netcode against Godot', () => {
  setup();
  for (const c of golden?.cases ?? []) {
    it(`${c.case.n} machines, delay ${c.case.delay}, jitter ${c.case.jitter}, loss ${c.case.loss}%`, () => {
      const n = c.case.n;
      const net = new OwnerFakeNet(n, c.case.seed, c.case.delay, c.case.jitter, c.case.loss);
      const sessions: any[] = [];
      for (let s = 0; s < n; s++) {
        const g = OwnerSession.make_game(OwnerScenario.run(n), OwnerScenario.presets(n), s);
        OwnerScenario.enter_room(g, n);
        sessions.push(new OwnerSession(g, s, n, net.endpoint(s)));
      }
      let frame = 0;
      for (let tick = 0; tick < c.case.ticks; tick++) {
        net.now = tick;
        for (let s = 0; s < n; s++) sessions[s].update(OwnerScenario.bot(sessions[s].game, s, n, tick));
        if (tick % STRIDE === 0) {
          const want = c.frames[frame++];
          const got = {
            machines: sessions.map((se: any, s: number) => ({ fighters: fighters(se.game), played: se.ticks_played,
              alive: OwnerScenario.living_monsters(se.game, n) })),
            net_datagrams: net.datagrams_sent.slice(), dropped: net.dropped,
          };
          const w = { machines: want.machines.map((m: any) => ({ fighters: m.fighters, played: m.played, alive: m.alive })), net_datagrams: want.net_datagrams, dropped: want.dropped };
          const d = diff(JSON.parse(JSON.stringify(got)), w, 'frame');
          if (d) { if (process.env.OWNER_DEBUG) console.log(JSON.stringify(got.machines.map((m: any, i: number) => m.fighters.map((f: any, j: number) => JSON.stringify(f) === JSON.stringify(w.machines[i].fighters[j]) ? null : [j, f, w.machines[i].fighters[j]]).filter(Boolean)))); expect.fail(`tick ${tick}: ${d}`); }
        }
      }
    }, 120000);
  }
});
