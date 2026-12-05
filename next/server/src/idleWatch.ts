export const TICKS_PER_MINUTE = 3600;

/**
 * Tells the server when it has been empty long enough to stop (docs/design/server.md, "A server that
 * sleeps"): with nobody connected for `minutes` it says so once and Fly starts the machine again on
 * the next connection. 0 minutes: never.
 */
export class IdleWatch {
  private idleTicks = 0;
  private done = false;
  readonly minutes: number;
  constructor(minutes: number) {
    this.minutes = Math.max(minutes, 0);
  }
  tick(connections: number): boolean {
    if (this.minutes <= 0 || this.done) return false;
    if (connections > 0) {
      this.idleTicks = 0;
      return false;
    }
    this.idleTicks += 1;
    if (this.idleTicks >= this.minutes * TICKS_PER_MINUTE) {
      this.done = true;
      return true;
    }
    return false;
  }
}
