// SurvivorCards against Godot: tools/golden/trace_survivor.gd's scenarios (24 draws and picks per archetype, with a save and load in the
// middle) must give the same hands, the same applied cards, the same baked fighter and the same saved state.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { CharacterSheet } from '../../src/game/character_sheet';
import { SurvivorCards } from '../../src/game/survivor_cards';
import { RandomNumberGenerator } from '../../src/game/rng';
import { decode, loadGolden } from '../golden/load';
import { haveData, plain, setup, sorted, summaryDiff, toGd } from './setup';

const golden = haveData ? loadGolden('survivor') : null;
const both = (v: any) => sorted(plain(v));
const want = (v: any) => sorted(decode(v));

(haveData ? describe : describe.skip)('SurvivorCards against Godot', () => {
  setup();
  for (const sc of golden?.scenarios ?? []) {
    it(`${sc.arch} level ${sc.level}`, () => {
      const cfg = G.res('res://data/survivors/survivor_config.tres');
      const sheet = CharacterSheet.from_dict(toGd(decode(sc.sheet)));
      const cards = new SurvivorCards(sheet, cfg, sc.seed);
      const picker = new RandomNumberGenerator();
      picker.seed = sc.seed + 1;
      sc.rounds.forEach((r: any, i: number) => {
        const hand = cards.draw(picker.randi_range(0, 120), picker.randi_range(0, 100));
        expect(hand.map((c: any) => both(SurvivorCards.card_to_dict(c))), `hand ${i}`).toEqual(r.hand.map(want));
        let taken = -1;
        let ok = false;
        if (hand.length > 0) {
          taken = picker.randi_range(0, hand.length - 1);
          ok = cards.apply(hand[taken]);
        }
        expect(taken, `taken ${i}`).toBe(r.taken);
        expect(ok, `ok ${i}`).toBe(r.ok);
        const saved = cards.save();
        const view: any = {};
        for (const k of ['carried', 'empowered', 'boons', 'evolved', 'trained']) view[k] = plain(saved.get(k));
        if (JSON.stringify(both(view)) !== JSON.stringify(want(r.save))) throw new Error(`save ${i}: got ${JSON.stringify(both(view)).slice(0, 600)} want ${JSON.stringify(want(r.save)).slice(0, 600)}`);
        if (i === Math.floor(sc.rounds.length / 2)) cards.load(saved);
        expect(both(cards.sheet.to_dict(true)), `sheet ${i}`).toEqual(want(r.sheet));
        expect(summaryDiff(r.stats, cards.stats()), `stats ${i}`).toBe('');
      });
    }, 120000);
  }
});
