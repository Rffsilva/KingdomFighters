// Golden traces: every scenario in test/scenarios must give, tick for tick, the hashes Godot gave (test/golden/<name>.json,
// written by tools/sim_trace.gd). A failure names the first tick that differs.
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { fileURLToPath } from 'node:url';
import { runScenario } from './run_scenario';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SCEN = path.resolve(HERE, '../scenarios');
const only = process.env.SCENARIO;

const haveData = fs.existsSync(path.resolve(HERE, '../../data/data/sim_config.tres.json'));

// Needs next/data (npm run data) and the Godot traces (test/golden/*.json, npm run sim:golden).
(haveData ? describe : describe.skip)('combat sim golden traces', () => {
  for (const file of fs.readdirSync(SCEN).filter((f) => f.endsWith('.json')).sort()) {
    const name = file.replace(/\.json$/, '');
    if (only && !name.includes(only)) continue;
    const goldenPath = path.join(HERE, name + '.json');
    const goldenPath2 = process.env.GOLDEN_DIR ? path.join(process.env.GOLDEN_DIR, name + '.json') : goldenPath;
    if (!fs.existsSync(goldenPath2)) continue;
    it(name, () => {
      const spec = JSON.parse(fs.readFileSync(path.join(SCEN, file), 'utf8'));
      const golden = JSON.parse(fs.readFileSync(goldenPath2, 'utf8'));
      const res = runScenario(spec);
      let first = -1;
      for (let t = 0; t < golden.hashes.length; t++) {
        if (res.hashes[t] !== golden.hashes[t]) { first = t; break; }
      }
      expect({ firstDifferingTick: first }).toEqual({ firstDifferingTick: -1 });
      expect(res.summary).toEqual(golden.summary);
    }, 120000);
  }
});
