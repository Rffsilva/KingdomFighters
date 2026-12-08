#!/usr/bin/env python3
"""Writes next/src/client/stage_map.json: look -> group and Skill id -> look, read from the Godot stage groups and effects.tres."""
import re, json
out = {"skills": {}, "groups": {}}
for g in ["core", "might", "arcane", "hunt", "faith", "wild"]:
    s = open(f"scripts/game/stages/group_{g}.gd").read()
    st = re.search(r"const STAGES := \{(.*?)\n\}", s, re.S).group(1)
    for m in re.finditer(r'&"([a-z0-9_]+)":\s*preload', st):
        out["groups"][m.group(1)] = g
    sk = re.search(r"const SKILLS := \{(.*?)\n\}", s, re.S)
    if sk:
        for m in re.finditer(r'&"([a-z0-9_]+)":\s*&"([a-z0-9_]+)"', sk.group(1)):
            out["skills"][m.group(1)] = m.group(2)
e = open("art/style/effects.tres").read()
blk = re.search(r"super_stages = \{(.*?)\}", e, re.S).group(1)
for m in re.finditer(r'&"([a-z0-9_]+)":\s*&"([a-z0-9_]+)"', blk):
    out["skills"][m.group(1)] = m.group(2)
json.dump(out, open("next/src/client/stage_map.json", "w"), separators=(",", ":"))
