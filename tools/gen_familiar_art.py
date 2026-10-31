#!/usr/bin/env python3
"""Renders the familiars (tools/lowpoly/familiars.py) to art/familiars/: one
sheet per look, a row per facing (S, SE, E, NE, N; the game mirrors the
other three) and a column per animation frame. The game tints the pale
models with each Skill's glow (ArenaView._draw_familiar).

    python3 tools/gen_familiar_art.py [look ...]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "lowpoly"))

from PIL import Image  # noqa: E402

import familiars  # noqa: E402
import mesh  # noqa: E402

OUT = os.path.join(HERE, "..", "art", "familiars")
# A cell in screen pixels, and where the model's center lands in it (the
# game reads the same numbers from ArenaView.FAMILIAR_CELL).
CELL = 72
CENTER = (36, 40)
FACINGS = ("S", "SE", "E", "NE", "N")


def sheet(look):
    fn = familiars.LOOKS[look]
    px = CELL * mesh.RES
    out = Image.new("RGBA", (px * familiars.FRAMES, px * len(FACINGS)), (0, 0, 0, 0))
    for row, facing in enumerate(FACINGS):
        for frame in range(familiars.FRAMES):
            img = mesh.render(fn(frame), (CELL, CELL), CENTER, mesh.YAW[facing])
            out.alpha_composite(img, (frame * px, row * px))
    return out


def main(looks):
    os.makedirs(OUT, exist_ok=True)
    for look in looks or familiars.LOOKS:
        sheet(look).save(os.path.join(OUT, look + ".png"), optimize=True)
        print("familiar", look)


if __name__ == "__main__":
    main(sys.argv[1:])
