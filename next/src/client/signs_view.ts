// The shared castle's signs as things the courtyard scene draws (docs/design/shared-castle.md): each sign a prop whose picture is drawn in code
// (sign_art.ts) and registered under a name that says its state, each member at work a still figure with a name plate over it.
import type { FighterView, PropView } from "./contract";
import type { CastleSigns } from "../modes/castle_signs";
import { npcParts } from "./courtyard_view";
import { FOOT, namePlate, signArt, signKey } from "./sign_art";

/** Registers a picture under a name (the renderer's assets); absent in tests, where only the names matter. */
export type Register = { has: (name: string) => boolean; add: (name: string, canvas: HTMLCanvasElement) => void } | null;

/** Stores and racks are drawn a little larger than their canvas: they stand beside yards whose own art is big. */
const SCALE: Record<string, number> = { sacks: 1.3, logs: 1.3, stone: 1.3, crates: 1.25, fish: 1.15, kits: 1.1, steel: 1.2, muster: 1.25, order: 1.15, board: 1.15, feast: 1.25 };

const hash = (s: string): number => { let h = 2166136261; for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619); return h >>> 0; };

/** A member at work as a plain castle hand: the base human in work clothes, told apart by tones picked from the member's key. */
function workerLook(member: string): any {
  const h = hash(member);
  return { look: { sex: h & 1, skin: (h >> 1) % 5, clothes_color: (h >> 4) % 6, face: (h >> 7) % 3, hair: (h >> 9) % 4, hair_color: (h >> 12) % 5, eye_color: (h >> 15) % 4 }, armor: {} };
}

export function signViews(cs: CastleSigns, reg: Register): { props: PropView[]; figures: FighterView[] } {
  const props: PropView[] = [], figures: FighterView[] = [];
  const make = (name: string, draw: () => HTMLCanvasElement) => { if (reg && !reg.has(name)) reg.add(name, draw()); };
  cs.signs.forEach((s, i) => {
    const name = signKey(s);
    make(name, () => signArt(s));
    const lit = s.kind === "trophy" && s.shape === "mark" ? { radius: 120, color: 0xe8b84a, intensity: 0.6 } : undefined;
    props.push({ id: 20000 + i, x: s.x * 100, y: s.y * 100, texture: name, anchor: [0.5, FOOT], light: lit, scale: SCALE[s.kind] ?? 1 });
  });
  cs.workers.forEach((w, i) => {
    figures.push({ id: 3000 + i, x: w.x * 100, y: w.y * 100, z: 0, facing: 6, faction: "npc", name: w.name, parts: npcParts(workerLook(w.member)), size: 1, radius: 14, moving: false, speed: 0, hp: 1, maxHp: 1, flags: {} });
    const plate = `sign/name_${w.shift ? "s" : "w"}_${w.name}`;
    make(plate, () => namePlate(w.name, w.shift));
    props.push({ id: 21000 + i, x: w.x * 100, y: w.y * 100 + 2, texture: plate, anchor: [0.5, FOOT] });
  });
  return { props, figures };
}
