/**
 * One tick of a fighter's input as a small integer, so it travels in a few characters and compares with ===
 * (scripts/net/net_input.gd, same bit layout). Bits 0 to 3: move direction + 1 (0 = none), then one bit per button.
 */
export interface SimInput {
  move_dir: number;
  normal?: boolean; unique?: boolean; medium_attack?: boolean; defense?: boolean; defense_held?: boolean; dodge?: boolean;
  special_1?: boolean; special_2?: boolean; super_move?: boolean;
  pick?: number; auto_flags?: number; restock?: boolean; order?: number;
  special_1_held?: boolean; special_2_held?: boolean; super_held?: boolean;
  aim_dir?: number; special_3?: boolean; special_3_held?: boolean; flame?: boolean;
}

export const BUTTONS = ["normal", "unique", "medium_attack", "defense", "defense_held", "dodge", "special_1", "special_2", "super_move"] as const;
export const DIR_BITS = 4;
export const PICK_BITS = 2;
export const AUTO_BITS = 4;
export const AUTO_ALL = 15;
export const RESTOCK_BIT = DIR_BITS + 9 + PICK_BITS + AUTO_BITS;
export const ORDER_SHIFT = RESTOCK_BIT + 1;
export const ORDER_BITS = 2;
export const SKILL_HELD_SHIFT = ORDER_SHIFT + ORDER_BITS;
export const SKILL_HELD = ["special_1_held", "special_2_held", "super_held"] as const;
export const AIM_SHIFT = SKILL_HELD_SHIFT + 3;
export const AIM_BITS = 4;
export const SPECIAL_3_SHIFT = AIM_SHIFT + AIM_BITS;
export const FLAME_BIT = SPECIAL_3_SHIFT + 2;
export const HELD_BIT = DIR_BITS + 4;

const clamp = (v: number, lo: number, hi: number) => Math.min(Math.max(v, lo), hi);

export function pack(input: SimInput | null | undefined): number {
  if (!input) return 0;
  let v = (input.move_dir + 1) & ((1 << DIR_BITS) - 1);
  BUTTONS.forEach((b, i) => {
    if (input[b]) v |= 1 << (DIR_BITS + i);
  });
  v |= clamp(input.pick ?? 0, 0, 3) << (DIR_BITS + BUTTONS.length);
  v |= ((input.auto_flags ?? 0) & AUTO_ALL) << (DIR_BITS + BUTTONS.length + PICK_BITS);
  if (input.restock) v |= 1 << RESTOCK_BIT;
  v |= clamp(input.order ?? 0, 0, (1 << ORDER_BITS) - 1) << ORDER_SHIFT;
  SKILL_HELD.forEach((b, i) => {
    if (input[b]) v |= 1 << (SKILL_HELD_SHIFT + i);
  });
  v |= (((input.aim_dir ?? -1) + 1) & ((1 << AIM_BITS) - 1)) << AIM_SHIFT;
  if (input.special_3) v |= 1 << SPECIAL_3_SHIFT;
  if (input.special_3_held) v |= 1 << (SPECIAL_3_SHIFT + 1);
  if (input.flame) v |= 1 << FLAME_BIT;
  return v;
}

export function unpack(v: number): Required<SimInput> {
  const input: any = {};
  input.move_dir = (v & ((1 << DIR_BITS) - 1)) - 1;
  BUTTONS.forEach((b, i) => (input[b] = ((v >> (DIR_BITS + i)) & 1) === 1));
  input.pick = (v >> (DIR_BITS + BUTTONS.length)) & 3;
  input.auto_flags = (v >> (DIR_BITS + BUTTONS.length + PICK_BITS)) & AUTO_ALL;
  input.restock = ((v >> RESTOCK_BIT) & 1) === 1;
  input.order = (v >> ORDER_SHIFT) & ((1 << ORDER_BITS) - 1);
  SKILL_HELD.forEach((b, i) => (input[b] = ((v >> (SKILL_HELD_SHIFT + i)) & 1) === 1));
  input.aim_dir = ((v >> AIM_SHIFT) & ((1 << AIM_BITS) - 1)) - 1;
  input.special_3 = ((v >> SPECIAL_3_SHIFT) & 1) === 1;
  input.special_3_held = ((v >> (SPECIAL_3_SHIFT + 1)) & 1) === 1;
  input.flame = ((v >> FLAME_BIT) & 1) === 1;
  return input;
}

/** What a fighter is probably still doing when its next input hasn't arrived: keep walking and holding the guard, a press happens once. */
export function predict(last: number): number {
  return (
    last &
    (((1 << DIR_BITS) - 1) | (1 << HELD_BIT) | (AUTO_ALL << (DIR_BITS + BUTTONS.length + PICK_BITS)) |
      (7 << SKILL_HELD_SHIFT) | (((1 << AIM_BITS) - 1) << AIM_SHIFT) | (2 << SPECIAL_3_SHIFT))
  );
}
