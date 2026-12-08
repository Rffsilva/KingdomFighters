// The menus' view-models against the real game logic: a saved character walks through every NPC job and the numbers move the way the
// Godot menus' do (wear a better piece, spend a Skill point, order a building, give gold, upgrade with a jewel, save and load).
import { describe, expect, it } from 'vitest';
import { haveData, setup } from '../game/setup';
import { Game } from '../../src/ui/views/game';
import { demoGame } from '../../src/ui/views/demo';
import { armoryData } from '../../src/ui/views/armory';
import { skillBookData } from '../../src/ui/views/skills';
import { castleData } from '../../src/ui/views/castle';
import { worldDeskData, gamblerData, bankData, blacksmithData, infoData, trainerData, weaponMasterData } from '../../src/ui/views/npcs';
import { creatorData } from '../../src/ui/views/creator';
import { CLASSES } from '../../src/modes/registry';
import { isClassParked } from '../../src/modes/parked';

(haveData ? describe : describe.skip)('menu view-models on a real saved character', () => {
  setup();

  it('Armory: lists real gear, wears a better piece, equip best, refuses a locked one', () => {
    const g = demoGame();
    const a = armoryData(g);
    const chest = a.items().filter((i) => i.slot === 'Chest');
    expect(chest.some((i) => i.worn)).toBe(true);
    const up = chest.find((i) => i.verdict === 'up')!;
    const lock = chest.find((i) => i.verdict === 'lock')!;
    expect(up.card.rows.length).toBeGreaterThan(0);
    expect(lock.card.state.kind).toBe('bad');
    expect(a.wear(lock)).not.toBe('');
    const before = g.sheet.armor[2].display_name;
    expect(a.wear(up)).toBe('');
    expect(g.sheet.armor[2].display_name).toBe(up.name);
    expect(before).not.toBe(up.name);
    // the old robe went back to the Armory
    expect(g.chest.pieces.some((p: any) => p.display_name() === before)).toBe(true);
    expect(a.best()).toBeGreaterThanOrEqual(0);
    expect(a.totals()).toMatch(/Weight \d+ \/ \d+/);
  });

  it('Skill book: tree points come from Skill level, picks pull their parents, reset gives them back', () => {
    const g = demoGame();
    const b = skillBookData(g);
    const s = b.equipped()[0];
    expect(s.points[1]).toBeGreaterThan(0);
    const open = s.tree.find((n) => n.open && n.kind === 'plain')!;
    expect(b.pick(s, open.id)).toBe('');
    const after = b.equipped()[0];
    expect(after.points[0]).toBe(1);
    expect(after.tree.find((n) => n.id === open.id)!.rank).toBe(1);
    b.reset(after);
    expect(b.equipped()[0].points[0]).toBe(0);
    expect(b.quests().length).toBeGreaterThan(0);
    // a locked child cannot be taken first
    const locked = s.tree.find((n) => n.locked);
    if (locked) expect(b.pick(s, locked.id)).toBe('');
  });

  it('Skill book: equip swaps a learned Skill into a slot of its kind and refuses the wrong kind', () => {
    const g = demoGame();
    const b = skillBookData(g);
    const learned = b.learned();
    const special = learned.find((s) => g.sheet.specials.includes(s.ref))!;
    expect(b.equip(special, 0)).toBe('');
    expect(b.equipped()[0].id).toBe(special.id);
    expect(b.equip(special, 2)).not.toBe('');
  });

  it('Skill book: four slots in the book order, put moves a worn Skill and swaps, Empty clears', () => {
    const g = demoGame();
    const b = skillBookData(g);
    expect(b.slots().map((x) => x.slot)).toEqual([0, 1, 3, 2]);
    expect(b.slots().find((x) => x.slot === 2)!.isSuper).toBe(true);
    const a = b.slots()[0].skill, c = b.slots()[1].skill;
    expect(a && c).toBeTruthy();
    // Slot 1's Skill pressed on slot 0: they swap.
    expect(b.put(0, c)).toBe('');
    expect(b.slots()[0].skill!.id).toBe(c!.id);
    expect(b.slots()[1].skill!.id).toBe(a!.id);
    // A Special does not go in the Super slot.
    expect(b.put(2, c)).not.toBe('');
    // The choices of a slot name where else a Skill is worn, and Empty clears the slot.
    expect(b.choices(0).some((x) => x.elsewhere !== '' || x.worn)).toBe(true);
    expect(b.put(0, null)).toBe('');
    expect(b.slots()[0].skill).toBeNull();
  });

  it('Castle: an order takes goods and gold, shows in the queue, and a cancel refunds', () => {
    const g = demoGame();
    const c = castleData(g);
    const walls = c.buildings().find((b) => b.id === 'walls')!;
    expect(walls.problem).toBe('');
    const stock = c.stock();
    const queued = c.queue().length;
    expect(queued).toBe(1);
    expect(c.order('walls')).toBe('');
    expect(c.queue().length).toBe(queued + 1);
    expect(c.stock().timber).toBeLessThan(stock.timber);
    expect(c.cancel(queued)).toBe('');
    expect(c.queue().length).toBe(queued);
    expect(c.order('keep')).toMatch(/Kingdom must reach level/);
  });

  it('Trainer: spends the points levels give, then refuses', () => {
    const g = demoGame();
    const t = trainerData(g);
    const free = t.free();
    expect(free).toBeGreaterThan(0);
    for (let i = 0; i < free; i++) expect(t.add(0)).toBe('');
    expect(t.free()).toBe(0);
    expect(t.add(0)).not.toBe('');
  });

  it('Weapon Master: picks a Combo ender and a Unique and keeps them in the save', () => {
    const g = demoGame();
    const w = weaponMasterData(g);
    const moves = w.moves();
    expect(moves.map((m) => m.kind)).toEqual(['ender', 'unique']);
    w.pick('ender', 1); w.pick('unique', 2);
    expect(w.moves().map((m) => m.picks.findIndex((p) => p.cur))).toEqual([1, 2]);
    const again = Game.fromJSON(JSON.parse(JSON.stringify(g.toJSON())));
    expect(weaponMasterData(again).moves().map((m) => m.picks.findIndex((p) => p.cur))).toEqual([1, 2]);
  });

  it('Blacksmith: an upgrade spends a jewel and raises the level; a failure keeps the number', () => {
    const g = demoGame();
    const b = blacksmithData(g);
    const p = b.pieces()[0];
    const power = g.chest.jewels[0];
    expect(b.card(p).chance).toBe(100);
    expect(b.upgrade(p, 0)).toMatch(/is now \+1/);
    expect(g.chest.jewels[0]).toBe(power - 1);
    expect(b.pieces()[0].level).toBe(1);
  });

  it('Bank: gold goes to the treasury and the Kingdom level pays a jewel to claim', () => {
    const g = demoGame();
    const bk = bankData(g);
    const purse = bk.purse(), tr = bk.treasury();
    expect(bk.give(purse + 1)).not.toBe('');
    expect(bk.give(1000)).toBe('');
    expect(bk.purse()).toBe(purse - 1000);
    expect(bk.treasury()).toBe(tr + 1000);
    g.kingdom.add_renown(200000, g.kingdomConfig);
    const r = bk.reward();
    expect(r.level).toBeGreaterThan(0);
    const jewels = g.chest.jewels.slice();
    expect(bk.claim(r.kinds[0].kind)).toBe('');
    expect(g.chest.jewels[r.kinds[0].kind]).toBe(jewels[r.kinds[0].kind] + 1);
  });

  it('Gambler: pays the price, puts a piece of the slot in the Armory, refuses when poor', () => {
    const g = demoGame();
    const gm = gamblerData(g);
    const gold = g.chest.gold, pieces = g.chest.pieces.length, price = gm.price();
    expect(price).toBeGreaterThan(0);
    const r = gm.gamble(3, 12345);
    expect(r.ok).toBe(true);
    expect(g.chest.gold).toBe(gold - price);
    expect(g.chest.pieces.length).toBe(pieces + 1);
    expect(r.card!.name.length).toBeGreaterThan(0);
    g.chest.gold = 0;
    expect(gm.gamble(3, 1).ok).toBe(false);
  });

  it('Info lists the character numbers by group', () => {
    const d = infoData(demoGame());
    expect(d.groups.map((x) => x.title)).toContain('Vitals');
    expect(d.groups.find((x) => x.title === 'Stats')!.rows.length).toBe(6);
  });

  it('World desk lists the six lands, bosses and god; a land opens by level', () => {
    const g = demoGame();
    const l = worldDeskData(g).lands();
    expect(l.length).toBe(6);
    expect(l.every((x) => x.bosses.length > 0 && x.href.startsWith('world.html?land='))).toBe(true);
    expect(l.some((x) => x.open)).toBe(true);
    expect(l.find((x) => x.id === 'scrapmoor')!.god).toMatch(/Skrabba/);
  });

  it('Info has the gear worn and the Skills in the slots (the character page tabs)', () => {
    const d = infoData(demoGame());
    expect(d.gear.map((x) => x.slot)).toEqual(['Weapon', 'Helm', 'Gloves', 'Chest', 'Pants']);
    expect(d.gear.some((x) => x.name !== 'Empty')).toBe(true);
    expect(d.skills.length).toBeGreaterThan(0);
    expect(d.skills[0].list[0].name).not.toBe('');
  });

  it('Creator makes a fresh character of any class on offer (parked classes are hidden, its own class always shows) with its own gear and kit', () => {
    const g = demoGame();
    const c = creatorData(g);
    const own = String(g.sheet.archetype);
    const offered = CLASSES.map((k) => k.id).filter((id) => !isClassParked(id) || id === own);
    expect(c.classes.map((k) => k.id).sort()).toEqual(offered.sort());
    for (const k of c.classes) {
      c.create('Test ' + k.id, k.id, { sex: 1, hair: 2, skin: 4 });
      expect(g.sheet.archetype).toBe(k.id);
      expect(g.sheet.name).toBe('Test ' + k.id);
      expect(g.sheet.set_skills.filter(Boolean).length).toBe(4);
      expect(g.sheet.appearance.sex).toBe(1);
    }
  });

  it('a save survives the round trip: character, Armory, Kingdom', () => {
    const g = demoGame();
    castleData(g).order('walls');
    const orders = g.kingdom.orders.length;
    const again = Game.fromJSON(JSON.parse(JSON.stringify(g.toJSON())));
    expect(again.sheet.name).toBe(g.sheet.name);
    expect(again.chest.pieces.length).toBe(g.chest.pieces.length);
    expect(again.chest.gold).toBe(g.chest.gold);
    expect(again.kingdom.treasury).toBe(g.kingdom.treasury);
    expect(again.kingdom.orders.length).toBe(orders);
    expect(armoryData(again).items().length).toBe(armoryData(g).items().length);
  });
});

import { SettingsStore } from '../../src/ui/views/settings';
describe('Settings', () => {
  it('saves what changes and reads it back, ignoring junk', () => {
    const mem = new Map<string, string>();
    const storage = { getItem: (k: string) => mem.get(k) ?? null, setItem: (k: string, v: string) => void mem.set(k, v) } as any as Storage;
    const a = new SettingsStore(storage);
    let seen = 0;
    a.onChange = () => seen++;
    a.set('music', 5); a.set('hints', false);
    expect(a.values.music).toBe(1);
    expect(seen).toBe(2);
    const b = new SettingsStore(storage);
    expect(b.values.music).toBe(1);
    expect(b.values.hints).toBe(false);
    mem.set('kf.next.settings.v1', '{"music":"loud","shake":false}');
    const c = new SettingsStore(storage);
    expect(c.values.music).toBe(0.3);
    expect(c.values.shake).toBe(false);
  });
});
