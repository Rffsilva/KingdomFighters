// The floating words over a fighter that are not a plain hit (scripts/game/arena_view.gd `_popup`): the damage of a burn or a poison in its status's
// color, DODGED / IMMUNE / INVULNERABLE, INTERRUPTED, the name of a status that took hold, delayed damage coming due, a hazard's damage. View only.
import { auraColors, lighten } from "../client/marks";
import { STYLE } from "../client/style";

/** The sim events that float words. */
export const POPUPS = new Set(["dot", "evade", "interrupted", "stagger", "status", "hazard"]);
/** How far above the feet the words start (sim units: 56 px of the squashed ground plane). */
export const POPUP_RISE = 4400;

/** The words and color of event `type`, or null (a status that is gone already says nothing). `statusType` maps a status id to its element key. */
export function popupOf(type: string, e: unknown, get: (k: string) => any, sim: any, statusType: (id: string) => string): { text: string; color: number } | null {
  switch (type) {
    case "dot": return { text: `-${get("damage") ?? 0}`, color: auraColors(statusType(String(get("status") ?? "")))[1] };
    case "hazard": return { text: `-${get("damage") ?? 0}`, color: STYLE.health };
    case "stagger": return { text: `-${get("damage") ?? 0}`, color: lighten(STYLE.staggered, 0.3) };
    case "interrupted": return { text: "INTERRUPTED", color: STYLE.grace };
    case "status": {
      const t = sim.fighters[get("target")], id = String(get("status") ?? "");
      const name = t?.status_effect && String(t.status_effect.id) === id ? String(t.status_effect.display_name || id) : id.charAt(0).toUpperCase() + id.slice(1);
      return { text: name.toUpperCase(), color: auraColors(statusType(id))[1] };
    }
    case "evade": {
      const t = sim.fighters[get("target")];
      const text = t && t.parry_immunity_ticks > 0 ? "IMMUNE" : t && t.in_invulnerable_frames?.() ? "INVULNERABLE" : "DODGED";
      return { text, color: STYLE.bone };
    }
  }
  void e;
  return null;
}
