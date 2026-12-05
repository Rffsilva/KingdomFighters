// Colors from art/style/kingdom.tres (ArtStyle): [glow, core] per element, the archetype accents, the rarity frames.
// Hex numbers are 0xRRGGBB. Hits, projectiles, areas, auras and Skill icons all take their colors from here, never their own.
export type Pair = readonly [number, number];

export const ELEMENT_COLORS: Record<string, Pair> = {
  blunt: [0xc8873a, 0xf2d29a],
  slash: [0xd9dde4, 0xffffff],
  pierce: [0xe8d9b8, 0xffffff],
  arcane: [0x9b5cff, 0xeadcff],
  holy: [0xf2c14e, 0xfff6d8],
  fire: [0xff6a2b, 0xffd27a],
  nature: [0x7fb83a, 0xe2f5b0],
  ice: [0x7fd8e8, 0xf0fdff],
  sacred: [0xe88aa8, 0xfff0f5],
  lightning: [0x6fa8ff, 0xf4f9ff],
  ki: [0x3ec9a7, 0xe6fff8],
  rage: [0xb8323a, 0xf6a48a],
};

/** Older names the client used before the palette: they map to the ArtStyle element. */
const ALIASES: Record<string, string> = { physical: "blunt", frost: "ice", poison: "nature", shadow: "arcane", bolt: "lightning", arrow: "pierce", burst: "blunt" };

export function elementColors(type: string | undefined): Pair {
  const t = type ? (ALIASES[type] ?? type) : "blunt";
  return ELEMENT_COLORS[t] ?? ELEMENT_COLORS.blunt;
}

/** What a physical Skill of rung 2 and up takes from its user's archetype instead of near white. */
export const ARCHETYPE_ACCENTS: Record<string, Pair> = {
  barbarian: [0xb8742c, 0xf4dcae],
  wizard: [0x8a5cf0, 0xe6dcff],
  ranger: [0xd8433c, 0xffe6dc],
  cleric: [0xe8b83e, 0xfff4d0],
  gladiator: [0xc98a3a, 0xffe2b0],
  crusader: [0xf05a22, 0xffe2a8],
  druid: [0x6aa83a, 0xdcf2a6],
  assassin: [0x4c5ed8, 0xdce4ff],
  scholar: [0xd8648e, 0xffe2ec],
  monk: [0xf09a1a, 0xfff0c4],
};

export const RARITY_COLORS = [0x6e6a78, 0x5fa0d8, 0xe8b84a, 0xf08a2e] as const;
export const TIER_PIP = 0xf6e3a8;
