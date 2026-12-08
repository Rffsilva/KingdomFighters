// Ricardo's playtest, 2026-12-08: the Arcane Bolt's beam always pointed east. A Skill's picture follows the facing when there is no free aim.
import { describe, expect, it } from 'vitest';
import { aimAngle } from '../../src/view/snapshot';

describe('the angle of a Skill picture', () => {
  it('follows the facing when the fighter has no free aim', () => {
    expect(aimAngle({ facing: 0 })).toBeCloseTo(0);
    expect(aimAngle({ facing: 2, aim_dir: { x: 0, y: 0 } })).toBeCloseTo(Math.PI / 2); // south, down the screen
    expect(aimAngle({ facing: 4, aim_dir: { x: 0, y: 0 } })).toBeCloseTo(Math.PI);
    expect(aimAngle({ facing: 6 })).toBeCloseTo(1.5 * Math.PI);
  });
  it('uses the free aim when there is one, straight up and down too', () => {
    expect(aimAngle({ facing: 0, aim_dir: { x: 0, y: -100 } })).toBeCloseTo(-Math.PI / 2);
    expect(aimAngle({ facing: 0, aim_dir: { x: -100, y: 0 } })).toBeCloseTo(Math.PI);
  });
});
