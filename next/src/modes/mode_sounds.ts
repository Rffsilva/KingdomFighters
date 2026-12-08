// The sounds the modes make at their big moments, as the Godot scenes play them (dungeon.gd, survivors.gd, world.gd, courtyard.gd, castle_menu.gd):
// jingles, the boss's track and fall, the chest's sting, the castle's and the work yards' sounds. View side only: a mode tells what happened, the sim never knows.
import { bedFor } from "../client/audio";
import { duckMusic, fall, sfx } from "../client/sfx";
import { bossTrack, landOf, sting, trackNames } from "../client/sound_score";

/** A dungeon's own track (its theme id), the battle track for a theme with none. */
const TRACKS = new Set(trackNames());
export const themeTrack = (themeId: string): string => (TRACKS.has(themeId) ? themeId : "battle");
export { bedFor };

/** The sound of the best piece of a run's loot (ChestReveal.sting_for): by the rarest piece of gear (only gold and jewels: the plainest). */
export const STING_NAMES = ["sting_normal", "sting_uncommon", "sting_rare", "sting_unique"];
export const stingFor = (rarities: number[]): string => STING_NAMES[Math.min(Math.max(rarities.reduce((a, b) => Math.max(a, b), 0), 0), STING_NAMES.length - 1)];
/** The chest cracks and, just after, the sting for the best piece comes in (courtyard.gd _show_next_loot). */
export function chestOpened(rarities: number[], hasGold: boolean): void {
  if (!rarities.length && !hasGold) return;
  sfx("chest_open");
  sfx(stingFor(rarities), 1, 1, 350);
}

/** The sound a raised building makes: castle_build_<family> by what it is made of (castle_menu.gd BUILD_FAMILY). */
const BUILD_FAMILY: Record<string, string> = { keep: "stone", walls: "stone", watchtower: "stone", quarry: "stone", storehouse: "wood", farm: "wood", lumber_camp: "wood", barracks: "iron" };
export const buildSound = (id: string): string => `castle_build_${BUILD_FAMILY[id] ?? "stone"}`;
/** The sound of each work yard's stroke (work_mode.gd SOUNDS), loud when the press was clean. */
export const WORK_SOUNDS: Record<string, string> = { work_farm: "castle_goods", work_lumber: "castle_build_wood", work_quarry: "castle_build_stone", work_build: "castle_build_wood",
  hearth: "castle_goods", work_pond: "castle_goods", work_stall: "gold_pickup", work_bench: "castle_build_stone", work_forge: "castle_build_stone" };
export const CLEAN_PITCH = 1.19, CLEAN_VOLUME = 1.0, PLAIN_VOLUME = 0.75;
export function workStroke(yard: string, clean: boolean): void { sfx(WORK_SOUNDS[yard] ?? "castle_goods", clean ? CLEAN_VOLUME : PLAIN_VOLUME, clean ? CLEAN_PITCH : 1); }

/** What a dungeon floor's events and end sound like: the boss wakes (its own track), the floor clears (the boss's fall sting, the gate), the sand runs out. */
export class DungeonSounds {
  /** The boss's own track while it is awake ("" none): the mode's music asks for it first. */
  boss = "";
  private cleared = false;
  private sandSaid = false;
  constructor(private themeId: string, private deep: boolean) {}
  get theme(): string { return themeTrack(this.themeId); }
  get track(): string { return this.boss || this.theme; }
  read(runner: any, cleared: boolean): void {
    for (const e of runner.events) if (String(e.get("type")) === "boss_wakes") this.boss = bossTrack(String(runner.boss_unit_id()));
    if (this.deep && !this.sandSaid && runner.clock_out() && !cleared) { this.sandSaid = true; sfx("cue_snuff"); }
    if (cleared && !this.cleared) {
      this.cleared = true;
      this.boss = "";
      // The boss fell: silence, one toll, the family's call on this land's own instrument; the track comes back after it.
      if (String(runner.boss_unit_id())) fall(sting(landOf(this.theme)));
      sfx("gate_open");
    }
  }
}

/** A siege's sounds (battle.gd): the horn, the orders, blades on the gate, the waves and the warlord, the gate's groans, the end under a ducked track (defence only here). */
export class BattleSounds {
  private gateHit = -1000; private allyDown = -1000; private warned = 0; private ticks = 0;
  static readonly ORDER_SOUNDS = ["", "siege_order_push", "siege_order_hold", "siege_order_fall"];
  static readonly GATE_WARN_PERCENT = [25, 10];
  static readonly GATE_HIT_GAP = 18;
  static readonly ALLY_DOWN_GAP = 24;
  static readonly ALLY_DOWN_VOLUME = 0.7;
  static readonly END_DUCK = 2.5;
  start(): void { sfx("siege_horn"); }
  order(n: number): void { if (n > 0 && n < BattleSounds.ORDER_SOUNDS.length) sfx(BattleSounds.ORDER_SOUNDS[n]); }
  /** One runner event; `tick` counts the siege's ticks. */
  read(type: string): void {
    this.ticks++;
    if (type === "gate_hit" && this.ticks - this.gateHit >= BattleSounds.GATE_HIT_GAP) { this.gateHit = this.ticks; sfx("siege_gate_hit"); }
    else if (type === "wave") sfx("siege_wave");
    else if (type === "warlord") sfx("siege_horn_enemy");
    else if (type === "ally_down" && this.ticks - this.allyDown >= BattleSounds.ALLY_DOWN_GAP) { this.allyDown = this.ticks; sfx("siege_ally_down", BattleSounds.ALLY_DOWN_VOLUME); }
    else if (type === "final_push") sfx("siege_final_push");
  }
  /** The gate groans once as its strength falls under each of GATE_WARN_PERCENT. */
  gate(milli: number, max: number): void {
    const list = BattleSounds.GATE_WARN_PERCENT;
    if (this.warned >= list.length || max <= 0) return;
    if (milli > 0 && Math.trunc(milli / (max * 10)) < list[this.warned]) { this.warned++; sfx("siege_gate_weak", 0.8 + (0.2 * this.warned) / list.length); }
  }
  end(won: boolean, gateFell: boolean): void {
    duckMusic(BattleSounds.END_DUCK);
    if (won) sfx("siege_won");
    else { if (gateFell) sfx("siege_gate_break"); sfx("siege_lost"); }
  }
}
