#!/usr/bin/env python3
"""Writes the 16 signature Uniques (tools/signature_uniques.py): each family's default Unique file, the zones and statuses
they bring, the Weapon Master line of the default in each family's move set, and the effect looks of the new zones.
Safe to rerun (it starts from what each file holds). Run: python3 tools/gen_signature_uniques.py"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from signature_uniques import SIGNATURES, RENAMES, LOOKS, REACH_LOOKS, MELEE_LOOKS  # noqa: E402
from gen_weapon_moves import EFFECTS, _set_entry  # noqa: E402

REF_FIELDS = ("projectile", "after_zone", "line_zone", "sig_root_last", "hit_status")


def parse(text):
    head, body = text.split("[resource]\n", 1)
    fields = {}
    for line in body.strip().split("\n"):
        k, v = line.split(" = ", 1)
        fields[k] = v
    return head, fields


def quote(s):
    return '"%s"' % s.replace("\\", "\\\\").replace('"', '\\"')


def write_unique(family, sig):
    path = ROOT / sig["path"]
    head, f = parse(path.read_text())
    exts = {}  # id -> path line
    for line in head.split("\n"):
        m = re.match(r'\[ext_resource type="Resource" path="([^"]+)" id="([^"]+)"\]', line)
        if m:
            exts[m.group(2)] = m.group(1)
    for k in sig["drop"]:
        f.pop(k, None)
    for k, v in sig["set"].items():
        f[k] = str(v)
    f["description"] = quote(sig["description"])
    f["stamina_cost"] = str(sig["stamina"])
    for k, p in sig["refs"].items():
        rid = "9_" + k
        exts = {i: q for i, q in exts.items() if i != rid}
        exts[rid] = p
        f[k] = 'ExtResource("%s")' % rid
    used = set(re.findall(r'ExtResource\("([^"]+)"\)', "\n".join(f.values())))
    lines = ['[gd_resource type="Resource" script_class="ActionData" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="1_script"]']
    for i, p in exts.items():
        if i in used:
            lines.append('[ext_resource type="Resource" path="%s" id="%s"]' % (p, i))
    order = ["script", "id", "display_name", "description", "kind"]
    keys = [k for k in order if k in f] + [k for k in f if k not in order]
    path.write_text("\n".join(lines) + "\n\n[resource]\n" + "\n".join("%s = %s" % (k, f[k]) for k in keys) + "\n")


def write_set_purpose(family, purpose):
    path = ROOT / "data" / "weapon_moves" / (family + ".tres")
    text = path.read_text()
    m = re.search(r'^unique_purposes = PackedStringArray\((.*)\)$', text, re.M)
    items = re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1))
    items[0] = purpose
    text = text.replace(m.group(0), "unique_purposes = PackedStringArray(%s)" % ", ".join('"%s"' % i for i in items))
    path.write_text(text)


def main():
    for family, sig in SIGNATURES.items():
        for p, text in sig["files"].items():
            (ROOT / p).write_text(text)
        write_unique(family, sig)
        write_set_purpose(family, sig["purpose"])
        print(family, "written")
    for p, name in RENAMES.items():
        text = (ROOT / p).read_text()
        text = re.sub(r'^display_name = ".*"$', 'display_name = "%s"' % name, text, count=1, flags=re.M)
        (ROOT / p).write_text(text)
    text = EFFECTS.read_text()
    for tid, (element, shape) in LOOKS.items():
        text = _set_entry(text, "elements", tid, '&"%s"' % element)
        text = _set_entry(text, "projectile_shapes", tid, '&"%s"' % shape)
    for tid, shape in REACH_LOOKS.items():
        text = _set_entry(text, "reach_shapes", tid, '&"%s"' % shape)
    for tid, shape in MELEE_LOOKS.items():
        text = _set_entry(text, "melee_shapes", tid, '&"%s"' % shape)
    EFFECTS.write_text(text)


main()
