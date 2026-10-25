"""Before/after sheets of the gear tiers' weapons: one sheet per archetype,
a row per weapon family, the 4 tiers side by side (tier 2 is the family id).

    python3 tools/weapon_tier_sheet.py out_dir [archetype ...]
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "lowpoly"))
sys.path.insert(0, str(HERE))

from PIL import Image, ImageDraw  # noqa: E402

import weapons as W  # noqa: E402
from mesh import render  # noqa: E402
from gen_gear_tiers import ARCHETYPES  # noqa: E402

BG = (38, 36, 44, 255)


def sprite(name):
    if name in W.GLOVES:
        import gen_lowpoly_art as G
        import human as H
        layers = G.render_arm(W.GLOVES[name]() + H.base_arm().holdout())
        img = Image.new("RGBA", layers[""].size, (0, 0, 0, 0))
        for key in sorted(layers, key=lambda k: k == ""):
            img.alpha_composite(layers[key])
        return img
    fn, (w, h), centered = W.WEAPONS[name]
    m = fn()
    if name in W.SHIELDS:
        m = m.rot("z", 10)
    elif name in W.BOOKS:
        m = m.rot("z", 8)
    elif not centered:
        m = m.rot("z", W.TURN).rot("x", -14)
    anchor = (w / 2, h / 2) if centered else (w / 2, 2)
    img = render(m, (w, h), anchor, flat=True)
    if name in W.HEADS:
        # A dangling weapon: its handle, with the head drawn under it.
        hfn, (hw, hh) = W.HEADS[name]
        head = render(hfn().rot("z", W.TURN).rot("x", -14), (hw, hh), (hw / 2, hh / 2), flat=True)
        k = img.width // w
        full = Image.new("RGBA", (max(w, hw) * k, (h + hh + 2) * k), (0, 0, 0, 0))
        full.alpha_composite(img, ((full.width - img.width) // 2, 0))
        full.alpha_composite(head, ((full.width - head.width) // 2, (h + 2) * k - 4 * k))
        img = full
    return img


def sheet(arch):
    spec = ARCHETYPES[arch]
    cells = []
    for family, tiers in spec["weapons"]:
        ids = [tiers[0][0], family] + [t[0] for t in tiers[1:]]
        ids = [i for i in ids]
        cells.append([(i, sprite(i) if i in W.WEAPONS or i in W.GLOVES else None) for i in ids])
    cw = max((s.width for r in cells for _, s in r if s), default=100) + 20
    ch = max((s.height for r in cells for _, s in r if s), default=100) + 36
    img = Image.new("RGBA", (cw * 4, ch * len(cells)), BG)
    d = ImageDraw.Draw(img)
    for y, row in enumerate(cells):
        for x, (name, s) in enumerate(row):
            if s:
                img.alpha_composite(s, (x * cw + (cw - s.width) // 2, y * ch + 22))
            d.text((x * cw + 6, y * ch + 6), "T%d %s" % (x + 1, name), fill=(230, 230, 230, 255))
    return img


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for a in sys.argv[2:] or ARCHETYPES:
        sheet(a).save(out / ("%s.png" % a))
        print(a)
