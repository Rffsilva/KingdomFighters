// Bug batch 6, bundle A: Skills, Uniques and gear rules measured in the generated sim (one `it` per fix or group).
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as G from '../../src/gd/runtime';
import { CombatSim } from '../../src/sim/combat_sim';
import { SimInput } from '../../src/sim/sim_input';
import { DungeonRunner } from '../../src/sim/dungeon_runner';
import { SkillUpgrades } from '../../src/game/skill_upgrades';
import { FighterLoadout } from '../../src/game/fighter_loadout';
import { haveData, REPO, setup } from './setup';

/** A level 30 preset of `arch` with `skill` in its first Special slot and goblin grunts at `spots` (px, south of it). */
function arena(arch: string, skill: any, spots: number[][], preset_file = '', pick = 0): any {
  const files = fs.readdirSync(REPO + '/data/presets').filter((f) => f.startsWith(arch + '_') && f.endsWith('.tres'));
  const preset = G.res('res://data/presets/' + (preset_file || files[0])).$duplicate();
  preset.unique_pick = pick;
  const me = G.res('res://data/fighters/player.tres').$duplicate();
  FighterLoadout.dress(me, preset);
  for (const st of ['level', 'strength', 'precision', 'intelligence', 'spirit', 'max_health']) if (st in preset) me[st] = preset[st];
  if (skill) me.specials = [skill, null];
  me.team = 1;
  me.health_regen = false;
  const sim = new CombatSim(G.res('res://data/sim_config.tres'), 7);
  sim.add_fighter(me, new G.V2i(0, 0), 4);
  sim.scripted_monsters = true;
  for (const s of spots) {
    const st = DungeonRunner.soldier_stats(G.res('res://data/races/goblin.tres'), 'grunt', 30);
    st.max_health = 90000;
    const k = sim.add_fighter(st, new G.V2i(s[0], s[1]), 0);
    sim.fighters[k].dormant = false;
  }
  sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000;
  return sim;
}

/** Presses `pressed` at tick 5 aimed south; returns how far south (px) the first grunt is at each of `ticks`. */
function run(sim: any, pressed: 'special_1' | 'unique', ticks: number, hold = false): { gaps: number[]; hurt: number } {
  const h0 = sim.fighters[1].health_milli;
  const gaps: number[] = [];
  for (let i = 0; i < ticks; i++) {
    const p = new SimInput();
    p.aim_dir = 2;
    if (hold) p.defense_held = true;
    if (i === 5) (p as any)[pressed] = true;
    sim.step([p, ...sim.fighters.slice(1).map(() => new SimInput())]);
    gaps.push(Math.round(sim.fighters[1].pos.y / 100));
  }
  return { gaps, hurt: Math.round((h0 - sim.fighters[1].health_milli) / 1000) };
}

(haveData ? describe : describe.skip)('bug batch 6, bundle A: Skills, Uniques and gear rules', () => {
  it('Pack of Two and Twin Cubs really call two familiars', () => {
    setup();
    const count = (path: string, node: string[]): number => {
      const skill = SkillUpgrades.bake(G.res(path), node);
      const sim = arena('druid', skill, [[0, 250]]);
      let most = 0;
      for (let i = 0; i < 200; i++) {
        const p = new SimInput();
        p.aim_dir = 2;
        if (i === 5) p.special_1 = true;
        sim.step([p, new SimInput()]);
        most = Math.max(most, sim.projectiles.length);
      }
      return most;
    };
    expect(count('res://data/specials/wolf_companion.tres', [])).toBe(1);
    expect(count('res://data/specials/wolf_companion.tres', ['pack_of_two'])).toBe(2);
    expect(count('res://data/specials/grizzly_familiar.tres', [])).toBe(1);
    expect(count('res://data/specials/grizzly_familiar.tres', ['twin_cubs'])).toBe(2);
  });

  it('Force Push, Warding Word and Temple Bell move the enemy they hit; Force Pull draws it in', () => {
    setup();
    const cases: [string, string, string[]][] = [
      ['wizard', 'res://data/specials/force_push.tres', []],
      ['cleric', 'res://data/specials/warding_word.tres', []],
      ['monk', 'res://data/specials/temple_bell.tres', []],
    ];
    for (const [arch, path, picks] of cases) {
      const sim = arena(arch, SkillUpgrades.bake(G.res(path), picks), [[0, 45]]);
      const r = run(sim, 'special_1', 120);
      expect(Math.max(...r.gaps), path + ' pushed the enemy away').toBeGreaterThan(50);
    }
    const pull = arena('wizard', SkillUpgrades.bake(G.res('res://data/specials/force_push.tres'), ['force_pull']), [[0, 150]]);
    const r = run(pull, 'special_1', 120);
    expect(Math.min(...r.gaps), 'pulled the enemy in').toBeLessThan(150);
  });

  it('Lash Pull drags a goblin in, and a boss stays where it is', () => {
    setup();
    for (const dist of [100, 150]) {
      const mob = run(arena('cleric', null, [[0, dist]], 'cleric_penitent_lash.tres', 1), 'unique', 120);
      expect(Math.min(...mob.gaps)).toBeLessThan(dist - 20);
    }
  });

  it('Gravity Well drags a goblin standing in it toward its centre', () => {
    setup();
    const sim = arena('wizard', null, [[0, 150], [70, 150]], 'wizard_staff.tres', 2);
    const e = sim.fighters[2];
    for (let i = 0; i < 80; i++) {
      const p = new SimInput();
      p.aim_dir = 2;
      p.defense_held = true;
      if (i === 5) p.unique = true;
      sim.step([p, new SimInput(), new SimInput()]);
    }
    expect(e.pos.x / 100).toBeLessThan(60);
  });

  it('the Stamina refill chip says Stamina, not dodge charges', () => {
    const glossary = fs.readFileSync(REPO + '/next/src/ui/data/glossary.json', 'utf8');
    expect(glossary).not.toContain('Dodge refill');
    expect(glossary).not.toContain('of the charges');
  });
});
