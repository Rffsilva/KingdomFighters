#!/usr/bin/env python3
"""Turns the step into a strike from a drawing trick into real movement (2026-10-28, Ricardo: a move
that moves you forward keeps the new position, it does not snap back).

A move's hitbox reaches further than its weapon, hand or foot is drawn. The drawing used to step the
fighter ahead to cover the gap and ease back afterwards. Now the move itself carries the step: the
fighter's `move_distance` grows by the gap and the hitbox's `reach` shrinks by the same, so the
farthest point the hit covers is where it was and the drawn weapon reaches the (shorter) hitbox.

Input: the drawn tips from `godot --headless --path . --script res://tools/dump_strike_tips.gd -- out=tips.json`.
    python3 tools/gen_strike_steps.py tips.json [--dry]
Run it once on committed moves (a second run finds nothing left to move, it is idempotent: the gap is
measured against the hitbox that is there).
"""
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BODY_RADIUS = 24          # data/fighters/player.tres
TARGET_PERCENT = 90       # the drawn head reaches this much of the hitbox's far end
MAX_STEP = 80             # the most a move adds
MIN_REACH = 4             # the hitbox keeps at least this much beyond the body
MIN_STARTUP = 2
CASTER_HEAVY = ("wand", "staff")
SPEED = 10                # px per tick of added movement, at most


def edit(path, tip):
    text = path.read_text()
    head, body = text.split("[resource]\n", 1)
    f = dict(l.split(" = ", 1) for l in body.rstrip("\n").split("\n"))
    g = lambda k, d=0: int(f.get(k, str(d)))
    reach, move = g("reach"), g("move_distance")
    if move < 0 or "projectile" in f or "training_dummy" in str(path):
        return None
    if g("startup") <= MIN_STARTUP or path.parent.name in CASTER_HEAVY and path.name == "heavy.tres":
        return None   # no time to step in; a caster's blast stays where the caster stands
    box = BODY_RADIUS + reach
    wanted = math.ceil(tip * 100 / TARGET_PERCENT)
    extra = min(box - wanted, MAX_STEP, max(0, reach - MIN_REACH))
    if extra <= 2:
        return None
    startup = g("startup")
    start = g("move_start") if move > 0 else 0
    frames = g("move_frames", 1) if move > 0 else 1
    room = max(1, startup - start)
    if move > 0 and start + frames > startup:
        room = frames   # a move that already glides past its startup keeps its frames
    if move > 0 and start + frames > startup:
        # A glide through the active frames already carries the fighter: the box just shrinks to the drawn tip.
        f["reach"] = str(reach - extra)
        path.write_text(head + "[resource]\n" + "\n".join("%s = %s" % kv for kv in f.items()) + "\n")
        return reach, reach - extra, move, move, frames
    extra = min(extra, SPEED * room - move)
    if extra <= 2:
        return None
    new_move = move + extra
    frames = min(max(frames, math.ceil(new_move / SPEED)), room)
    f["reach"] = str(reach - extra)
    f["move_distance"] = str(new_move)
    f["move_start"] = str(start)
    f["move_frames"] = str(frames)
    f["stop_in_range"] = "true"
    path.write_text(head + "[resource]\n" + "\n".join("%s = %s" % kv for kv in f.items()) + "\n")
    return reach, reach - extra, move, new_move, frames


def main():
    tips = json.loads(Path(sys.argv[1]).read_text())
    dry = "--dry" in sys.argv
    changed = 0
    for res, tip in sorted(tips.items()):
        path = ROOT / res.replace("res://", "")
        before = path.read_text() if dry else None
        r = edit(path, tip)
        if r:
            changed += 1
            print("%-60s tip %3d  reach %3d -> %3d  move %3d -> %3d over %d" % (res[11:], tip, r[0], r[1], r[2], r[3], r[4]))
        if dry and before is not None:
            path.write_text(before)
    print(changed, "moves changed")


main()
