// Bug batch 5, bundle A: Skills and gear rules measured in the generated sim (one `it` per fix or group).
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as G from '../../src/gd/runtime';
import { CombatSim } from '../../src/sim/combat_sim';
import { SimInput } from '../../src/sim/sim_input';
import { SkillUpgrades } from '../../src/game/skill_upgrades';
import { FighterLoadout } from '../../src/game/fighter_loadout';
import { haveData, REPO, setup } from './setup';

const DUMMY_HEALTH = 1000000;

/** A level 30 preset of `arch` with `skill` in its first slot (or its Super) and the dummies at `spots` (px, south of it). */
function arena(arch: string, kind: 'special' | 'super', skill: any, spots: number[][]): any {
  const files = fs.readdirSync(REPO + '/data/presets').filter((f) => f.startsWith(arch + '_') && f.endsWith('.tres'));
  const preset = G.res('res://data/presets/' + files[0]);
  const me = G.res('res://data/fighters/player.tres').$duplicate();
  FighterLoadout.dress(me, preset);
  for (const st of ['level', 'strength', 'precision', 'intelligence', 'spirit', 'max_health']) if (st in preset) me[st] = preset[st];
  if (kind === 'super') {
    me.specials = [null, null];
    me.supers = [skill];
  } else {
    me.specials = [skill, null];
    me.supers = [];
  }
  me.team = 1;
  me.health_regen = false;
  const sim = new CombatSim(G.res('res://data/sim_config.tres'), 1);
  sim.add_fighter(me, new G.V2i(0, 0), 2);
  for (const s of spots) {
    const d = G.res('res://data/fighters/dummy.tres').$duplicate();
    d.team = 2;
    d.health_regen = false;
    d.ai_attack_interval = 0;
    d.max_health = DUMMY_HEALTH;
    sim.add_fighter(d, new G.V2i(s[0], s[1]), 4);
  }
  const c = sim.fighters[0];
  c.super_milli = sim.super_max_milli(c);
  c.mana_milli = c.max_mana() * 1000;
  return sim;
}

/** Casts the Skill at tick 5 aimed south and runs `ticks`; returns the damage each dummy took (in whole points). */
function cast(sim: any, kind: 'special' | 'super', ticks = 300): number[] {
  const before = sim.fighters.map((f: any) => f.health_milli);
  for (let i = 0; i < ticks; i++) {
    const p = new SimInput();
    if (i === 5) {
      p.move_dir = 2;
      if (kind === 'super') p.super_move = true;
      else p.special_1 = true;
    }
    sim.step([p, ...sim.fighters.slice(1).map(() => new SimInput())]);
  }
  return sim.fighters.slice(1).map((f: any, i: number) => Math.round((before[i + 1] - f.health_milli) / 1000));
}

(haveData ? describe : describe.skip)('bug batch 5, bundle A: Skills and gear rules', () => {
  it('Assassinate, Final Contract and Bell Vault hit the enemy in front of them, near or far (the blade used to swing after the dash, past the enemy)', () => {
    setup();
    const cases: [string, 'special' | 'super', string][] = [
      ['assassin', 'special', 'res://data/specials/assassinate.tres'],
      ['assassin', 'super', 'res://data/supers/final_contract.tres'],
      ['monk', 'special', 'res://data/specials/scythe_vault.tres'],
    ];
    for (const [arch, kind, path] of cases) {
      for (const dist of [40, 100, 160]) {
        const hurt = cast(arena(arch, kind, G.res(path), [[0, dist]]), kind, 120)[0];
        expect(hurt, `${path} at ${dist} px`).toBeGreaterThan(0);
      }
    }
  });

  it("Migration's herd runs again from where it set off, so the enemies on its path are hit again", () => {
    setup();
    const stampede = G.res('res://data/supers/stampede.tres');
    const spots = [[0, 60], [0, 150], [0, 250], [0, 400]];
    const plain = cast(arena('druid', 'super', SkillUpgrades.bake(stampede, []), spots), 'super', 400).reduce((a, b) => a + b, 0);
    const migrated = cast(arena('druid', 'super', SkillUpgrades.bake(stampede, ['migration']), spots), 'super', 400).reduce((a, b) => a + b, 0);
    expect(plain).toBeGreaterThan(0);
    expect(migrated).toBeGreaterThan(plain * 1.3);
  });

  it('no Special promises cheaper Skills when its buff makes none cheaper', () => {
    setup();
    const bad: string[] = [];
    for (const dir of ['specials', 'supers']) {
      for (const f of fs.readdirSync(`${REPO}/data/${dir}`).filter((n) => n.endsWith('.tres'))) {
        const a = G.res(`res://data/${dir}/${f}`);
        if (!a || a.description === undefined || !/cheaper/i.test(a.description)) continue;
        const cuts = [a.self_buff, a.contact_buff].some((b: any) => b && b.cooldown_cut_percent > 0);
        if (!cuts) bad.push(a.id);
      }
    }
    expect(bad).toEqual([]);
  });

  it('Skill cards do not promise hit counts the sim does not land (Thousand Needles, Prism Lance, Hunter\'s Verdict pass through a normal enemy in two or three hits)', () => {
    setup();
    expect(G.res('res://data/specials/thousand_needles.tres').description).not.toMatch(/eight times/);
    expect(G.res('res://data/specials/prism_lance.tres').description).not.toMatch(/four times/);
    expect(G.res('res://data/supers/hunters_verdict.tres').description).not.toMatch(/^Five/);
    const hitTicks = (arch: string, kind: 'special' | 'super', path: string): number => {
      const sim = arena(arch, kind, G.res(path), [[0, 120]]);
      let last = sim.fighters[1].health_milli;
      const ticks = new Set<number>();
      for (let i = 0; i < 200; i++) {
        const p = new SimInput();
        if (i === 5) {
          p.move_dir = 2;
          if (kind === 'super') p.super_move = true;
          else p.special_1 = true;
        }
        sim.step([p, new SimInput()]);
        if (sim.fighters[1].health_milli < last) ticks.add(i);
        last = sim.fighters[1].health_milli;
      }
      return ticks.size;
    };
    expect(hitTicks('ranger', 'special', 'res://data/specials/thousand_needles.tres')).toBeLessThan(8);
    expect(hitTicks('wizard', 'special', 'res://data/specials/prism_lance.tres')).toBeLessThan(4);
  });

  it('Long Trail lengthens the trail Lightwing Dash lays (the node used to change nothing)', () => {
    setup();
    const dash = G.res('res://data/specials/lightwing_dash.tres');
    const plain = SkillUpgrades.bake(dash, ['range']);
    const longer = SkillUpgrades.bake(dash, ['range', 'last']);
    expect(longer.trail_action.projectile.lifetime).toBeGreaterThan(plain.trail_action.projectile.lifetime);
    const longest = SkillUpgrades.bake(dash, ['range', 'last', 'last']);
    expect(longest.trail_action.projectile.lifetime).toBeGreaterThan(longer.trail_action.projectile.lifetime);
  });

  it('armor attributes of a piece worn short of its requirement give nothing, like the rest of what armor gives', () => {
    setup();
    const table = G.res('res://data/attributes/attribute_table.tres');
    const kind = table.attributes.findIndex((x: any) => x.id === 'vitality');
    expect(kind).toBeGreaterThanOrEqual(0);
    const code = table.code(kind, 2);
    const piece = G.res('res://data/armor/starweaver/starweaver_chest.tres').$duplicate();
    piece.attributes = [code];
    piece.rarity = 1;
    const stats = G.res('res://data/fighters/player.tres').$duplicate();
    stats.chest = piece;
    stats.intelligence = 0;
    stats.spirit = 0;
    const effect = table.effect_of(code);
    expect(stats.meets_requirement(piece)).toBe(false);
    expect(stats.armor_attribute(effect)).toBe(0);
    stats.intelligence = 999;
    stats.spirit = 999;
    expect(stats.meets_requirement(piece)).toBe(true);
    expect(stats.armor_attribute(effect)).toBe(table.value_of(code));
  });
});
