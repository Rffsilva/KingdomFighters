// Bug batch 6, round 2, bundle E: rules measured in the generated sim (one `it` per fix or group).
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as G from '../../src/gd/runtime';
import { CombatSim } from '../../src/sim/combat_sim';
import { SimInput } from '../../src/sim/sim_input';
import { DungeonRunner } from '../../src/sim/dungeon_runner';
import { SkillUpgrades } from '../../src/game/skill_upgrades';
import { FighterLoadout } from '../../src/game/fighter_loadout';
import { haveData, REPO, setup } from './setup';

/** A level 30 preset of `arch` with `skill` in its first slot and goblin grunts at `spots` (px). */
function arena(arch: string, skill: any, spots: number[][], isSuper = false): any {
  const files = fs.readdirSync(REPO + '/data/presets').filter((f) => f.startsWith(arch + '_') && f.endsWith('.tres'));
  const preset = G.res('res://data/presets/' + files[0]).$duplicate();
  const me = G.res('res://data/fighters/player.tres').$duplicate();
  FighterLoadout.dress(me, preset);
  for (const st of ['level', 'strength', 'dexterity', 'intelligence', 'spirit']) if (st in preset) me[st] = preset[st];
  me.level = 30;
  me.max_health = 40000;
  me.team = 1;
  me.health_regen = false;
  if (isSuper) me.supers = [skill];
  else me.specials = [skill, null];
  const sim = new CombatSim(G.res('res://data/sim_config.tres'), 7);
  sim.add_fighter(me, new G.V2i(0, 0), 4);
  sim.scripted_monsters = true;
  for (const s of spots) {
    const st = DungeonRunner.soldier_stats(G.res('res://data/races/goblin.tres'), 'grunt', 30);
    st.max_health = 90000;
    const k = sim.add_fighter(st, new G.V2i(s[0], s[1]), 0);
    sim.fighters[k].dormant = false;
  }
  return sim;
}

function cast(sim: any, ticks: number, track?: (sim: any) => void): void {
  for (let t = 0; t < ticks; t++) {
    const p = new SimInput();
    p.aim_dir = 2;
    if (t === 5) p.special_1 = true;
    sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000;
    sim.step([p, ...sim.fighters.slice(1).map(() => new SimInput())]);
    track?.(sim);
  }
}

(haveData ? describe : describe.skip)('bug batch 6 (round 2), bundle E: rules', () => {
  it('a replica\'s guard is not turned into a Unique swing by the tap rule', () => {
    setup();
    const run = (replica: boolean): number => {
      const p = G.res('res://data/fighters/player.tres').$duplicate();
      p.weapon = G.res('res://data/weapons/war_hammer/war_hammer.tres');
      p.replica = replica;
      const sim = new CombatSim(G.res('res://data/sim_config.tres'), 1);
      sim.add_fighter(p, new G.V2i(0, 0), 0);
      sim.add_fighter(G.res('res://data/fighters/dummy.tres').$duplicate(), new G.V2i(200, 0), 4);
      let unique = 0;
      for (let k = 0; k < 30; k++) {
        const a = new SimInput();
        a.unique = k === 0;
        a.defense_held = k === 0;
        sim.step([a, new SimInput()]);
        const f = sim.fighters[0];
        if (f.status === 1 && f.action === p.weapon.unique_action()) unique++;
      }
      return unique;
    };
    expect(run(false), 'the owner\'s own tap is the Unique').toBeGreaterThan(0);
    expect(run(true), 'a replica\'s guard stays a guard').toBe(0);
  });

  it('a boss is not shoved by a fighter walking into it', () => {
    setup();
    const sim = arena('barbarian', G.res('res://data/specials/shove_of_faith.tres'), []);
    const st = DungeonRunner.soldier_stats(G.res('res://data/races/goblin.tres'), 'goblin_warlord', 30);
    const k = sim.add_fighter(st, new G.V2i(0, 120), 0);
    sim.fighters[k].dormant = false;
    const at = [sim.fighters[k].pos.x, sim.fighters[k].pos.y];
    for (let t = 0; t < 120; t++) {
      const p = new SimInput();
      p.move_dir = 2;
      sim.step([p, new SimInput()]);
    }
    expect([sim.fighters[k].pos.x, sim.fighters[k].pos.y]).toEqual(at);
  });

  it('the Black Hole keeps what it drags in the hole instead of pulling it to the caster', () => {
    setup();
    const sim = arena('wizard', G.res('res://data/specials/black_hole.tres'), [[0, 270]]);
    let nearest = 1e9;
    cast(sim, 340, (s) => (nearest = Math.min(nearest, s.fighters[1].pos.y / 100)));
    expect(nearest).toBeGreaterThanOrEqual(200);
  });

  it('Shove of Faith throws the enemy back, and its capstone pulls it in', () => {
    setup();
    const where = (nodes: string[]): number => {
      const skill = nodes.length ? SkillUpgrades.bake(G.res('res://data/specials/shove_of_faith.tres'), nodes) : G.res('res://data/specials/shove_of_faith.tres');
      const sim = arena('cleric', skill, [[0, 45]]);
      cast(sim, 120);
      return sim.fighters[1].pos.y / 100;
    };
    for (const n of ['wings_of_mercy', 'avatar_of_dawn', 'spear_lunge_beast', 'primal_roar', 'backflip_shot', 'rolling_volley']) {
      const a = G.res(`res://data/specials/${n}.tres`);
      expect(a.shoves && a.push_distance > 0, n).toBe(true);
    }
    expect(where([])).toBeGreaterThan(100);
    expect(where(['come_to_the_light'])).toBeLessThan(40);
  });

  it('a rank of "+10% damage" on a Skill that hits for 1 adds at least 1; the Bell Vault\'s "mends more" node reaches the bell', () => {
    setup();
    for (const [path, node] of [['consecrate', 'power'], ['gravity_well', 'heavy']]) {
      const base = G.res(`res://data/specials/${path}.tres`);
      expect(SkillUpgrades.bake(base, [node]).damage).toBeGreaterThan(base.damage);
    }
    const vault = G.res('res://data/specials/scythe_vault.tres');
    const up = SkillUpgrades.bake(vault, ['loud']);
    expect(up.after_zone.projectile.heal_pulse).toBeGreaterThan(vault.after_zone.projectile.heal_pulse);
  });

  it('words: no dodge charges in the Glossary, no Ultimates in an attribute, Agility in the class cards', () => {
    setup();
    const glossary = fs.readFileSync(REPO + '/next/src/ui/data/glossary.json', 'utf8');
    expect(glossary).not.toMatch(/costs its charge|spends one of your Stamina|of the charges/);
    const gd = fs.readFileSync(REPO + '/scripts/game/glossary.gd', 'utf8');
    expect(gd).not.toMatch(/costs its charge|spends one of your Stamina|\[b\]dodge refill\[\/b\]|of the charges/);
    const table = G.res('res://data/attributes/attribute_table.tres');
    for (const a of table.attributes) expect(a.description, a.id).not.toContain('Ultimate');
    for (const f of ['archetypes/ranger', 'archetypes/monk', 'archetypes/assassin', 'archetypes/gladiator', 'specials/viper_knife', 'specials/death_lotus', 'specials/knifepoint_rush']) {
      expect(G.res(`res://data/${f}.tres`).description, f).not.toContain('Dexterity');
    }
  });
});
