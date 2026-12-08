// The look as data: the palette from art/style/kingdom.tres (ArtStyle), so painters never hard-code colors.
// Hex numbers are 0xRRGGBB. The lead's data exporter will replace this file with generated JSON later; keep names equal to ArtStyle's.
export const STYLE = {
  ink: 0x1a1418,
  voidColor: 0x120f16,
  stoneDark: 0x221d27,
  stone: 0x29232e,
  stoneLight: 0x302935,
  grace: 0xe8b84a,
  graceDark: 0x8c6a2c,
  gracePale: 0xf6e3a8,
  bone: 0xecdfc4,
  health: 0xb8323a,
  mana: 0x4a7fd0,
  barrier: 0xb9a6f2,
  staggered: 0x9a9298,
  telegraph: 0xdb332e,
  hitboxStartup: 0xe8b84a,
  flash: 0xfff3dc,
  familiarGlow: 0x8fe3ff,
  iconBack: 0x373040,
  iconShelf: 0x463e52,
  /** ArtStyle: team ring colors (the player's gold, everyone else's red), iron frames, hunter's mark, hyperarmor sheen, parry, party seat colors, the fallen. */
  team: [0xe8b84a, 0xb8323a] as readonly number[],
  iron: 0x5a5c66,
  /** ArtStyle moss and dirt (the rest room's and the trap room's floor tint). */
  moss: 0x3d4a2e, dirt: 0x4b3c2d,
  mark: 0xffd23f, markCore: 0xff3b30,
  hyperarmor: 0xc9d2dc, hyperarmorRim: 0xff8a3d,
  parry: 0x8fd3e8,
  stamina: 0x6f9a4a,
  ko: 0x4a4450,
  moltColors: [0x9e1a0f, 0xff9e33] as readonly number[],
  rarity: [0x6e6a78, 0x5fa0d8, 0xe8b84a, 0xf08a2e],
  /** One light for the whole world: shadows fall along this screen direction (right, toward the camera). */
  shadowDir: [0.7, 0.2] as const,
  shadowAlpha: 0.6,
  /** Element colors for effects (art-style.md). */
  element: { physical: 0xe8dcc0, fire: 0xff8a3d, frost: 0x8fd3e8, holy: 0xf6e3a8, arcane: 0xa66cff, poison: 0x7ac04a, shadow: 0x6a4a8a, lightning: 0xfff07a },
} as const;

export const Y_SCALE = 0.8; // the isometric squash, arena_view.gd Y_SCALE
export const ART_SCALE = 1 / 3; // art is rendered at 3x and drawn at rig.art_scale 0.3333
