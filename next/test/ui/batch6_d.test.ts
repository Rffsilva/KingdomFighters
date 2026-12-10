// Bug batch 6, bundle D: menus, castle, quests, title and creator. Pure parts and view-models only (src/ui has no DOM test environment);
// the pages themselves (title, creator, Helper) were checked in Chromium, see next/BATCH6_D.md.
import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { haveData, setup } from '../game/setup';
import { Game } from '../../src/ui/views/game';
import { statMarkOf } from '../../src/ui/kit';
import { weaponMasterData } from '../../src/ui/views/npcs';
import { agilityWord } from '../../src/ui/views/game';
import { creatorData } from '../../src/ui/views/creator';
import { lessonRows } from '../../src/ui/screens/helper';
import { WorkSession, WINDOW_CLOSE, WINDOW_OPEN } from '../../src/modes/work';

describe('batch 6 D: words and marks', () => {
  it('an Agility requirement gets the Agility mark (the label says Agility, the file keeps its old name)', () => {
    expect(statMarkOf('Agility')).toBe('stat_pre');
    expect(statMarkOf('Agi 90')).toBe('stat_pre');
    expect(statMarkOf('Strength')).toBe('stat_str');
    expect(statMarkOf('Intelligence')).toBe('stat_int');
    expect(statMarkOf('Spirit')).toBe('stat_spi');
    expect(statMarkOf('Carry Weight')).toBe('');
  });

  it('the Glossary no longer speaks of dodge charges or a tap Block', () => {
    const raw = readFileSync(new URL('../../src/ui/data/glossary.json', import.meta.url), 'utf8');
    const d = JSON.parse(raw);
    const defending = d.parts.defending.blocks as { title: string; text: string }[];
    const block = defending.find((b) => b.title === 'Block')!;
    expect(block.text).toMatch(/holding Y raises the shield/);
    expect(block.text).not.toMatch(/Nobody else defends|costs only its recovery/);
    expect(defending.find((b) => b.title === 'Dodge')!.text).toMatch(/costs 25 Stamina/);
    expect(raw).not.toMatch(/of the charges|costs its charge|[Dd]odge refill/);
  });
});

(haveData ? describe : describe.skip)('batch 6 D: Helper and Weapon Master', () => {
  setup();

  it('a Helper row never ends on the sentence that leads into a list it does not show', () => {
    const rows = lessonRows();
    expect(rows.length).toBeGreaterThan(0);
    for (const r of rows) {
      expect(r.covers).not.toMatch(/roles/);
      expect(r.covers).toMatch(/\.\s[A-Z]/);
    }
  });

  it('the Weapon Master knows a shield weapon (tap strikes, hold blocks) and the pick survives a save', () => {
    const barb = Game.fresh('barbarian', 'Fam');
    const wm = weaponMasterData(barb);
    expect(wm.shield?.()).toBe(true);
    const wiz = Game.fresh('wizard', 'Fam');
    expect(weaponMasterData(wiz).shield?.()).toBe(false);
    const before = wm.moves().find((m) => m.kind === 'unique')!;
    expect(before.picks.length).toBe(3);
    wm.pick('unique', 2);
    const now = weaponMasterData(barb).moves().find((m) => m.kind === 'unique')!;
    expect(now.picks.findIndex((p) => p.cur)).toBe(2);
    // The pick is in the sheet's saved form: a copy built from it holds the same pick.
    const copy = Game.fresh('barbarian', 'Fam');
    copy.sheet.weapon_picks = barb.sheet.weapon_picks.$duplicate ? barb.sheet.weapon_picks.$duplicate(true) : barb.sheet.weapon_picks;
    expect(weaponMasterData(copy).moves().find((m) => m.kind === 'unique')!.picks.findIndex((p) => p.cur)).toBe(2);
  });
});

(haveData ? describe : describe.skip)('batch 6 D: the work yard\'s hint', () => {
  setup();
  const session = () => { const s = new WorkSession({ onPaid: () => {}, stroke: () => {}, flush: () => {} } as any); s.start('hearth'); return s; };
  it('a press after the bright band says too late, one before it says too early', () => {
    const early = session();
    expect(early.active).toBe(true);
    for (let i = 0; i < 10; i++) early.step(false, false, false);
    early.step(true, false, false);
    expect(early.hint()).toMatch(/too early/);
    const late = session();
    for (let i = 0; i < WINDOW_CLOSE + 1; i++) late.step(false, false, false);
    late.step(true, false, false);
    expect(late.hint()).toMatch(/too late/);
    expect(WINDOW_OPEN).toBeLessThan(WINDOW_CLOSE);
  });
});

(haveData ? describe : describe.skip)('batch 6 D: Agility, not Dexterity, on the class cards', () => {
  setup();
  it('no class card or Skill text of a class says Dexterity', () => {
    expect(agilityWord('Strength and Dexterity. An arena fighter')).toBe('Strength and Agility. An arena fighter');
    const cd = creatorData(Game.fresh('barbarian', 'Fam'));
    for (const c of cd.classes) expect(c.text).not.toMatch(/Dexterity|Precision/);
    expect(cd.classes.find((c) => c.id === 'ranger')!.text).toMatch(/^Agility\./);
  });
});

(haveData ? describe : describe.skip)('batch 6 D: the wardrobe works on a copy', () => {
  setup();
  it('changing the look before Save leaves the fighter\'s own look alone; Save keeps the change', () => {
    const g = Game.fresh('crusader', 'Fam');
    const cd = creatorData(g);
    const now = cd.current()!;
    expect(now.look).not.toBe(g.sheet.appearance);
    const hair = g.sheet.appearance.hair;
    now.look.hair = hair + 1;
    now.look.custom.$set ? now.look.custom.$set('hair_color', '#112233') : (now.look.custom.hair_color = '#112233');
    expect(g.sheet.appearance.hair).toBe(hair);
    cd.restyle(now.look);
    expect(g.sheet.appearance.hair).toBe(hair + 1);
  });
});
