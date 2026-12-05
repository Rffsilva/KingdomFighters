import type { ClientInput } from "./contract";
import { facingOf } from "./iso";
import { SimInput } from "../sim/sim_input";

/** The sim's SimInput from what the player pressed this frame. Moves follow the stick (8 directions, like the Godot game). */
export function toSimInput(inp: ClientInput, shield: boolean): SimInput {
  const s = new SimInput();
  s.move_dir = facingOf(inp.moveX, inp.moveY);
  s.normal = inp.pressed.normal;
  s.unique = inp.pressed.unique;
  s.defense_held = shield && inp.held.unique;
  s.dodge = inp.pressed.dodge;
  s.special_1 = inp.pressed.special_1; s.special_2 = inp.pressed.special_2; s.special_3 = inp.pressed.special_3;
  s.special_1_held = inp.held.special_1; s.special_2_held = inp.held.special_2; s.special_3_held = inp.held.special_3;
  s.super_move = inp.pressed.super; s.super_held = inp.held.super;
  return s;
}
