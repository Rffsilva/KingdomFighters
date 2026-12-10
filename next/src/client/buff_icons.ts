// The icons of a buff's effects (port of scripts/game/buff_icons.gd): one icon per effect, tinted by the ArtStyle's buff_icon_colors, with
// one to three arrows for its tier (up for a boost, down for a drawback). The SVGs (art/ui/buffs/, white on clear) are small enough to
// ship inside the code, so the HUD needs no pack for them.
import { Sprite, Texture } from "pixi.js";

export const BUFF_SVG: Record<string, string> = {"poise": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"32\" height=\"32\" viewBox=\"0 0 32 32\"><path d=\"M16 2 L28 6 V15 C28 23 22 28 16 30 C10 28 4 23 4 15 V6 Z\" fill=\"#fff\"/><path d=\"M16 7 L23 9.5 V15 C23 20 20 23 16 25 Z\" fill=\"#000\" fill-opacity=\"0.35\"/></svg>", "move_speed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"32\" height=\"32\" viewBox=\"0 0 32 32\"><path d=\"M11 4 H19 V17 L28 21 V27 H8 V21 Z\" fill=\"#fff\"/><rect x=\"1\" y=\"9\" width=\"7\" height=\"2.5\" rx=\"1\" fill=\"#fff\"/><rect x=\"2\" y=\"14\" width=\"6\" height=\"2.5\" rx=\"1\" fill=\"#fff\"/><rect x=\"3\" y=\"19\" width=\"5\" height=\"2.5\" rx=\"1\" fill=\"#fff\"/></svg>", "action_speed": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"32\" height=\"32\" viewBox=\"0 0 32 32\"><path d=\"M7 3 H25 V6 C25 11 19 13 19 16 C19 19 25 21 25 26 V29 H7 V26 C7 21 13 19 13 16 C13 13 7 11 7 6 Z\" fill=\"#fff\"/><path d=\"M11 25 C11 22 16 20 16 20 C16 20 21 22 21 25 Z\" fill=\"#000\" fill-opacity=\"0.35\"/></svg>", "hit_damage": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"32\" height=\"32\" viewBox=\"0 0 32 32\"><path d=\"M19 1 L6 18 H14 L11 31 L26 12 H18 Z\" fill=\"#fff\"/></svg>", "stamina": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"32\" height=\"32\" viewBox=\"0 0 32 32\"><path d=\"M4 10 H20 A4 4 0 1 0 16 6\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3.5\" stroke-linecap=\"round\"/><path d=\"M2 17 H26 A4 4 0 1 1 22 21\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3.5\" stroke-linecap=\"round\"/><path d=\"M6 24 H14\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3.5\" stroke-linecap=\"round\"/></svg>", "mana": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"32\" height=\"32\" viewBox=\"0 0 32 32\"><path d=\"M16 2 C16 2 6 14 6 20 A10 10 0 0 0 26 20 C26 14 16 2 16 2 Z\" fill=\"#fff\"/><path d=\"M11 20 A5 5 0 0 0 16 25\" fill=\"none\" stroke=\"#000\" stroke-opacity=\"0.35\" stroke-width=\"2.5\" stroke-linecap=\"round\"/></svg>", "arrow": "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"32\" height=\"32\" viewBox=\"0 0 32 32\"><path d=\"M16 6 L28 20 H21 V26 H11 V20 H4 Z\" fill=\"#fff\"/></svg>"};

/** BuffTiers.Effect order: the icon, the ArtStyle color key, the name. */
export const BUFF_EFFECTS: { icon: string; color: number; name: string }[] = [
  { icon: "poise", color: 0xe8b84a, name: "Poise" },
  { icon: "move_speed", color: 0xecdfc4, name: "Movement speed" },
  { icon: "action_speed", color: 0x8fd3e8, name: "Attack speed" },
  { icon: "hit_damage", color: 0x6fa8ff, name: "Bonus damage on hit" },
  { icon: "stamina", color: 0x8fc25e, name: "Stamina refill" },
  { icon: "mana", color: 0x6f9ef0, name: "Faster Mana refill" },
];
export const BUFF_UP = 0xe8b84a, BUFF_DOWN = 0xd0464e;

const cache = new Map<string, Texture>();
const loading = new Set<string>();

/** The icon's texture once its SVG has been drawn (EMPTY until then). */
export function buffTexture(key: string): Texture {
  const hit = cache.get(key);
  if (hit) return hit;
  if (!loading.has(key) && BUFF_SVG[key] && typeof Image !== "undefined") {
    loading.add(key);
    const img = new Image();
    img.onload = () => {
      const c = document.createElement("canvas");
      c.width = c.height = 64;
      c.getContext("2d")!.drawImage(img, 0, 0, 64, 64);
      cache.set(key, Texture.from(c));
    };
    img.src = "data:image/svg+xml;utf8," + encodeURIComponent(BUFF_SVG[key]);
  }
  return Texture.EMPTY;
}

export interface BuffRef { effect: number; tier: number }

