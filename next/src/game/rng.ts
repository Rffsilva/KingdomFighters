// Godot's RandomNumberGenerator (PCG32): seed, state, randi and randi_range match Godot exactly (checked against its output).
const M = (1n << 64n) - 1n;
const MUL = 6364136223846793005n;
const DEFAULT_INC = 1442695040888963407n;
export class RandomNumberGenerator {
  state_ = 0n;
  inc = DEFAULT_INC;
  seed_ = 0n;
  get seed(): any { return BigInt.asIntN(64, this.seed_); }
  set seed(s: any) {
    this.seed_ = BigInt.asUintN(64, BigInt(s));
    this.state_ = 0n;
    this.inc = ((DEFAULT_INC << 1n) | 1n) & M; // pcg32_srandom_r(initseq = current_inc)
    this.rand();
    this.state_ = (this.state_ + this.seed_) & M;
    this.rand();
  }
  /** The 64-bit state: a BigInt (a JS number cannot hold it); a saved number is read too. */
  get state(): any { return BigInt.asIntN(64, this.state_); }
  set state(s: any) { this.state_ = BigInt.asUintN(64, BigInt(s)); }
  rand(): number {
    const old = this.state_;
    this.state_ = (old * MUL + this.inc) & M;
    const xs = Number((((old >> 18n) ^ old) >> 27n) & 0xffffffffn);
    const rot = Number(old >> 59n);
    return ((xs >>> rot) | (xs << ((-rot) & 31))) >>> 0;
  }
  randi(): number { return this.rand(); }
  randi_range(a: number, b: number): number {
    if (a === b) return a;
    const lo = Math.min(a, b), hi = Math.max(a, b);
    const bound = hi - lo + 1;
    const threshold = ((0x100000000 - bound) >>> 0) % bound;
    for (;;) {
      const r = this.rand();
      if (r >= threshold) return (r % bound) + lo;
    }
  }
  randf(): number { throw new Error('RandomNumberGenerator.randf is not ported (the game uses randi and randi_range)'); }
  $randi(): number { return this.randi(); }
  $randi_range(a: number, b: number): number { return this.randi_range(a, b); }
  $randf(): number { return this.randf(); }
}
