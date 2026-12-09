#!/usr/bin/env python3
"""Writes the second and third Uniques of the signature families (tools/signature_picks.py): their fields, the projectiles
they bring, their Weapon Master line in each family's move set. Safe to rerun. Run: python3 tools/gen_signature_picks.py"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from signature_picks import PICKS, LOOKS  # noqa: E402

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


def write_unique(sig):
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




def write_set_purpose(family, slot, purpose):
    path = ROOT / "data" / "weapon_moves" / (family + ".tres")
    text = path.read_text()
    m = re.search(r'^unique_purposes = PackedStringArray\((.*)\)$', text, re.M)
    items = re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1))
    items[slot] = purpose
    path.write_text(text.replace(m.group(0), "unique_purposes = PackedStringArray(%s)" % ", ".join('"%s"' % i for i in items)))


PROJECTILE_LOOKS = {"codex_of_ages_unique_volley": "rune", "staff_unique_hook": "rune", "kestrel_knives_unique_lunge": "knife",
                    "elderthorn_spear_unique_volley": "spear", "elderthorn_javelin_stuck": "pillar"}  # Page Storm: pages that orbit (a zone-like strike shape)
AREA_LOOKS = {"kestrel_knives_unique_cleave": "nova", "greatmaul_unique_cleave": "quake", "last_rite_sceptre_unique_impale": "holy_light",
              "colosseum_halberd_unique_nova": "spin", "litany_scroll_unique_impale": "holy_light", "elderthorn_spear_unique_nova": "nova"}  # Knife Dance is a ring of knives, not a swing
REACH_LOOKS = {"codex_of_ages_unique_hook": "wave", "windreaper_unique_hook": "hook"}  # Codex Pull no longer pulls: a stopping wave, not a hook


def looks():
    from gen_weapon_moves import EFFECTS, _set_entry
    text = EFFECTS.read_text()
    for tid, shape in PROJECTILE_LOOKS.items():
        text = _set_entry(text, "projectile_shapes", tid, '&"%s"' % shape)
    for tid, shape in AREA_LOOKS.items():
        text = _set_entry(text, "area_shapes", tid, '&"%s"' % shape)
    for tid, shape in REACH_LOOKS.items():
        text = _set_entry(text, "reach_shapes", tid, '&"%s"' % shape)
    for tid, (element, shape) in LOOKS.items():
        text = _set_entry(text, "elements", tid, '&"%s"' % element)
        text = _set_entry(text, "projectile_shapes", tid, '&"%s"' % shape)
    EFFECTS.write_text(text)


def main():
    looks()
    for family, picks in PICKS.items():
        for sig in picks:
            for p, text in sig["files"].items():
                (ROOT / p).write_text(text)
            write_unique(sig)
            path = ROOT / sig["path"]
            text = path.read_text()
            text = re.sub(r'^display_name = ".*"$', 'display_name = "%s"' % sig["name"], text, count=1, flags=re.M)
            path.write_text(text)
            write_set_purpose(family, sig["slot"], sig["purpose"])
        print(family, "written")


main()
