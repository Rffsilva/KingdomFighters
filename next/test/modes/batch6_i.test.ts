// Bug batch 6, round 3, bundle I (the leftovers): Skill experience by play and the fixes of next/BATCH6_I.md that vitest can hold.
import { afterEach, describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import { haveData, setup } from '../game/setup';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { WorldMode } from '../../src/modes/world_mode';
import { DungeonScene } from '../../src/modes/dungeon';
import { SimInput } from '../../src/sim/sim_input';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { WorldRun } from '../../src/game/world_run';
import { QuestBook } from '../../src/game/quest_book';
import { newTally, payTally } from '../../src/modes/skill_xp';
import { DungeonRun } from '../../src/game/dungeon_run';
import * as G from '../../src/gd/runtime';

const memory = () => { const m: Record<string, string> = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; };
const src = (p: string): string => fs.readFileSync(new URL('../../../' + p, import.meta.url), 'utf8');
const skillXp = (sheet: any): number => [...sheet.skill_xp.keys()].reduce((n: number, k: any) => n + Number(sheet.skill_xp.get(k)), 0);
afterEach(() => { delete (globalThis as any).document; });

(haveData ? describe : describe.skip)('batch 6 I: Skill experience by play', () => {
  it('a Survivor run gives its Skills experience and counts Skill quests (a quarter of the counters), saved with the run', () => {
    setup(); memory();
    const save = { sheet: newSheet('wizard', 12), chest: new AccountChest() };
    expect(skillXp(save.sheet)).toBe(0);
    const m = new SurvivorMode({ save, seed: 3 });
    m.restart();
    for (let i = 0; i < 3600; i++) m.step(new SimInput());
    expect(Number(m.tally.quest_counts.get('kills') ?? 0) + Number(m.tally.run_counts.get('kills') ?? 0)).toBeGreaterThan(0);
    m.leave();
    expect(skillXp(save.sheet)).toBeGreaterThan(0);
    // The share: a Survivor run adds a quarter of what it counted.
    const kills = Number(m.tally.run_counts.get('kills') ?? 0);
    expect(Number(save.sheet.quest_flags.$get('skillq:kills', 0))).toBe(Math.trunc(kills * 25 / 100));
    expect(Number(save.sheet.quest_flags.$get('skillq:specials_cast', 0))).toBeGreaterThanOrEqual(0);
  });

  it('a dungeon floor feeds the tally on every tick the sim runs, and counts the cleared floor', () => {
    setup(); memory();
    const sheet = newSheet('wizard', 12);
    const t = DungeonRun.THEMES[0];
    const run = new DungeonRun(t, t.level_of_floor(1), 12, [], 0);
    const cat = G.res('res://data/training_catalog.tres');
    const sc = new DungeonScene(run, sheet.to_preset(cat.presets, G.res('res://data/fighters/player.tres')));
    for (let i = 0; i < 120; i++) sc.step(new SimInput());
    expect(sc.tally.enabled).toBe(true);
    sc.tally.floor_cleared();
    const paid = payTally(sc.tally, sheet);
    expect(paid.changed).toBe(true);
    expect(Number(sheet.quest_flags.$get('skillq:floors', 0))).toBe(1);
  });

  it('payTally says the Skill levels it gave and the Skills it taught, once', () => {
    setup(); memory();
    const sheet = newSheet('wizard', 12);
    const tally = newTally();
    const path = [...sheet.specials].map((s: any) => s.data_path())[0];
    tally.xp_counts.set(path, 1200);
    const paid = payTally(tally, sheet);
    expect(paid.lines.some((l) => / is level 2$/.test(l))).toBe(true);
    expect(payTally(tally, sheet).lines).toEqual([]);
  });
});

(haveData ? describe : describe.skip)('batch 6 I: a field boss is remembered', () => {
  it('the field boss that falls is kept on the character, pays Renown and counts for the quests "A field boss" and "Boss hunter"', () => {
    setup(); memory();
    const save = { sheet: newSheet('barbarian', 30), chest: new AccountChest() };
    const m: any = new WorldMode({ save, region: 'scrapmoor', seed: 3 });
    m.restart();
    expect(WorldRun.bosses_beaten(save.sheet)).toBe(0);
    m.bossBeaten('snaggle');
    expect(WorldRun.bosses_beaten(save.sheet)).toBe(1);
    expect(Number(save.sheet.renown_owed)).toBeGreaterThan(0);
    const ctx = { chest: save.chest, tutorial: new G.GDDict(), tour: new G.V2i(0, 0) };
    expect(Number(QuestBook.value(save.sheet, { goal: 'world_bosses', key: '', target: 1 }, ctx))).toBe(1);
  });
});

(haveData ? describe : describe.skip)('batch 6 I: every god that falls is kept under the id the quests read', () => {
  it('a god\'s camp names its boss as the quests and titles expect, or the fall is kept by the god\'s own id', () => {
    setup(); memory();
    for (const land of ['hoard_arena', 'hollow_arena', 'ember_arena', 'warcamp_arena', 'sky_roost', 'ulgrim_arena']) {
      const save = { sheet: newSheet('barbarian', 30), chest: new AccountChest() };
      const m: any = new WorldMode({ save, region: land, seed: 3 });
      m.restart();
      const camp = m.map.camps.find((c: any) => c.$has('god'));
      m.bossBeaten(String(camp.get('boss')));
      expect(WorldRun.gods_beaten(save.sheet), land).toBe(1);
    }
  });
});

describe('batch 6 I: words and doors', () => {
  it('the Floor cleared card opens on its first button and the creator\'s Back goes to the first-fighter page', () => {
    const km = src('next/src/modes/kingdom_mode.ts');
    expect(km).toContain('focus: "[data-go]"');
    expect(src('next/src/hub_main.ts')).toContain('"creator" ? "play" : ""');
  });
  it('the quest note is made of text nodes, never innerHTML', () => {
    const k = src('next/src/client/kingdom_main.ts');
    expect(k).not.toContain('note.innerHTML');
  });
  it('the Glossary and the purposes name no retired rule (Perfect Blocks, parries, hitstun, side lanes)', () => {
    const g = src('scripts/game/glossary.gd');
    expect(g).not.toMatch(/Perfect Blocks for|deeds\[\/b\] teach more: Perfect|Skills, parries|sworn fighters lead the two side lanes/);
    expect(src('data/skill_purposes.json')).not.toMatch(/hitstun/);
  });
  it('no Skill card says it knocks, pushes or throws foes back when the Skill has no shove', () => {
    const cut: Record<string, string[]> = {
      specials: ['dragon_punch', 'ground_slam', 'lumen_shard', 'miracle', 'second_wind', 'shatter', 'somersault_kick', 'stone_fling', 'thunderclap_palm', 'tiger_knuckle', 'wraith_thrust'],
      supers: ['inner_awakening', 'heaven_splitting_roar', 'arena_quake', 'time_warp', 'temple_of_dawn'],
    };
    for (const [dir, ids] of Object.entries(cut)) for (const id of ids) {
      const d = /^description = "(.*)"$/m.exec(src(`data/${dir}/${id}.tres`))![1];
      expect(d, id).not.toMatch(/knocks|pushes|pushing|throws every enemy back|shoves|hurls|blasting away|blasts enemies around you away|away\./);
    }
  });
  it('Mending says it raises the Skills\' healing', () => {
    expect(src('data/attributes/attribute_table.tres')).toContain("Increase your Skills' healing by {v}%");
  });
});
