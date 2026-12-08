// The class badge (archetype_badge.gd): an ink disc ringed in the stat colors of the class (half and half for a hybrid), its icon weapon inside.
import { h, icon } from "./dom";
import "./m1.css";

/** `iconName` is a name under art/icons ("weapons/staff"); `ring` the one or two stat colors. */
export function classBadge(iconName: string, ring: string[], size = 44): HTMLElement {
  const ringCss = ring.length > 1 ? `conic-gradient(${ring[0]} 0 50%, ${ring[1]} 50% 100%)` : ring[0] ?? "var(--grace)";
  const b = h("span.badge", { style: { width: `${size}px`, height: `${size}px`, background: ringCss } }, h("span.disc", null, icon(iconName)));
  return b;
}
