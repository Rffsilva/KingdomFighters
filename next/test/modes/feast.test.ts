// The long table's feast pays the next run its bonus (Godot: KingdomDues.my_ranks / xp_tenths_pay / settle_fed) and the hearth's cook picks the dish.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { haveData, setup } from '../game/setup';
import { AccountChest } from '../../src/sim/account_chest';
import { dungeonPerks, myRanks, settleFed, survivorCoins, xpTenthsPay } from '../../src/modes/feast';
import { LOCAL_MEMBER, TradeDeskLocal } from '../../src/modes/work';
import { payXp } from '../../src/modes/rewards';
import { newSheet } from '../../src/client/local_save';

const feed = (chest: any, dish: string): void => {
  chest.realm.feasts.push(G.dict([['dish', dish], ['servings', 4], ['cook', 'Cook']]));
  expect(chest.realm.eat(LOCAL_MEMBER)).toBe('');
};

(haveData ? describe : describe.skip)('a feast pays the next run', () => {
  setup();
  it('Stew adds gold percent to the chest perks and to Survivor coins; Roast adds XP; the dish is used up once the courtyard is reached', () => {
    const chest: any = new AccountChest();
    expect(Number(dungeonPerks(chest, false).get('gold'))).toBe(0);
    expect(survivorCoins(chest, 100)).toBe(100);
    feed(chest, 'stew');
    expect(String(myRanks(chest).get('_fed'))).toBe('stew');
    expect(Number(dungeonPerks(chest, false).get('gold'))).toBe(10);
    expect(survivorCoins(chest, 100)).toBe(110);
    expect(xpTenthsPay(chest)).toBe(0);
    expect(settleFed(chest)).toBe(true);
    expect(String(chest.realm.fed_of(LOCAL_MEMBER))).toBe('');
    expect(dungeonPerks(chest, false).get('gold')).toBe(0);
    expect(settleFed(chest)).toBe(false);

    const roast: any = new AccountChest();
    feed(roast, 'roast');
    expect(xpTenthsPay(roast)).toBe(100); // 10 percent, in tenths
    const plain = newSheet('barbarian', 1), fedSheet = newSheet('barbarian', 1);
    payXp({ sheet: plain, chest: new AccountChest() } as any, 200);
    payXp({ sheet: fedSheet, chest: roast } as any, 200);
    expect(Number(fedSheet.xp)).toBeGreaterThan(Number(plain.xp));
    expect(settleFed(roast)).toBe(true);
  });

  it('the cook picks a dish the cook level opens; the next pot is cooked as it, and a running pot keeps its own', () => {
    const chest: any = new AccountChest();
    const desk = new TradeDeskLocal(chest);
    expect(desk.dishes().filter((d) => d.open).map((d) => d.id)).toEqual(['stew']);
    expect(desk.cycleDish()).toBe('Dish: Stew');
    chest.trades.set('cook', 100000); // a high cook level opens every dish
    expect(desk.dishes().every((d) => d.open)).toBe(true);
    desk.picked = '';
    expect(desk.cycleDish()).toBe('Dish: Pie');
    expect(desk.dish()).toBe('pie');
    desk.stroke('hearth', false); desk.flush();
    expect(String(chest.realm.pot.get('dish'))).toBe('pie');
    desk.picked = 'roast';
    expect(desk.cycleDish()).toBe('The pot on the fire keeps its dish.');
    expect(desk.dish()).toBe('pie');
  });
});
