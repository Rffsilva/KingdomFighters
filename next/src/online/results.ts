// What an online run pays when it ends: the game pays locally (XP to the character, gold and gear to the account's chest) and the server only
// stores (#1123). Each mode settles as its solo mode does (survivor_mode, battle_mode, kingdom_mode's payChest), once, for this player's seat.
import * as G from '../gd/runtime';
import { ChestRoller } from '../sim/chest_roller';
import { XpRules } from '../sim/xp_rules';
import { gearPool, line, lootConfig, nothing, payGold, payLoot, payXp, store, coinsOf, xpGiven } from '../modes/rewards';
import { WorldLoot } from '../sim/world_loot';
import { reportDeed } from '../modes/shared_kingdom';
import { worldPerks } from '../modes/feast';
import { survivorChestTicks, survivorPerks } from '../modes/feast';
import { surviveFor } from '../modes/survivor_mode';
import { payChest } from '../modes/kingdom_mode';
import type { Save } from '../client/local_save';

export interface Outcome { title: string; won: boolean; lines: string[] }

const xpCfg = () => G.res('res://data/xp_config.tres');

/** Is the run over, and if so settle it once (`leaving`: the player is going out of a Survivors run that is still on: it pays what it earned). `save` is the player's own save (sheet and chest); a null save pays nothing. */
export function settle(kind: string, game: any, seat: number, save: Save | null, partySize: number, descent: any, banked: { xp: number } = { xp: 0 }, leaving = false): Outcome | null {
  const n = Math.max(1, partySize);
  if (kind === 'dungeon') {
    const r = game.runner;
    if (!r || !(r.finished || r.failed)) return null;
    if (r.failed && !r.finished) {
      // A fall keeps the XP of the kills (the chest's is lost), as the solo run does.
      const k = bankKills(game, save, seat, banked);
      return { title: 'The party fell', won: false, lines: [k.xp > 0 ? `${line({ ...nothing(), xp: k.xp, levels: k.levels })}. The XP of your kills is kept.` : 'Nothing was lost but the run.'] };
    }
    if (!save) return { title: 'Floor cleared', won: true, lines: [] };
    const s = payChest(save, game, seat, banked.xp); // the kills banked on the way are not paid twice
    banked.xp = 0;
    if (n > 1) save.sheet.bump_quest('party_floors'); // the Friends list (docs/design/quests.md)
    store(save);
    const p = { xp: s.xp, levels: s.levels, gold: s.gold, items: s.items };
    return { title: 'Floor cleared', won: true, lines: [line(p) || 'The chest was empty.'] };
  }
  if (kind === 'survivors') {
    const run = game.run;
    // A player who leaves a run on (Menu twice, a closing tab) is paid what the run earned, as the solo mode pays it (survivor_mode.ts leave).
    if (!run || !(run.won || run.fell || leaving)) return null;
    const out: Outcome = { title: run.won ? 'You survived the run' : run.fell ? 'You fell' : 'You left the run', won: !!run.won, lines: [] };
    if (!save) return out;
    const sheet = save.sheet, cc = lootConfig(), p = nothing();
    sheet.note_quest('survivors_best_seconds', Math.floor(Number(run.tick) / 60));
    if (run.won) sheet.note_quest('survivors_won');
    const chestTicks = survivorChestTicks(save.chest, Number(game.cfg.chest_after_ticks));
    let xp = Number(run.xp);
    if (run.tick >= chestTicks || run.won) {
      const loot = ChestRoller.roll(cc, gearPool(), game.cfg.chest_depth(run.boss_kills.$size()), run.top_level, sheet.archetype, game._seed, seat, !!run.won, sheet.fighter_stats(), run.bosses_killed, '', 0, run.boss_kills, new G.GDDict(), true, 0, false, survivorPerks(save.chest), game.cfg.chest_bonus());
      const got = payLoot(save, loot);
      p.gold += got.gold; p.items = got.items;
      xp += Math.trunc((XpRules.chest_xp(xpCfg(), run.top_level, run.top_level, sheet.level, game.cfg.kill_xp_bonus_percent) * game.cfg.xp_percent) / 100);
    }
    p.xp = xpGiven(save, xp);
    p.levels = payXp(save, xp);
    const coins = coinsOf(save, Math.trunc(Number(game.sim.gold ?? 0) / n));
    p.gold += coins; payGold(save, coins);
    store(save);
    // A run that ends before the chest's time brings no loot home: the card says so, as the solo card does.
    const short = !run.won && run.tick < chestTicks ? `Survive ${surviveFor(chestTicks)} to bring loot home.` : '';
    const paid = line(p);
    if (paid) out.lines.push(paid); else if (!short) out.lines.push('Nothing was paid.');
    if (short) out.lines.push(short);
    return out;
  }
  if (kind === 'siege') {
    const run = game.runner;
    if (!run || !run.is_over()) return null;
    const attack = !!(run.is_attack && run.is_attack());
    const out: Outcome = { title: run.won ? (attack ? 'The walls are taken' : 'The siege is broken') : (attack ? 'The attack failed' : 'The gate has fallen'), won: !!run.won, lines: [] };
    const res = run.result();
    descent?.report?.(!!run.won, res.get('lost'));
    if (!save) return out;
    const sheet = save.sheet, p = nothing(), xc = xpCfg();
    const pool = XpRules.kill_pool(xc, 'grunt', run.enemy_level, false, false);
    let xp = Math.trunc((XpRules.kill_xp(xc, pool, run.enemy_level, sheet.level, 1, game.battle.kill_xp_bonus_percent) * Number(run.kills)) / n);
    if (run.won) {
      const depth = game.battle.chest_depth_of(run.threat);
      const loot = ChestRoller.roll(lootConfig(), gearPool(), depth, run.enemy_level, sheet.archetype, game.seed_value, seat, true, sheet.fighter_stats(), 1, '', 0, [], new G.GDDict(), false, 0, false, new G.GDDict(), game.battle.chest_bonus());
      const got = payLoot(save, loot);
      p.gold += got.gold; p.items = got.items;
      xp += XpRules.chest_xp(xc, run.enemy_level, depth, sheet.level, game.battle.kill_xp_bonus_percent);
    }
    p.xp = xp; p.levels = payXp(save, xp);
    store(save);
    out.lines.push(line(p) || 'Nothing was paid.');
    const lost = Array.from(res.get('lost').keys()).reduce((c: number, k: any) => c + Number(res.get('lost').get(k)), 0);
    if (lost) out.lines.push(`${lost} soldier${lost === 1 ? '' : 's'} lost.`);
    if (res.$has('spoils') && Number(res.get('spoils'))) out.lines.push(`${res.get('spoils')} spoils for the treasury.`);
    return out;
  }
  return null;
}

/** The XP of the kills of a dungeon run that ends without the chest (a fall, or leaving): paid once, whatever came before (`banked` is what was paid). */
export function bankKills(game: any, save: Save | null, seat: number, banked: { xp: number }): { xp: number; levels: number } {
  const r = game?.runner;
  if (!save || !r || r.chest_opened?.[seat]) return { xp: 0, levels: 0 };
  const fresh = Math.trunc(Number(r.xp_of(seat))) - banked.xp;
  if (!(fresh > 0)) return { xp: 0, levels: 0 };
  banked.xp += fresh;
  const levels = payXp(save, fresh);
  store(save);
  return { xp: fresh, levels };
}

/** An Open World outing has no end: what the party earned (XP and coins) is banked when the player leaves. */
export function bankOuting(game: any, save: Save | null, partySize: number, banked: { xp: number; gold: number }): Outcome | null {
  if (!save || !game?.runner) return null;
  const p = nothing();
  p.xp = Math.max(0, Math.trunc(Number(game.runner.xp)) - banked.xp);
  banked.xp += p.xp;
  p.levels = payXp(save, p.xp);
  p.gold = Math.max(0, Math.trunc(Number(game.sim.gold ?? 0) / Math.max(1, partySize)) - banked.gold);
  banked.gold += p.gold;
  payGold(save, p.gold);
  store(save);
  return { title: 'Outing over', won: true, lines: [line(p) || 'Nothing was earned.'] };
}

/** A duel: no pay, only who won. */
export function duelOutcome(winnerSide: number, mySide: number): Outcome {
  return winnerSide < 0 ? { title: 'Draw', won: false, lines: [] } : winnerSide === mySide ? { title: 'You won the duel', won: true, lines: [] } : { title: 'You lost the duel', won: false, lines: [] };
}

/** Interact at a camp's chest in an Open World outing: the player opens their own chest and its loot is paid to them, as the solo outing does it (world_mode.ts openedChest).
 *  '' when no chest is within reach. A chest stays the opener's (the party's state never closes it for the others). */
export function openWorldChest(game: any, save: Save | null, seat: number): string {
  const r = game?.runner;
  const me = r?.players?.[seat];
  if (!r || me === undefined || !r.chest_at) return '';
  const k = r.chest_at(me);
  if (k < 0 || !r.open_chest(k)) return '';
  if (!save) return 'Chest opened.';
  const region = game.map.region, camp = game.map.camps[k], sheet = save.sheet, stats = sheet.fighter_stats();
  const level = game.map.monster_level, seed = region.layout_seed || 1;
  let loot;
  if (camp.$has('god')) loot = WorldLoot.god_chest(region, lootConfig(), gearPool(), level, sheet.archetype, seed, stats, 0, worldPerks(save.chest));
  else {
    let boss = '';
    if (camp.$has('boss')) for (const sp of camp.get('spawns')) if (String(sp.get('rank')) === 'boss') boss = String(sp.get('unit'));
    loot = WorldLoot.camp_chest(region, lootConfig(), gearPool(), level, sheet.archetype, seed, k, !!camp.get('fighter'), stats, camp.$has('boss'), boss, 0, r.is_hard(k), worldPerks(save.chest));
  }
  const shown = (path: string, fallback: string): string => { try { return String(G.res(path)?.display_name || fallback); } catch { return fallback; } };
  if (camp.$has('god')) reportDeed(save, 'god', shown(`res://data/units/${String(region.god.unit)}.tres`, String(region.name)));
  else if (camp.$has('boss')) { const id = String(camp.get('boss')); reportDeed(save, 'boss', shown(`res://data/units/${region.unit_prefix}${id}.tres`, id.replace(/_/g, ' '))); }
  const paid = payLoot(save, loot);
  save.sheet.bump_quest('world_chests');
  store(save);
  return `Chest opened: ${line(paid) || 'empty'}`;
}

/** An Open World outing begins: the quest log counts it (world_mode.ts does the same at its first start). */
export function noteOuting(save: Save | null): void {
  if (!save) return;
  save.sheet.bump_quest('world_outings');
  store(save);
}
