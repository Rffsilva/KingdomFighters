// Watches the fighter the HUD follows and tells the one line tips at their moment (scripts/game/tip_tracker.gd, tips.gd): too little Stamina to dodge, a Skill
// that becomes ready, a full Super gauge, a monster that turns on the healer; and keeps the first runs' button legend. View side: it reads the
// sim, never changes it. The Hints switch hides tips and legend (the tip's `takeTip` and the legend check it).
import { PartyRole } from "../game/party_role";
import { SkillSlots } from "../game/skill_slots";
import { FighterState } from "../sim/fighter_state";
import { takeTip, tipShown } from "./guidance";

/** Ticks a tip stays on screen (6 seconds). */
export const SHOW_TICKS = 360;
/** Ticks a state must hold before it counts, so a flicker tells nothing. */
export const SETTLE_TICKS = 30;
/** The first runs of a device show the button legend. */
export const LEGEND_RUNS = 3;
const LEGEND_KEY = "kf.next.legend_left.v1";
const get = (e: any, k: string): any => (e.has ? e.get(k) : e[k]);

export class TipTracker {
  enabled = false;
  /** The line on screen and the ticks it has left. */
  text = "";
  ticks = 0;
  legend = false;
  private low = 0;
  private ready: Record<string, number> = {};
  private told = new Set<string>();
  constructor(private hints: () => boolean) {}

  /** A run starts: decides whether the legend shows (the first LEGEND_RUNS runs of a device, with Hints on; the run is counted). */
  startRun(): void { this.legend = this.enabled && this.hints() && takeLegendRun(); }

  /** One tick of the fight: `me` is the fighter the HUD follows. */
  observe(sim: any, me: number): void {
    if (!this.enabled || !sim || me < 0 || me >= sim.fighters.length) return;
    if (this.ticks > 0 && --this.ticks === 0) this.text = "";
    const f = sim.fighters[me];
    if (f.status === FighterState.Status.KO) return;
    for (const e of sim.events) {
      if (get(e, "type") !== "threat_switch") continue;
      const to = get(e, "to");
      if (to >= 0 && to < sim.fighters.length && PartyRole.role_of(sim.fighters[to].stats) === PartyRole.Role.HEALER) this.tell("monster_healer");
    }
    if (f.stamina_milli < sim.dodge_cost_milli(f)) { if (++this.low >= SETTLE_TICKS) this.tell("no_dodge"); } else this.low = 0;
    for (const slot of SkillSlots.slots(sim, f)) {
      if (slot.get("skill") == null) continue;
      const action = String(slot.get("action"));
      if (slot.get("state") === SkillSlots.State.READY) {
        this.ready[action] = (this.ready[action] ?? 0) + 1;
        if (this.ready[action] >= SETTLE_TICKS) this.tell(action === "super" ? "super_ready" : "skill_ready");
      } else this.ready[action] = 0;
    }
  }

  /** Tells tip `id` unless another is on screen (it waits: the moment is still there next tick, and a tip is only spent when it is shown). */
  private tell(id: string): void {
    if (this.ticks > 0 || this.told.has(id)) return;
    const line = takeTip(id, this.hints());
    if (line) this.show(line);
    // A tip already told stays told: the saved list is not read and parsed again on every tick of the fight (a phone felt it).
    else if (tipShown(id)) this.told.add(id);
  }
  show(line: string): void { this.text = line; this.ticks = SHOW_TICKS; }
}

/** Whether the legend shows in the run that starts now; counts the run. */
export function takeLegendRun(): boolean {
  try {
    const left = Number(localStorage.getItem(LEGEND_KEY) ?? LEGEND_RUNS);
    if (!(left > 0)) return false;
    localStorage.setItem(LEGEND_KEY, String(left - 1));
    return true;
  } catch { return false; }
}
/** The Display page's "Show every tip again": tips told again from the start and the legend back for three runs. */
export function resetTips(): void {
  try { localStorage.removeItem("kf.next.tips.v1"); localStorage.setItem(LEGEND_KEY, String(LEGEND_RUNS)); } catch { /* private mode */ }
}
export const LEGEND_ROWS: [string, string][][] = [
  [["Combo", "normal"], ["Unique", "unique"], ["Dodge", "dodge"]],
  [["Interact", "interact"], ["Super", "super"]],
  [["Special 1", "special_1"], ["Special 2", "special_2"], ["Special 3", "special_3"]],
];
