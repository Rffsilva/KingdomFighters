// Bug batch 5, bundle D: menus, castle, quests. Pure parts and view-models only (src/ui has no DOM test environment).
import { describe, expect, it } from 'vitest';
import { haveData, setup } from '../game/setup';
import { Game } from '../../src/ui/views/game';
import { armoryData, cutName } from '../../src/ui/views/armory';

(haveData ? describe : describe.skip)('batch 5 D: menu truth', () => {
  setup();

  it('the Armory names the cut of a piece of class armor and its two stat lines (a hybrid too)', () => {
    for (const cls of ['monk', 'gladiator', 'druid']) {
      const g = Game.fresh(cls, 'Fam');
      const armor = armoryData(g).items().filter((i) => i.slot !== 'Weapon' && i.worn);
      expect(armor.length).toBeGreaterThan(0);
      for (const a of armor) {
        expect(a.cut).toBeTruthy();
        expect(a.cut).not.toBe('undefined');
        expect(a.card.attrs![0]).toMatch(/^[A-Z][a-z]+: .*\d/);
      }
      expect(cutName(g.sheet.armor[0])).toBeTruthy();
    }
  });
});
