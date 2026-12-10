// The class badge (archetype_badge.gd): an ink disc ringed in the stat colors of the class (half and half for a hybrid), its icon weapon inside.
import { h, icon } from "./dom";
import "./m1.css";

/** `iconName` is a name under art/icons ("weapons/staff"); `ring` the one or two stat colors. */
export function classBadge(iconName: string, ring: string[], size = 44): HTMLElement {
  const ringCss = ring.length > 1 ? `conic-gradient(${ring[0]} 0 50%, ${ring[1]} 50% 100%)` : ring[0] ?? "var(--grace)";
  const b = h("span.badge", { style: { width: `${size}px`, height: `${size}px`, background: ringCss } }, h("span.disc", null, icon(iconName)));
  return b;
}

/** The stat colors of each class's ring (StatMarks.COLORS: Strength, Intelligence, Agility, Spirit); a hybrid has two. */
const STAT = { str: "#d2504f", int: "#4a7fd0", pre: "#6fbf5a", spi: "#e8b84a" };
export const CLASS_RING: Record<string, string[]> = {
  barbarian: [STAT.str], wizard: [STAT.int], ranger: [STAT.pre], cleric: [STAT.spi],
  gladiator: [STAT.str, STAT.pre], crusader: [STAT.str, STAT.spi], druid: [STAT.str, STAT.int],
  assassin: [STAT.int, STAT.pre], scholar: [STAT.int, STAT.spi], monk: [STAT.pre, STAT.spi],
};
/** A class badge from a picture URL (the launcher's roster, where the art base is its own). */
export function classBadgeUrl(url: string, classId: string, size = 40): HTMLElement {
  const ring = CLASS_RING[classId] ?? ["#e8b84a"];
  const bg = ring.length > 1 ? `conic-gradient(${ring[0]} 0 50%, ${ring[1]} 50% 100%)` : ring[0];
  return h("span.badge", { style: { width: `${size}px`, height: `${size}px`, background: bg }, title: classId }, h("span.disc", null, h("img.ic", { src: url, alt: "", draggable: "false", onerror: "this.style.visibility='hidden'" })));
}
