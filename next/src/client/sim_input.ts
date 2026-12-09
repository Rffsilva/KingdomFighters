import type { ClientInput } from "./contract";
import { facingOf } from "./iso";
import { SimInput } from "../sim/sim_input";

/** The account's Combat options mask (AutoFlags) every tick's input carries; the Shell sets it from the settings. Defend and Dodge have no bit. */
export const combatOptions = { mask: 0 };

/** The sim's SimInput from what the player pressed this frame. Moves follow the stick (8 directions, like the Godot game). */
/** The Unique button's hold goes to the sim for every weapon: a shield's Block holds it, and so do the held signature Uniques (a beam, a flurry, verses). */
export function toSimInput(inp: ClientInput, _shield: boolean): SimInput {
  const s = new SimInput();
  s.move_dir = facingOf(inp.moveX, inp.moveY);
  s.normal = inp.pressed.normal;
  s.unique = inp.pressed.unique;
  s.defense_held = inp.held.unique;
  s.dodge = inp.pressed.dodge;
  s.special_1 = inp.pressed.special_1; s.special_2 = inp.pressed.special_2; s.special_3 = inp.pressed.special_3;
  s.special_1_held = inp.held.special_1; s.special_2_held = inp.held.special_2; s.special_3_held = inp.held.special_3;
  s.super_move = inp.pressed.super; s.super_held = inp.held.super;
  s.auto_flags = combatOptions.mask; // AutoCombat.fill in the sim fires the automated kinds while an enemy is in range; a press of an automated kind does nothing
  return s;
}
