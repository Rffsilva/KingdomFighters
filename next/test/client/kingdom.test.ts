// The courtyard and dungeon scenes of the new client on the real sim, and the local save.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { setup, haveData } from '../game/setup';
import { DungeonRun } from '../../src/game/dungeon_run';
import { SimInput } from '../../src/sim/sim_input';
import { AccountChest } from '../../src/sim/account_chest';
import { Courtyard } from '../../src/modes/courtyard';
import { DungeonScene } from '../../src/modes/dungeon';
import { FIRST_FIGHT, KingdomMode, payChest } from '../../src/modes/kingdom_mode';
import { WORN_MARK, wearBetter } from '../../src/modes/rewards';
import { loadSave, newSheet, saveOrNew, writeSave } from '../../src/client/local_save';
import { dungeonArea } from '../../src/client/dungeon_view';
import { TradeDeskLocal, WorkSession, STROKE_TICKS, WINDOW_OPEN, isYard } from '../../src/modes/work';
import { markLesson, markTour, questContext, readProgress, tourStopOf } from '../../src/modes/progress_store';
import { QuestBook } from '../../src/game/quest_book';
import * as fs from 'node:fs';

const cast = () => JSON.parse(fs.readFileSync(new URL('../../../data/kingdom/npc_cast.json', import.meta.url), 'utf8'));
const preset = (sheet: any) => sheet.to_preset(G.res('res://data/training_catalog.tres').presets, G.res('res://data/fighters/player.tres'));
const memory = () => { const m: Record<string, string> = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; return m; };

(haveData ? describe : describe.skip)('courtyard and dungeons in the client', () => {
  it('keeps a character in the browser save', () => {
    setup();
    const m = memory();
    const s = saveOrNew('wizard', 7);
    s.chest.gold = 123;
    writeSave(s);
    expect(Object.keys(m)).toHaveLength(1);
    const back = loadSave()!;
    expect(back.sheet.level).toBe(7);
    expect(String(back.sheet.archetype)).toBe('wizard');
    expect(back.chest.gold).toBe(123);
  });

  it('walks the courtyard, stops at walls and hints the spot under the feet', () => {
    setup();
    const c = new Courtyard(preset(newSheet('barbarian', 5)), cast());
    const start = c.feet();
    const right = new SimInput(); right.move_dir = 0;
    for (let i = 0; i < 120; i++) c.step(right);
    expect(c.feet().x).toBeGreaterThan(start.x);
    // The gatekeeper's spot is in the layout; standing in it names it.
    const gk = c.layout.spots().find((s: any) => String(s.get('id')) === 'gatekeeper').get('area');
    c.sim.fighters[0].pos = new G.V2i((gk.position.x + 10) * 100, (gk.position.y + 10) * 100);
    c.step(new SimInput());
    expect(c.spot()?.id).toBe('gatekeeper');
    expect(c.hint).toContain('Gatekeeper');
    const snap = c.snapshot();
    expect(snap.fighters.length).toBeGreaterThan(8); // the player and the NPCs
    expect(snap.area.outline!.length).toBeGreaterThan(8);
    expect(snap.area.patches!.length).toBeGreaterThan(6);
  });

  it('lets the character fight in the pen only', () => {
    setup();
    const c = new Courtyard(preset(newSheet('barbarian', 5)), cast());
    const atk = new SimInput(); atk.normal = true;
    c.step(atk);
    expect(c.sim.fighters[0].status).toBe(0); // outside the pen an attack never reaches the sim
    const pen = c.layout.pen;
    c.sim.fighters[0].pos = new G.V2i((pen.position.x + 200) * 100, (pen.position.y + 120) * 100);
    c.step(atk);
    expect(c.sim.fighters[0].status).not.toBe(0);
    expect(c.snapshot().fighters.some((f) => f.id === 1)).toBe(true); // the dummy is drawn
  });

  it('plays a dungeon floor: monsters wake, the clear pays XP and gold into the save', () => {
    setup();
    memory();
    const save = { sheet: newSheet('barbarian', 12), chest: new AccountChest() };
    const t = DungeonRun.THEMES[0];
    const run = new DungeonRun(t, t.level_of_floor(1), 7, [G.dict([['name', 'Hero'], ['level', 12]])], 0);
    const d = new DungeonScene(run, preset(save.sheet));
    for (let i = 0; i < 300; i++) d.step(new SimInput());
    expect(d.outcome).toBe('');
    expect(d.snapshot().area.tileMap!.cells.length).toBe(d.map.size.x * d.map.size.y);
    expect(dungeonArea(d.map, 'crypt').area.tileMap!.cells).toContain('1');
    // Pretend the floor was cleared and the character reached the chest.
    d.runner.finished = true;
    const xp0 = save.sheet.xp;
    const sum = payChest(save, d);
    expect(sum.xp).toBeGreaterThanOrEqual(0);
    expect(sum.floor).toBe(1);
    expect(sum.first).toBe(true);
    expect(save.sheet.floors_cleared('crypt')).toBe(1);
    expect(save.sheet.xp + save.sheet.level * 1e6).toBeGreaterThanOrEqual(xp0);
  });

  it('a cleared floor is still walked: the chest is reached after the last monster falls', () => {
    setup();
    const t = DungeonRun.THEMES[0];
    const d = new DungeonScene(new DungeonRun(t, t.level_of_floor(1), 7, [G.dict([['name', 'Hero'], ['level', 1]])], 0), preset(newSheet('barbarian', 1)));
    d.step(new SimInput());
    d.outcome = 'cleared';
    const at = d.sim.fighters[0].pos, x0 = at.x, y0 = at.y;
    let moved = false;
    for (let dir = 0; dir < 8 && !moved; dir += 2) {
      const walk = new SimInput(); walk.move_dir = dir;
      for (let i = 0; i < 30; i++) d.step(walk);
      moved = d.sim.fighters[0].pos.x !== x0 || d.sim.fighters[0].pos.y !== y0;
    }
    expect(moved).toBe(true);
  });

  it('a new family starts in its first fight: the same Crypt floor, a line that says what to press, kills pay XP on the way', () => {
    setup();
    memory();
    const save = { sheet: newSheet('barbarian', 1), chest: new AccountChest() };
    const shell: any = { menu: { closeAll() {}, push() {} }, prepare: async () => {}, input: { device: 'keyboard', enabled: true, legend: (a: string) => ({ move: 'WASD', normal: 'J', dodge: 'Space', special_1: 'Q', special_2: 'E', special_3: 'L' } as any)[a] ?? '' } };
    const mode = new KingdomMode(shell, cast(), { firstFight: true }, save);
    mode.restart();
    const d = (mode as any).scene as DungeonScene;
    expect(d).toBeInstanceOf(DungeonScene);
    expect(d.run.seed_value).toBe(FIRST_FIGHT.seed);
    expect(d.themeId).toBe('crypt');
    expect(d.run.floor_number()).toBe(1);
    mode.step(new SimInput());
    expect(d.hint).toBe('Move: WASD    Attack: J');
    d.runner.kills = 1; mode.step(new SimInput());
    expect(d.hint).toContain('Dodge: Space');
    d.runner.kills = 4; mode.step(new SimInput());
    expect(d.hint).toContain('Red marks');
    // The floor's opening line ("Crypt, floor 1. ...") has had its few seconds by the eighth kill.
    (d as any).lineTicks = 0;
    d.runner.kills = 8; mode.step(new SimInput());
    expect(d.hint).toBe('');
    // Kills pay as they fall (every 30 ticks), the HUD's level and XP bar are the sheet's, and the chest pays only the rest.
    d.runner.kill_xp[0] = 100;
    for (let i = 0; i < 31; i++) mode.step(new SimInput());
    expect(save.sheet.xp).toBe(100);
    expect(mode.snapshot().hud!.xp01).toBeCloseTo(100 / 450, 3);
    d.runner.kill_xp[0] = 400;
    for (let i = 0; i < 31; i++) mode.step(new SimInput());
    expect(save.sheet.xp).toBe(400);
    d.runner.finished = true;
    const sum = payChest(save, d, 0, 400);
    expect(sum.xp).toBeGreaterThan(400); // the chest's own XP on top
    expect(save.sheet.level).toBe(2);
    expect(save.sheet.xp).toBe(sum.xp - 450); // paid once: 450 was the first level
    expect(mode.toasts).toEqual([]);
    // The next start of this family is the courtyard.
    const again = new KingdomMode(shell, cast(), {}, save);
    again.restart();
    expect((again as any).scene).toBeInstanceOf(Courtyard);
  });

  it('a chest piece that is better than what is worn goes on at once; the old piece goes to the Armory', () => {
    setup();
    memory();
    const t = DungeonRun.THEMES[0];
    // The first fight's chest holds an upgrade for every class (that is why its map is this seed).
    for (const kind of ['barbarian', 'wizard', 'ranger', 'cleric', 'gladiator', 'crusader', 'druid', 'assassin', 'scholar', 'monk']) {
      const save = { sheet: newSheet(kind, 1), chest: new AccountChest() };
      const d = new DungeonScene(new DungeonRun(t, t.level_of_floor(1), FIRST_FIGHT.seed, [G.dict([['name', 'Hero'], ['level', 1]])], 0), preset(save.sheet));
      d.step(new SimInput());
      d.runner.finished = true;
      const sum = payChest(save, d);
      const worn = sum.items.filter((n) => n.endsWith(WORN_MARK));
      expect(sum.items.length, kind).toBe(3);
      expect(worn.length, kind).toBeGreaterThan(0);
      // Nothing is lost: three pieces came in, and each worn one sent the piece it replaced to the Armory.
      expect(save.chest.pieces.length, kind).toBe(3);
      const wornNow = [save.sheet.weapons[0], ...save.sheet.armor].filter(Boolean).map((g: any) => String(g.display_name));
      for (const n of worn) expect(wornNow, kind).toContain(n.slice(0, -WORN_MARK.length));
      // What is left in the Armory is not better: a tie never swaps.
      expect(wearBetter(save, [...save.chest.pieces]).length, kind).toBe(0);
      expect(preset(save.sheet).weapon, kind).toBeTruthy();
    }
  });

  it('plays a Depth of the Deep run with its curses and sand clock', () => {
    setup();
    const run = DungeonRun.deep(1, 11, [G.dict([['name', 'Hero'], ['level', 30]])]);
    const d = new DungeonScene(run, preset(newSheet('barbarian', 30)));
    for (let i = 0; i < 60; i++) d.step(new SimInput());
    expect(d.runner.has_clock()).toBe(true);
    expect(d.run.depth).toBe(1);
  });

  it('works every yard: clean strokes pay goods and trade XP into the chest, moving stops and pays', () => {
    const chest = new AccountChest();
    chest.gold = 0;
    let t = 1_000_000, saved = 0;
    const desk = new TradeDeskLocal(chest, () => saved++);
    desk.clock = () => t;
    const w = new WorkSession(desk);
    const layout = G.res('res://data/kingdom/courtyard.tres');
    const ids = layout.spots().map((s: any) => String(s.get('id')));
    for (const y of ['work_farm', 'work_lumber', 'work_quarry', 'work_build', 'work_pond', 'work_stall', 'work_bench', 'work_forge', 'hearth']) {
      expect(ids).toContain(y);
      expect(isYard(y)).toBe(true);
      expect(desk.plate(y)).toContain(' - ');
    }
    expect(w.start('work_farm')).toBe(true);
    let strokes = 0, clean = 0;
    for (let i = 0; i < STROKE_TICKS * 30; i++) {
      if (i % STROKE_TICKS === WINDOW_OPEN + 1) t += 2;
      for (const e of w.step(i % STROKE_TICKS === WINDOW_OPEN + 1, false, false)) if (e.kind === 'stroke') { strokes++; if (e.clean) clean++; }
    }
    expect(strokes).toBe(30);
    expect(clean).toBe(30);
    w.step(false, true, false); // moving stops it
    expect(w.active).toBe(false);
    expect(Number(chest.trades.get('field_hand'))).toBeGreaterThan(0);
    expect(Number(chest.realm.goods_of('food'))).toBeGreaterThan(0);
    expect(saved).toBeGreaterThan(0);
  });

  it('remembers tutorial lessons and tour stops and feeds them to the quest tracker', () => {
    memory();
    const sheet = newSheet('barbarian', 1), chest = new AccountChest();
    expect(readProgress()).toMatchObject({ lessons: [], tour: [] });
    markLesson(0); markLesson(0); markTour(tourStopOf('gatekeeper')); markTour('helper');
    expect(readProgress()).toMatchObject({ lessons: [0], tour: ['dungeon', 'helper'] });
    const ctx = questContext(chest);
    expect(ctx.tutorial.get(0).x).toBe(1);
    expect(ctx.tutorial.get(0).y).toBeGreaterThan(1);
    const t = QuestBook.tracker_lines(sheet, ctx);
    expect(String(t[0])).toContain('Quest 1');
  });

  it('finishes and pays quests when their goals are met', () => {
    memory();
    const sheet = newSheet('barbarian', 5), chest = new AccountChest();
    const first = QuestBook.current(sheet);
    expect(QuestBook.refresh(sheet, questContext(chest)).length).toBe(0);
    for (const id of ['helper', 'armory', 'book', 'trainer', 'blacksmith', 'bank', 'pen', 'wardrobe', 'quests', 'weapon_master', 'open_world', 'timeline', 'gambler', 'marshal', 'throne', 'herald', 'arena', 'duel_pit', 'dungeon']) markTour(id);
    for (const k of ['met_helper', 'visit_armory', 'visit_pen']) sheet.note_quest(k);
    const done = QuestBook.refresh(sheet, questContext(chest));
    expect(done.length).toBeGreaterThan(0);
    expect(QuestBook.is_done(sheet, first)).toBe(true);
  });
});
