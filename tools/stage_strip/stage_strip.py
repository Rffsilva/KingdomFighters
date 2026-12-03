#!/usr/bin/env python3
"""Shoot a strip of one Skill: Skill id in, strip PNG out (stage every Skill, 2026-11-12).

The Skill is cast once at the Training Room's dummy under xvfb at 1280x720 and shot at fixed offsets after
its key; the shots are cropped round the fight and stitched into one row per run (8 frames). Give
`--before <project dir>` (a checkout of main, e.g. `git worktree add /tmp/kf-main main`, imported once) to add
a "before" row above this checkout's "after" row.

usage:
  python3 tools/stage_strip/stage_strip.py <skill id> [--out strip.png] [--before DIR] [--off] [--reduced]
      [--preset NAME] [--walk TICKS] [--shots 2,6,10,...] [--keep DIR] [--crop x,y,w,h] [--scale 0.62]

  <skill id>   an id under data/supers or data/specials, subfolders found by themselves (trophies, forms)
  --off        add a row with SkillStaging.off (the generic look before any staging)
  --reduced    shoot with Settings > Display > Reduced effects on
  --preset     a preset in data/presets/ (default: the Skill's archetype's, from
               tools/data/skill_stages_inventory.json, else the wizard's staff; one holding the weapon type the Skill
               needs, ActionData.required_class, when the archetype's does not)
  --walk       ticks the player walks right toward the dummy first (default: 12 for a Super, 20 a Special)
  --shots      ticks after the key the 8 shots are taken (default by kind)
  --keep       where the raw shots go (default: a temp folder)

Keys in the Training Room today: J Combo, K Unique, Q Special 1, E Special 2, I Super. The Skill is put in
the Super slot (I) or the first Special slot (Q) by the play script's `preset ... super=<id>`.
Needs xvfb-run, godot 4 and Pillow. Run from the repository root.
"""
import argparse
import glob
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import strip  # noqa: E402

PRESETS = {
    "barbarian": "barbarian_war_hammer", "gladiator": "gladiator_colosseum_halberd", "wizard": "wizard_staff",
    "scholar": "scholar_litany_scroll", "ranger": "ranger_kestrel_knives", "assassin": "assassin_gloamfrost_spellblade",
    "cleric": "cleric_last_rite_sceptre", "crusader": "crusader_dawnbreaker", "druid": "druid_elderthorn_spear",
    "monk": "monk_windreaper", "neutral": "barbarian_war_hammer", "trophy": "barbarian_war_hammer",
}
# The weapon types each archetype preset's hands hold (ActionData.WeaponClass: 1 Melee, 2 Magic, 3 Holy,
# 4 Ranged), and a preset for each type when the archetype's cannot cast a typed Skill.
PRESET_TYPES = {
    "barbarian_war_hammer": {1}, "gladiator_colosseum_halberd": {1, 4}, "wizard_staff": {2},
    "scholar_litany_scroll": {2, 3}, "ranger_kestrel_knives": {4}, "assassin_gloamfrost_spellblade": {2, 4},
    "cleric_last_rite_sceptre": {3}, "crusader_dawnbreaker": {1, 3}, "druid_elderthorn_spear": {1, 2},
    "monk_windreaper": {3, 4},
}
TYPE_PRESETS = {1: "barbarian_war_hammer", 2: "wizard_staff", 3: "cleric_last_rite_sceptre", 4: "ranger_kestrel_knives"}
# Frames the cast key is held: a 3 frame tap was lost about a third of the time (a busy first frame).
CAST_HOLD = 8
# The strips the skill look pass shot (preset, walk, shots), so they come out the same as before.
KNOWN = {
    "time_warp": ("scholar_litany_scroll", 16, [2, 7, 11, 14, 18, 24, 40, 75]),
    "starfall": ("wizard_staff", 12, [4, 11, 17, 24, 34, 46, 64, 110]),
    "eye_of_the_storm": ("monk_windreaper", 14, [4, 11, 18, 28, 40, 48, 58, 95]),
    "hunts_end": ("ranger_kestrel_knives", 4, [2, 7, 13, 22, 34, 48, 58, 95]),
    "nightfall_execution": ("assassin_gloamfrost_spellblade", 0, [2, 5, 9, 13, 18, 26, 36, 80]),
}
SUPER_SHOTS = [3, 9, 15, 22, 30, 40, 55, 90]
SPECIAL_SHOTS = [2, 6, 10, 14, 18, 24, 34, 60]


def find_skill(skill):
    """(slot, id relative to its data folder) of a Skill id, e.g. ("super", "trophies/chain_blast_skill")."""
    for slot, folder in (("super", "supers"), ("special", "specials")):
        hits = glob.glob(os.path.join(ROOT, "data", folder, "**", skill + ".tres"), recursive=True)
        if hits:
            rel = os.path.relpath(hits[0], os.path.join(ROOT, "data", folder))
            return slot, rel[:-5]
    sys.exit("no Skill %s under data/supers or data/specials" % skill)


def archetype_of(skill):
    path = os.path.join(ROOT, "tools", "data", "skill_stages_inventory.json")
    try:
        for row in json.load(open(path))["skills"]:
            if row["id"] == skill:
                return row["archetype"]
    except (OSError, KeyError, ValueError):
        pass
    return "wizard"


def required_class(slot, rel):
    """The Skill's weapon type requirement (ActionData.required_class; 0 Neutral)."""
    path = os.path.join(ROOT, "data", "supers" if slot == "super" else "specials", rel + ".tres")
    try:
        for line in open(path):
            if line.startswith("required_class = "):
                return int(line.split("=")[1])
    except (OSError, ValueError):
        pass
    return 0


def preset_for(slot, rel, archetype):
    """The archetype's preset, or one whose hands hold the type the Skill needs."""
    preset = PRESETS.get(archetype, "wizard_staff")
    need = required_class(slot, rel)
    if need and need not in PRESET_TYPES.get(preset, set()):
        preset = TYPE_PRESETS.get(need, preset)
    return preset


def steps(rel, slot, preset, walk, shots, off, reduced):
    name = os.path.basename(rel)
    out = ["static res://scripts/game/view_settings.gd hints false"]
    if off:
        out.append("static res://scripts/game/skill_staging.gd off true")
    if reduced:
        out.append("static res://scripts/game/view_settings.gd reduced_effects 1")
    out += ["wait 5", "view show_hitboxes false",
            "preset res://data/presets/%s.tres %s=%s" % (preset, slot, rel), "set infinite_specials true",
            "set infinite_dodges true", "set super_mode 2", "call reset", "wait 20"]
    if walk:
        out.append("hold D %d" % walk)
    out += ["wait 20", "tap %s %d" % ("I" if slot == "super" else "Q", CAST_HOLD), "waituntil 0 STARTUP 0"]
    last = 0
    for k, at in enumerate(shots):
        out.append("wait %d" % (at - last))
        out.append("shot %s_%d" % (name, k))
        last = at
    out.append("wait 30")
    return "\n".join(out) + "\n"


def play(project, steps_file, out_dir, home):
    os.makedirs(out_dir, exist_ok=True)
    env = dict(os.environ, HOME=home)
    cmd = ["timeout", "900", "xvfb-run", "-a", "-s", "-screen 0 1280x720x24", "godot", "--path", project,
           "--rendering-driver", "opengl3", "--resolution", "1280x720", "--script", "res://tools/play_script.gd",
           "--", steps_file, out_dir]
    res = subprocess.run(cmd, env=env, capture_output=True, text=True)
    for line in (res.stdout + res.stderr).splitlines():
        if "SCRIPT ERROR" in line or "Parse Error" in line:
            sys.stderr.write("godot: %s\n" % line)
    shots = glob.glob(os.path.join(out_dir, "*.png"))
    if not shots:
        sys.stderr.write(res.stdout[-3000:] + res.stderr[-3000:])
        sys.exit("no shots from %s" % project)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("skill")
    ap.add_argument("--out")
    ap.add_argument("--before")
    ap.add_argument("--off", action="store_true")
    ap.add_argument("--reduced", action="store_true")
    ap.add_argument("--preset")
    ap.add_argument("--walk", type=int)
    ap.add_argument("--shots")
    ap.add_argument("--keep")
    ap.add_argument("--crop", default="300,40,680,560")
    ap.add_argument("--scale", type=float, default=0.62)
    args = ap.parse_args()

    slot, rel = find_skill(args.skill)
    name = os.path.basename(rel)
    known = KNOWN.get(name)
    preset = args.preset or (known[0] if known else preset_for(slot, rel, archetype_of(name)))
    walk = args.walk if args.walk is not None else (known[1] if known else (12 if slot == "super" else 20))
    shots = [int(s) for s in args.shots.split(",")] if args.shots else \
        (known[2] if known else (SUPER_SHOTS if slot == "super" else SPECIAL_SHOTS))
    keep = args.keep or tempfile.mkdtemp(prefix="stage_strip_")
    home = os.path.join(keep, "home")
    os.makedirs(home, exist_ok=True)
    out = args.out or os.path.join(keep, "%s.png" % name)

    runs = []
    if args.before:
        runs.append(("before", os.path.abspath(args.before), False))
    if args.off:
        runs.append(("shared look (staging off)", ROOT, True))
    runs.append(("after" if args.before or args.off else "now", ROOT, False))
    rows = []
    for label, project, off in runs:
        d = os.path.join(keep, label.split(" ")[0])
        shutil.rmtree(d, ignore_errors=True)
        steps_file = os.path.join(keep, "%s_%s.txt" % (name, label.split(" ")[0]))
        with open(steps_file, "w") as fh:
            fh.write(steps(rel, slot, preset, walk, shots, off, args.reduced))
        play(project, steps_file, d, home)
        rows.append((label + (" (reduced)" if args.reduced else ""), d))
    crop = tuple(int(x) for x in args.crop.split(","))
    strip.stitch(name, out, rows, crop, args.scale)
    print(out)
    # A scratch folder of our own is about 12 MB: remove it, or a few hundred
    # strips fill the disk. Kept when --keep names it or the strip lives in it.
    if not args.keep and args.out:
        shutil.rmtree(keep, ignore_errors=True)


if __name__ == "__main__":
    main()
