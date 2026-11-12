#!/usr/bin/env python3
"""Look book videos: the same scripted clips of the game, recorded with Godot's
Movie Maker so a before and an after line up frame for frame (the `look-book` skill).

    python3 tools/look_video.py record <out dir> [--only a,b]
    python3 tools/look_video.py compare <before dir> <after dir> <out dir>
    python3 tools/look_video.py list

record: plays each clip's steps file (tools/play/look/*.txt) through
  tools/play_script.gd with `--write-movie <clip>.avi --fixed-fps 60`, so the
  recording runs at its own pace and every frame is kept, then turns it into
  <clip>.mp4 (H.264, cropped for close-ups) when ffmpeg is on the PATH. Runs in a
  window on a Mac or Windows (the real look) or under xvfb-run in the cloud. Set
  GODOT to the binary when it isn't `godot` on the PATH. Saves go to a fresh
  temporary HOME / APPDATA so the real saves are never touched.
compare: <clip>.mp4 with the before above the after, labelled, for each clip
  both dirs have (needs ffmpeg).

Add a clip by adding a steps file and a line to CLIPS. Never change an existing
clip's steps: old recordings would stop lining up. Add a new name instead.
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# name: (steps file, ffmpeg crop "w:h:x:y" of the 1280x720 frame or "", caption)
CLIPS = {
    "crypt_fight": ("tools/play/look/crypt_fight.txt", "", "A Crypt fight room: walk in, Combos, Unique, dodges"),
    "fx_skills": ("tools/play/look/fx_skills.txt", "720:405:280:120", "Effects: both Specials and the Super of five presets"),
    "fx_ground": ("tools/play/look/fx_ground.txt", "720:405:280:120", "Ground effects: earthquake, fire carpet, sea of flames, embers"),
    "monsters": ("tools/play/look/monsters.txt", "720:405:280:120", "A Champion of each race walks up and attacks: race motion and rank marks"),
    "hammer_closeup": ("tools/play/look/hammer_closeup.txt", "720:405:200:110", "Close-up: Combo, Unique, walk, dodge, hit, block"),
    "impact_ladder": ("tools/play/look/impact_ladder.txt", "560:315:360:160", "Impact ladder: hammer and staff Combo, Unique, both Specials and the Super"),
    # fx_skills and fx_ground tap the keys of before Skill rework 2 (I, O, Q); these are the same intent
    # with today's keys (Q, E Specials, I Super). Skill look pass 2026-11-12.
    "fx_skills2": ("tools/play/look/fx_skills2.txt", "720:405:280:120", "Effects: both Specials and the Super of five presets (today's keys)"),
    "fx_ground2": ("tools/play/look/fx_ground2.txt", "720:405:280:120", "Ground effects: earthquake, Earthsplitter, sea of flames, fire carpet (today's keys)"),
    "monsters_goblin": ("tools/play/look/monsters_goblin.txt", "720:405:280:120", "The goblin Grunt, Champion and Elite walk up and attack: race motion and ranks"),
    "monsters_skeleton": ("tools/play/look/monsters_skeleton.txt", "720:405:280:120", "The skeleton Grunt, Champion and Elite walk up and attack: race motion and ranks"),
    "monsters_orc": ("tools/play/look/monsters_orc.txt", "720:405:280:120", "The orc Grunt, Champion and Elite walk up and attack: race motion and ranks"),
    "monsters_troll": ("tools/play/look/monsters_troll.txt", "720:405:280:120", "The troll Grunt, Champion and Elite walk up and attack: race motion and ranks"),
    "monsters_demon": ("tools/play/look/monsters_demon.txt", "720:405:280:120", "The demon Grunt, Champion and Elite walk up and attack: race motion and ranks"),
    "monsters_dragonkin": ("tools/play/look/monsters_dragonkin.txt", "720:405:280:120", "The dragonkin Grunt, Champion and Elite walk up and attack: race motion and ranks"),
    "fx_weakest": ("tools/play/look/fx_weakest.txt", "720:405:280:120", "The 15 weakest Skills of the 2026-11-12 survey, each at the dummy where it hits"),
}


def ffmpeg():
    return shutil.which("ffmpeg")


def godot_cmd(args):
    godot = os.environ.get("GODOT", "godot")
    cmd = [godot, "--path", str(ROOT), *args]
    if not os.environ.get("DISPLAY") and sys.platform.startswith("linux") and shutil.which("xvfb-run"):
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", *cmd, "--rendering-driver", "opengl3"]
    return cmd


def record(out, names):
    out.mkdir(parents=True, exist_ok=True)
    failed = []
    for name in names:
        steps, crop, _ = CLIPS[name]
        avi = out / f"{name}.avi"
        if avi.exists():
            avi.unlink()
        home = tempfile.mkdtemp(prefix="kf_look_")
        env = dict(os.environ, HOME=home, APPDATA=home, XDG_DATA_HOME=home)
        cmd = godot_cmd(["--write-movie", str(avi), "--fixed-fps", "60", "--resolution", "1280x720",
                         "--script", "res://tools/play_script.gd", "--", steps, str(out / f"{name}_shots")])
        r = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True)
        (out / f"{name}.log").write_text(" ".join(cmd) + "\n\n" + r.stdout + r.stderr)
        if not avi.exists():
            print(f"FAIL {name} (see {name}.log)")
            failed.append(name)
            continue
        if ffmpeg():
            vf = ["-vf", f"crop={crop},scale=1280:-2:flags=neighbor"] if crop else []
            subprocess.run([ffmpeg(), "-loglevel", "error", "-y", "-i", str(avi), *vf, "-c:v", "libx264",
                            "-pix_fmt", "yuv420p", "-crf", "22", str(out / f"{name}.mp4")], check=True)
            avi.unlink()
        print(f"ok   {name}")
    return 1 if failed else 0


def compare(before, after, out):
    if not ffmpeg():
        sys.exit("compare needs ffmpeg")
    out.mkdir(parents=True, exist_ok=True)
    font = next((str(p) for p in [Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"),
                                   Path("C:/Windows/Fonts/arialbd.ttf"), Path("/Library/Fonts/Arial Bold.ttf")] if p.exists()), None)
    if font:  # drawtext treats ":" and backslashes as syntax, so a Windows path needs / and an escaped colon
        font = font.replace("\\", "/").replace(":", "\\:")
    for name in CLIPS:
        a, b = before / f"{name}.mp4", after / f"{name}.mp4"
        if not (a.exists() and b.exists()):
            continue
        label = (lambda t: f"drawtext=text='{t}':x=16:y=12:fontsize=32:fontcolor=white:box=1:boxcolor=black@0.6:boxborderw=8"
                 + (f":fontfile='{font}'" if font else ""))
        graph = (f"[0:v]scale=1280:-2,{label('BEFORE')}[a];[1:v]scale=1280:-2,{label('AFTER')}[b];"
                 "[a][b]vstack=inputs=2:shortest=1[v]")
        subprocess.run([ffmpeg(), "-loglevel", "error", "-y", "-i", str(a), "-i", str(b), "-filter_complex", graph,
                        "-map", "[v]", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "23", str(out / f"{name}.mp4")], check=True)
        print(f"ok   {name}")
    return 0


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd, argv = sys.argv[1], sys.argv[2:]
    if cmd == "list":
        for n, (s, _, c) in CLIPS.items():
            print(f"{n:16} {c}")
        return 0
    if cmd == "record" and argv:
        names = list(CLIPS)
        if "--only" in argv:
            names = argv[argv.index("--only") + 1].split(",")
        return record(Path(argv[0]), names)
    if cmd == "compare" and len(argv) == 3:
        return compare(*map(Path, argv))
    sys.exit(__doc__)


if __name__ == "__main__":
    sys.exit(main())
