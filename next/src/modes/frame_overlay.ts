// The Training Room's frame overlays (scripts/game/arena_view.gd `_state_text`, `_status_text` and the non-plain HUD, F12): the tick, what each fighter is
// doing with its frame phase (SF / AF / RF with the move's frame data), hit and block stun, the dummy's AI mode and intent or the frames to its next
// attack, and its rank. View only: it reads the sim. The text builders are pure and tested; `FrameOverlay` shows them as two notes over the canvas.
import { EnemyAi } from "../sim/enemy_ai";
import { FighterState } from "../sim/fighter_state";
import { FighterStats } from "../sim/fighter_stats";

const cap = (s: string): string => s.charAt(0).toUpperCase() + s.slice(1).toLowerCase();
const RANKS = Object.keys(FighterStats.Rank);
const MODES = Object.keys(EnemyAi.Mode);

/** "Strike   SF 3/8   (8 / 4 / 12)": what the fighter is doing, as the old HUD says it. */
export function stateText(f: any, resetKey = "Backspace"): string {
  switch (f.status) {
    case FighterState.Status.KO: return `DEFEATED  (reset: ${resetKey})`;
    case FighterState.Status.HITSTUN: return `HITSTUN  ${f.stun_ticks}`;
    case FighterState.Status.BLOCKSTUN: return `BLOCKSTUN  ${f.stun_ticks}`;
    case FighterState.Status.ACTION: {
      const a = f.action, t = f.action_tick;
      if (!a) break;
      const phase = f.phase();
      const phaseText = phase === FighterState.Phase.STARTUP ? `SF ${t + 1}/${a.startup}` : phase === FighterState.Phase.ACTIVE ? `AF ${t - a.startup + 1}/${a.active}` : `RF ${t - a.startup - a.active + 1}/${a.recovery}`;
      return `${a.display_name || a.id}   ${phaseText}   (${a.frame_data_text()})`;
    }
  }
  return "Free";
}
/** The state with IMMUNE while a parry immunity runs (the HOLD of a weapon pose is the painter's, not here). */
export function statusText(f: any, resetKey?: string): string {
  let text = stateText(f, resetKey);
  if (f.parry_immunity_ticks > 0 && f.status !== FighterState.Status.BLOCKSTUN) text += `   IMMUNE ${f.parry_immunity_ticks}`;
  return text;
}
/** The dummy's second line: the AI's mode (and what it goes for), or the frames to its next attack, or "". */
export function aiLine(sim: any, dummy: any): string {
  if (dummy.stats.ai) {
    let text = `AI: ${cap(String(MODES[dummy.ai_mode] ?? ""))}`;
    if (dummy.ai_intent) text += `  (going for ${dummy.ai_intent.display_name})`;
    return text;
  }
  const interval = Number(dummy.stats.ai_attack_interval);
  return interval > 0 ? `Next attack in ${interval - 1 - (sim.tick % interval)} frames` : "";
}
export const rankLine = (dummy: any): string => `Rank: ${cap(String(RANKS[dummy.stats.effective_rank()] ?? ""))}`;
/** "Tick 120   FRAME BY FRAME  (step: ])". */
export function headerLine(sim: any, frameByFrame: boolean, stepKey: string): string {
  return `Tick ${sim.tick}` + (frameByFrame ? `   FRAME BY FRAME  (step: ${stepKey || "the Step key"})` : "");
}

export class FrameOverlay {
  private el: HTMLElement | null = null;
  on = true;
  update(sim: any, o: { frameByFrame: boolean; stepKey: string; resetKey: string }): void {
    if (typeof document === "undefined") return;
    if (!this.el) {
      this.el = document.createElement("div");
      this.el.dataset.frames = "1";
      this.el.style.cssText = "position:fixed;left:14px;top:12px;z-index:5;pointer-events:none;font:15px Inter,sans-serif;color:#ecdfc4;text-shadow:0 1px 3px #000,0 0 6px #000;white-space:pre;line-height:1.5";
      document.body.appendChild(this.el);
    }
    this.el.style.display = this.on ? "block" : "none";
    const me = sim.fighters[0], dummy = sim.fighters[1];
    if (!me || !dummy) return;
    const lines = [headerLine(sim, o.frameByFrame, o.stepKey), `You: ${statusText(me, o.resetKey)}`, `Dummy: ${statusText(dummy, o.resetKey)}`, aiLine(sim, dummy), rankLine(dummy)].filter(Boolean);
    this.el.textContent = lines.join("\n");
  }
}
