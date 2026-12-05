// Debug helper: writes the canonical state text of one tick of a scenario (compare with tools/sim_trace.gd's full_tick).
//   npx vite-node test/golden/dump_tick.ts -- <scenario.json> <tick> <out.txt>
import * as fs from 'node:fs';
import { runScenario } from './run_scenario';

const [scn, tick, out] = [process.env.SCN!, process.env.TICK!, process.env.OUT!];
const spec = JSON.parse(fs.readFileSync(scn, 'utf8'));
const r = runScenario({ ...spec, ticks: Number(tick) + 1 }, [Number(tick)]);
fs.writeFileSync(out, r.texts!.get(Number(tick))!);
