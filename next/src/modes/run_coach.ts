// The one lesson a run's summary ends on (scripts/game/run_coach.gd, docs/design/guidance.md): counts what the followed fighter did and was
// done to, from the sim's events, and `lesson()` picks the first rule that fits. View side: it reads the sim and never changes it.
import { ActionData } from "../sim/action_data";
import { FighterState } from "../sim/fighter_state";

/** A run shorter than this (30 seconds) teaches nothing. */
export const MIN_TICKS = 1800;
/** Ticks a Super must have been ready, unused, to be called forgotten (10 s). */
export const READY_TICKS = 600;
/** Hits taken before the block, dash and swing rules speak. */
export const MIN_HITS = 8;
/** The share of hits taken mid swing (in percent) that is too many. */
export const SWING_HIT_PERCENT = 50;
/** The share of the run (in percent) spent with too little Stamina to dodge that is too much. */
export const NO_DODGE_PERCENT = 15;

const get = (e: any, k: string): any => (e.has ? e.get(k) : e[k]);

export class RunCoach {
  enabled = false;
  ticks = 0;
  hits_taken = 0;
  hits_while_acting = 0;
  blocks = 0;
  dashes = 0;
  specials_used = 0;
  supers_used = 0;
  super_ready_ticks = 0;
  no_dodge_ticks = 0;
  has_special = false;
  has_super = false;
  private wasActing = false;
  private serial = -1;

  /** One tick of the run for fighter `me`. */
  observe(sim: any, me: number, events: any[] = sim.events): void {
    if (!this.enabled || !sim || me < 0 || me >= sim.fighters.length) return;
    const f = sim.fighters[me];
    this.ticks++;
    for (const e of events) {
      if (get(e, "target") !== me) continue;
      const type = get(e, "type");
      if (type === "hit") { this.hits_taken++; if (this.wasActing) this.hits_while_acting++; }
      else if (type === "block" || type === "parry") this.blocks++; // a guard that holds (a shield) reports "parry", a guard that lets damage through "block"
    }
    const acting = f.status === FighterState.Status.ACTION;
    if (acting && f.action_serial !== this.serial) { this.serial = f.action_serial; this.countAction(f); }
    this.wasActing = acting;
    const supers = [...f.supers()].filter((a: any) => a != null);
    this.has_special = [...f.specials()].some((a: any) => a != null);
    this.has_super = supers.length > 0;
    if (this.has_super && f.super_milli >= sim.super_cost_milli(supers[0], f)) this.super_ready_ticks++;
    if (f.stamina_milli < sim.dodge_cost_milli(f)) this.no_dodge_ticks++;
  }

  private countAction(f: any): void {
    const a = f.action;
    if (!a) return;
    if (a.kind === ActionData.Kind.DODGE) this.dashes++;
    else if ([...f.supers()].includes(a)) this.supers_used++;
    else if (a.is_special) this.specials_used++;
  }

  /** The lesson of the run so far, "" when nothing stands out. */
  lesson(): string {
    if (!this.enabled || this.ticks < MIN_TICKS) return "";
    if (this.has_super && this.supers_used === 0 && this.super_ready_ticks >= READY_TICKS)
      return `You never used your Super, though the gauge could pay for it for ${Math.floor(this.super_ready_ticks / 60)} seconds. Supers protect you while they start.`;
    if (this.hits_taken >= MIN_HITS && this.hits_while_acting * 100 >= this.hits_taken * SWING_HIT_PERCENT)
      return `${this.hits_while_acting} of the ${this.hits_taken} hits you took landed while you were mid attack. An attack commits you: look for the moment the enemy is not about to swing.`;
    // The old line praised a Perfect Block; that reward is gone (2026-12-08): the rule keeps to blocking itself.
    if (this.hits_taken >= MIN_HITS && this.blocks === 0)
      return `You took ${this.hits_taken} hits and never blocked. With a shield, hold the Unique button while a hit lands to block it (a tap strikes); without one, dodge out of the attack.`;
    if (this.hits_taken >= MIN_HITS && this.dashes === 0)
      return `You took ${this.hits_taken} hits and never dashed. The dash makes you hard to hit for a moment: use it to leave an attack, not only to run.`;
    if (this.no_dodge_ticks * 100 >= this.ticks * NO_DODGE_PERCENT)
      return `You had too little Stamina to dodge for ${Math.floor(this.no_dodge_ticks / 60)} seconds. It fills back in eight seconds: spend it on the dodges and Uniques that matter.`;
    if (this.has_special && this.specials_used === 0)
      return "You never used a Special. They cost Mana, which your Combo and Unique hits fill: they are the moves a build is made around.";
    if (this.hits_taken <= 2) return `A clean run: you took only ${this.hits_taken} hit${this.hits_taken === 1 ? "" : "s"}. Keep fighting like this.`;
    return "";
  }
}
