// Bug batch 6 round 2, bundle H: menus, castle, quests, title. Pure parts and source words only (src/ui has no DOM test environment);
// the pages were played in Chromium, see next/BATCH6_H.md.
import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { LISTS, STORY } from '../../src/modes/quest_data';
import { AXIS_LABELS } from '../../src/ui/star_chart';
import { isOpen } from '../../src/modes/stop_reveal';
import { TourFlow, type Stop, type TourEnv } from '../../src/modes/tour_flow';

const src = (p: string) => readFileSync(new URL(`../../${p}`, import.meta.url), 'utf8');
const RETIRED = /ultimate|versus|gemsmith|socket|\bgems?\b|mastery|precision|dexterity|perfect block|parry|hitstun|dodge charge|off.?hand|dual.?wield/i;

describe('batch 6 H: words', () => {
  it('the Skill card chart says Stun, not the retired Hitstun', () => {
    expect(AXIS_LABELS.hs).toBe('Stun');
    expect(Object.values(AXIS_LABELS).join(' ')).not.toMatch(/hitstun/i);
  });

  it('no quest says a retired word, and the Build quest sends the player to the Bank first', () => {
    for (const l of [STORY, ...LISTS]) for (const q of l.quests) expect(`${q.title} ${q.text} ${q.hint}`, q.id).not.toMatch(RETIRED);
    const build = STORY.quests.find((q) => q.id === 's_build')!;
    expect(build.text).toMatch(/Kingdom Bank/);
    expect(build.hint).toMatch(/Bank/);
  });

  it('the Training Room switch says Stamina, the courtyard coach says Dodge, the Roll says nothing of sieges', () => {
    expect(src('src/ui/screens/training.ts')).toContain('"Infinite Stamina"');
    expect(src('src/ui/screens/training.ts')).not.toContain('Infinite dodges');
    expect(src('src/modes/kingdom_mode.ts')).not.toContain('The arrow button dodges');
    expect(src('src/ui/screens/keep.ts')).not.toMatch(/side lanes/);
  });

  it('the Trainer says what Agility gives', () => {
    expect(src('src/ui/screens/npcs.ts')).toMatch(/Agility also makes your Stamina bar hold 2 more per point/);
  });
});

describe('batch 6 H: the first-fighter page', () => {
  it('Customize keeps the slot picked on the Characters page for the creator, and the creator reads it once', () => {
    expect(src('src/launcher.ts')).toMatch(/sessionStorage\.setItem\(NEWSLOT_KEY, String\(newSlot\)\)/);
    const c = src('src/ui/views/creator.ts');
    expect(c).toMatch(/kf\.next\.newslot/);
    expect(c).toMatch(/removeItem\("kf\.next\.newslot"\)/);
  });
  it('a short landscape screen lays the class picks in one row and the three buttons side by side', () => {
    const l = src('src/launcher.ts');
    expect(l).toMatch(/max-height:560px\) and \(min-width:640px\)/);
    expect(l).toMatch(/\.col\.acts \{ flex-direction:row/);
  });
});

describe('batch 6 H: the story never sends a new fighter to a closed stop', () => {
  const sheet = (level: number, done: string[]) => ({ level, quests_done: done });
  it('the Herald opens when the throne quest before it is done, not only at level 5', () => {
    expect(isOpen('online', sheet(3, []))).toBe(false);
    expect(isOpen('online', sheet(3, ['s_throne']))).toBe(true);
    expect(isOpen('online', sheet(5, []))).toBe(true);
  });
  it('every stop a story quest names is open by the time the quest before it is done (level 3 fighter)', () => {
    const done: string[] = [];
    for (const q of STORY.quests) {
      const stop = q.spot === 'work_farm' || q.spot === 'table' ? '' : q.spot;
      if (stop) expect(isOpen(stop, sheet(3, done)), `${q.id} at ${stop}`).toBe(true);
      done.push(q.id);
    }
  });
});

describe('batch 6 H: the first steps', () => {
  const stop = (id: string, spot: string, first_step = 0): Stop => ({ id, spot, title: id, intro: 'i', instruction: 'go', hint: 'h', first_step });
  const mk = (done: Set<string>) => {
    const e: TourEnv = {
      stops: [stop('quests', 'helper', 1), stop('armory', 'armory', 2), stop('trainer', 'trainer', 3), stop('dungeon', 'gatekeeper', 4)],
      text: { WELCOME_TITLE: '', WELCOME: '', WELCOME_GO: '', WELCOME_SKIP: '', FINISH_TITLE: '', FINISH: '', FINISH_GO: '', FIRST_STEPS: 'First steps', FIRST_STEPS_LAST: 'last' } as any,
      done: () => done, markDone: (id) => done.add(id), sheet: () => ({ level: 5, quests_done: [] }), parked: () => false, offered: () => false, markOffered: () => {}, welcomed: () => true, markWelcomed: () => {},
    };
    return new TourFlow(e);
  };
  it('a stop visited before its turn is not asked for again', () => {
    const done = new Set<string>();
    const t = mk(done);
    t.startFirstSteps();
    done.add('armory'); done.add('trainer'); // the story sent the player there first
    expect(t.target()?.spot).toBe('helper');
    t.tick('helper', false, false);
    expect(t.target()?.spot).toBe('gatekeeper'); // not the Armory and the Trainer again
    expect(t.target()?.text).toMatch(/4 of 4/);
  });
  it('the first steps end by themselves when every stop was visited out of order', () => {
    const done = new Set<string>(['quests', 'armory', 'trainer', 'dungeon']);
    const t = mk(done);
    t.startFirstSteps();
    expect(t.target()).toBeNull();
    expect(t.firstOn).toBe(false);
  });
});

describe('batch 6 H: menus opened again and again', () => {
  it('the Settings page adds no fullscreen listener of its own per opening', () => {
    const s = src('src/ui/screens/settings.ts');
    expect((s.match(/addEventListener\("fullscreenchange"/g) ?? []).length).toBe(1);
    expect(s).toMatch(/if \(!fullBound\)/);
  });
});

describe('batch 6 H: the title footer', () => {
  it('names keys only where there are keys', () => {
    const l = src('src/launcher.ts');
    expect(l).toMatch(/function footText\(\)/);
    expect(l).toMatch(/pointer:coarse\)"\)\.matches\) return "Version 0\.1\.0";/);
    expect(l).toMatch(/D-pad Moves/);
  });
});
