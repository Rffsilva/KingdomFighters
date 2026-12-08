// Which gamepad the game reads. Only a pad with the "standard" mapping has the button numbers the game expects (A = 0, B = 1, ...): the first
// standard one wins; a pad with another mapping is read only when no standard pad is connected (its buttons are then a best guess, no remaps).
export function connectedPads(): Gamepad[] {
  const all = typeof navigator !== "undefined" && navigator.getGamepads ? Array.from(navigator.getGamepads()).filter((p): p is Gamepad => !!p && p.connected) : [];
  const std = all.filter((p) => p.mapping === "standard");
  return std.length ? std : all;
}
export const firstPad = (): Gamepad | undefined => connectedPads()[0];
