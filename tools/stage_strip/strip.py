#!/usr/bin/env python3
"""Stitch play_script shots into a strip: one row per run (before, after, ...), 8 frames, cropped round the fight.

usage: strip.py <skill> <out.png> <label>=<dir> [<label>=<dir> ...] [crop=x,y,w,h] [scale=0.62]
Also used by stage_strip.py (`stitch`). Shots are named NN_<skill>_<k>.png by tools/play_script.gd.
"""
import glob
import os
import sys

from PIL import Image, ImageDraw

FRAMES = 8
GAP = 4
BAND = 22
BACK = (18, 15, 22)
TEXT = (240, 226, 190)


def shots_of(skill, d):
    files = glob.glob(os.path.join(d, "*_%s_[0-9]*.png" % skill))
    files = [f for f in files if os.path.basename(f).split("_", 1)[1].rsplit("_", 1)[0] == skill]
    return sorted(files, key=lambda p: int(p.rsplit("_", 1)[1][:-4]))


def stitch(skill, out, rows, crop=(300, 40, 680, 560), scale=0.62):
    x, y, w, h = crop
    fw, fh = int(w * scale), int(h * scale)
    img = Image.new("RGB", (fw * FRAMES + (FRAMES - 1) * GAP, (fh + BAND) * len(rows)), BACK)
    dr = ImageDraw.Draw(img)
    for r, (label, d) in enumerate(rows):
        top = r * (fh + BAND)
        dr.text((6, top + 5), "%s  %s" % (skill.replace("_", " "), label), fill=TEXT)
        for k, f in enumerate(shots_of(skill, d)[:FRAMES]):
            im = Image.open(f).convert("RGB").crop((x, y, x + w, y + h)).resize((fw, fh), Image.LANCZOS)
            img.paste(im, (k * (fw + GAP), top + BAND))
    img.save(out)
    return img.size


if __name__ == "__main__":
    skill, out = sys.argv[1], sys.argv[2]
    rows, crop, scale = [], (300, 40, 680, 560), 0.62
    for a in sys.argv[3:]:
        if a.startswith("crop="):
            crop = tuple(int(v) for v in a[5:].split(","))
        elif a.startswith("scale="):
            scale = float(a[6:])
        else:
            rows.append(tuple(a.split("=", 1)))
    print(out, stitch(skill, out, rows, crop, scale))
