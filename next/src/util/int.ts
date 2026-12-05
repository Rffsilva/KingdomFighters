// Integer helpers shared by the whole port. GDScript ints are 64-bit and "/" truncates toward zero; JS numbers are exact up to 2^53.
/** Integer division that truncates toward zero, like GDScript's `/` on ints. */
export const div = (a: number, b: number): number => Math.trunc(a / b);
/** GDScript posmod: the remainder that is never negative for a positive b. */
export const posmod = (a: number, b: number): number => ((a % b) + b) % b;
/** GDScript clampi. */
export const clampi = (v: number, lo: number, hi: number): number => (v < lo ? lo : v > hi ? hi : v);
export const isqrt = (n: number): number => {
  if (n < 2) return n;
  let x = n;
  let y = div(x + 1, 2);
  while (y < x) {
    x = y;
    y = div(x + div(n, x), 2);
  }
  return x;
};
