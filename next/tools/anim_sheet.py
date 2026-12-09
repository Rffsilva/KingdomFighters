"""Joins the frames tools/anim_strip.mjs wrote into one sheet: a row per move, a label at the left.
   python3 tools/anim_sheet.py <dir of frames> [out.png]"""
import re, sys, glob, os
from PIL import Image, ImageDraw
src = sys.argv[1]; out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(src, "sheet.png")
rows = {}
for p in sorted(glob.glob(os.path.join(src, "*_*.png"))):
    m = re.match(r"(.+)_(\d+)\.png$", os.path.basename(p))
    if m: rows.setdefault(m.group(1), []).append((int(m.group(2)), p))
if not rows: sys.exit("no frames in " + src)
first = Image.open(next(iter(rows.values()))[0][1]); cw, ch = first.size
n = max(len(v) for v in rows.values())
sheet = Image.new("RGB", (cw * n, ch * len(rows)), (20, 16, 22)); d = ImageDraw.Draw(sheet)
for r, (name, cells) in enumerate(rows.items()):
    for k, p in sorted(cells): sheet.paste(Image.open(p).convert("RGB"), (k * cw, r * ch))
    d.text((6, r * ch + 4), name, fill=(246, 227, 168))
sheet.save(out); print(out, sheet.size)
