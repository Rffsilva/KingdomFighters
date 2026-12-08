// The Duel Pit against an AI rival, as a client Mode: port of scripts/game/duel_pit.gd's rules (best of three rounds, KO ends a round, the same
// start positions) with the second player replaced by the AI. The rival is a preset's gear and Skills with its stats in proportion to the chosen
// level (the preset is a level-max build), driven by the Brigand's AI profile. Online duels use the rollback session, not this class.
import * as G from "../gd/runtime";
import { CombatSim } from "../sim/combat_sim";
import { FighterState } from "../sim/fighter_state";
import { FighterLoadout } from "../game/fighter_loadout";
import { SimInput } from "../sim/sim_input";
import type { Mode } from "../client/shell";
import type { ClientInput, Snapshot } from "../client/contract";
import { lookOf } from "../client/look";
import { SnapshotBuilder } from "../view/snapshot";
import { loadoutOfPreset } from "./training_room";
import { ResultOverlay } from "./result_overlay";

export const ROUNDS_TO_WIN = 2;
export const START_POS = [new G.V2i(-120, 0), new G.V2i(120, 0)];
export const START_FACING = [0, 4];
/** Ticks the round's result stays up before the next round starts. */
export const END_DELAY = 120;
const STAT_KEYS = ["strength", "intelligence", "dexterity", "spirit", "carry_weight", "vitality"];
const res = (p: string) => G.res(p);

export class DuelMode implements Mode {
  title = "Duel Pit";
  music = "battle";
  pauseEntries?: Mode["pauseEntries"];
  leave?: () => void;
  wins = [0, 0];
  round = 1;
  /** "" while the duel runs, else "won" or "lost". */
  outcome = "";
  /** Index into the catalog's presets, or into `sheets` after them. */
  rivalIndex = 0;
  rivalLevel = 30;
  /** The player's fighter: a preset by default, or a saved character's stats. */
  playerStats: any = null;
  sim: any;
  keys: Record<string, string> = {};
  private builder: SnapshotBuilder;
  private overTicks = -1;
  private banner = "";
  private presets: any[];
  private seed = 1;
  private result = new ResultOverlay();
  /** Leaves the Duel Pit (set by the page): the card's second button. */
  onLeave?: () => void;

  constructor(private nextSeed: () => number = () => (Math.random() * 2 ** 31) | 0) {
    this.presets = res("res://data/training_catalog.tres").presets;
    this.builder = new SnapshotBuilder({
      player: 0,
      look: lookOf,
      keys: this.keys,
      area: () => {
        const c = this.sim.config;
        return { halfWidth: c.arena_half_width, halfHeight: c.arena_half_height, theme: "plain", ambient: 0.9,
          floorTiles: ["terrain/floor_plate_0", "terrain/floor_plate_1", "terrain/floor_plate_2"], floorTint: 0xa89888, walls: [] };
      },
      hint: () => this.hint(),
    });
  }

  get rivalNames(): string[] {
    return this.presets.map((p) => String(p.display_name || "Rival"));
  }
  maxLevel(): number {
    const rules = res("res://data/sim_config.tres").stat_rules;
    return rules ? rules.max_level : 30;
  }

  /** The rival: the preset's gear and Skills, its stats in proportion to the level, driven by the AI. */
  rivalStats(): any {
    const preset = this.presets[this.rivalIndex % this.presets.length];
    const f = res("res://data/fighters/player.tres").$duplicate();
    FighterLoadout.dress(f, preset);
    f.level = this.rivalLevel;
    for (const k of STAT_KEYS) f[k] = Math.trunc((Number(preset[k]) * this.rivalLevel) / this.maxLevel());
    f.ai = res("res://data/fighters/brigand.tres").ai;
    f.team = 1;
    f.refill_on_ko = false;
    return f;
  }

  private newPlayer(): any {
    if (this.playerStats) return this.playerStats.$duplicate();
    const f = res("res://data/fighters/player.tres").$duplicate();
    FighterLoadout.dress(f, res("res://data/presets/barbarian_war_hammer.tres"));
    return f;
  }

  restart(): void {
    this.wins = [0, 0];
    this.round = 1;
    this.outcome = "";
    this.result.hide();
    this.startRound();
  }

  private startRound(): void {
    this.seed = this.nextSeed();
    this.sim = new CombatSim(res("res://data/sim_config.tres"), this.seed);
    const p = this.newPlayer();
    p.refill_on_ko = false;
    this.sim.add_fighter(p, START_POS[0], START_FACING[0]);
    this.sim.add_fighter(this.rivalStats(), START_POS[1], START_FACING[1]);
    this.overTicks = -1;
    this.banner = "";
  }

  /** The card's buttons answer Interact (the pad's A, the key) as well as a click. */
  onInput(inp: ClientInput): void { if (inp.pressed.interact && this.outcome !== "") this.result.press(); }

  step(input: SimInput): void {
    // Under the result card the fighter stands still: moves and blows are not played behind it.
    if (this.outcome !== "") { this.sim.step([new SimInput()]); return; }
    this.sim.step([input]);
    this.checkKo();
  }

  /** A KO ends the round; the first to ROUNDS_TO_WIN takes the duel. */
  private checkKo(): void {
    if (this.overTicks >= 0) {
      if (++this.overTicks === END_DELAY) {
        if (this.wins[0] >= ROUNDS_TO_WIN || this.wins[1] >= ROUNDS_TO_WIN) { this.outcome = this.wins[0] > this.wins[1] ? "won" : "lost"; this.showResult(); }
        else { this.round++; this.startRound(); }
      }
      return;
    }
    const down = this.sim.fighters.map((f: any) => f.status === FighterState.Status.KO);
    if (!down.includes(true)) return;
    this.overTicks = 0;
    if (!down.includes(false)) { this.banner = "Draw"; return; }
    const winner = down[0] ? 1 : 0;
    this.wins[winner]++;
    this.banner = winner === 0 ? `You win round ${this.round}` : `Rival wins round ${this.round}`;
  }

  /** The card at the duel's end: the score, a rematch, the way out. */
  private showResult(): void {
    const won = this.outcome === "won";
    this.result.show(won ? "You win the duel" : "You lose the duel", won, [`${this.wins[0]} - ${this.wins[1]} against ${this.rivalNames[this.rivalIndex % this.presets.length]}, level ${this.rivalLevel}`], [
      { label: "Rematch", run: () => this.restart() },
      ...(this.onLeave ? [{ label: "Leave", run: () => this.onLeave!() }] : []),
    ]);
  }

  private hint(): string {
    if (this.outcome !== "") return "";
    return `${this.banner ? this.banner + "   " : ""}Round ${this.round}   ${this.wins[0]} - ${this.wins[1]}   (first to ${ROUNDS_TO_WIN})`;
  }

  snapshot(): Snapshot { return this.builder.build(this.sim); }
  playerShield(): boolean { return !!this.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.sim.fighters[0].pos; return [p.x / 100, p.y / 100]; }
}
export { loadoutOfPreset };
