# Bug batch 4, bundle B (what a fight shows and sounds like)

1. In Survivor, the Open World, Battles and Online the boss bar lost its phase notches, portrait, Ward, Molt scales and a god's trim, and could list a boss twice or a far-off one under it. It now keeps the full bar of the boss in reach and lists only other bosses in reach. (src/modes/mode_kit.ts, src/view/snapshot.ts)
2. A Skill on cooldown with enough Mana was washed blue like "not enough Mana". The blue shows only when Mana is short. (src/client/hud.ts)
3. Dodge pips were always two, so a third charge never showed. They follow the charges. (src/client/hud.ts)
4. Party mates and sworn allies had the red enemy ring at their feet, and a player in another seat had red under himself. The ring is gold for you and your side, red for the rest. (src/client/marks.ts)

## For others
- src/client/interp.ts (not in my bundle): JUMP is 400 px, so a teleport shorter than that (a boss blink, a Wizard blink) is drawn sliding for one frame on 120 Hz screens; and `prevSnap` in shell.ts is kept across `mode.restart()`, so the first frame after a restart blends from the old run's positions when they are within 400 px.
- src/client/shell.ts: with more than one sim step in a frame, only the last step's `sim.events` reach the sound pass (hits of the earlier steps are silent).

## Not checked
- Full 30-tick HUD vs sim comparison over a floor for three classes (the HUD reads the sim through one builder; only spot checks done), Survivor boss floors past the first level-up card, boss music over the result card in the browser, gear layers per class and facing.
