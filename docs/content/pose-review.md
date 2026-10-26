# Pose review (non-attack poses), 2026-10-26

Ricardo asked for a review of how fighters stand, walk, guard, dodge, get hit and fall, leaving attacks out. Screenshots come from the new `poses` mode of `tools/art_shots.gd` (a row per weapon, a column per state: idle, walk, parry, dodge, block hit, hit, KO), rendered by the game's own painter at the front (S) and the side (E):

```
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- poses weapons=staff,spear,greatmaul facing=0 out=poses.png
```

Pictures: `docs/screenshots/animation/` (`poses_long_weapons_side.png`, `poses_long_weapons_front.png`, `poses_short_weapons_side.png`, `poses_short_weapons_front.png`, `poses_presets_front.png`). The side shots crop weapons that reach past the cell; that is the shot, not the game.

## What the screenshots show
1. **Every weapon is carried level, pointing the way the fighter faces** (idle, walk and dodge look the same). From the side, a staff, sceptre, spear, halberd, scythe, spellblade, morning star and greatmaul are horizontal at hip height, like a lance. From the front the same pose points at the camera, so the weapon seems to hang down to the floor. One-handed swords, maces and knives are carried the same way, horizontal at the hip. Cause: one arm pose for every weapon (`GUARD`), turned level by the wrist (`weapon_forward`, `weapon_lift`), then `_grip_shaft` adds more forward lean.
2. **Heads and tips go through the floor from the front**: the greatmaul head, spear and halberd points, the scythe blade, the mace and the Dawnbreaker's morning star hang below the feet line in idle and walk.
3. **Walking looks like standing**: a carried two-hander is gripped by both hands, so the arm swing is overridden and the weapon does not move; the legs and body bob only.
4. **Bows are held across the belly from the front** (and across the neck, level, in dodge and KO); a bow should hang low in the off hand, string to the body.
5. **KO is a tint**: a defeated fighter stays upright in the idle pose with the weapon level in the hand (`arena_view.gd` only tints it `STYLE.ko`). No fall, kneel, drop or lie-down.
6. **Hit is a lean of 3 px and the arms thrown back**: the weapon swings behind and down; there is no flinch of the head or body, and a shield (Barbarian) floats out beside the body, half out of frame at the front.
7. **Parry and block hit** read acceptably: a staff or spear is held across the chest, a maul across the chest at the front, a codex up in front of the face. Weak spots: a bow raised in front of the face like a shield, a sword's parry points the blade up and ahead at the shoulder (a diagonal, not a blade held in front).
8. **Dodge (a tuck)** is one pose for everything: arms to the sides, the weapon swept back and down; for a staff or scythe it points up-forward, for a spear it stays level, for a one-hander it points to the floor behind.
9. **The Penitent Lash lies on the ground** in idle: the chain trails straight along the floor ahead of the fighter for its whole length instead of hanging coiled from the hand.
10. **The Codex disappears in "hit" from the front** (behind the body); otherwise books are the best held items: chest height, open face front.

All of them are entries on [docs/todo.md](../todo.md), "Animation and holding".
