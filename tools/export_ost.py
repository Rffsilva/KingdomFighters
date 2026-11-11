"""Export the soundtrack: every music track as a tagged MP3 (its loop once, then fading out over its
first bars), named and ordered as in SoundPlayer.TRACKS, plus the family tune and the camp tunes.

  python3 tools/export_ost.py "<out dir>/Kingdom Fighters OST"
  (cd "<out dir>" && zip -r -0 kingdom-fighters-ost.zip "Kingdom Fighters OST")

Run from the repo root after the music is rendered (tools/gen_audio.py). Needs ffmpeg with libmp3lame.
Ricardo downloads it from the project files (ost/kingdom-fighters-ost.zip); export again when the music changes.
"""
import re, subprocess, os, sys, json
from concurrent.futures import ThreadPoolExecutor
out = sys.argv[1]; os.makedirs(out + "/Bonus", exist_ok=True)
src = open("scripts/game/sound_player.gd").read()
body = src[src.index("const TRACKS := {"):]; body = body[:body.index("\n}")]
tracks = re.findall(r'&"(\w+)":\s*"([^"]*)"', body)
def dur(p):
    return float(subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",p],capture_output=True,text=True).stdout)
def clean(t): return re.sub(r'[\\/:*?"<>|]', "", t).strip()
jobs = []
for i,(tid,line) in enumerate(tracks,1):
    p = "audio/music/%s.ogg" % tid
    if not os.path.exists(p): print("MISSING", tid); continue
    title = line.split(":")[0].strip()
    jobs.append((p, "%s/%02d %s.mp3" % (out, i, clean(title)), title, i, True))
bonus = [("lullaby","The Family Tune (lullaby)")] + [("camp_"+l, "Camp musician: "+n) for l,n in (("goblin","Scrapmoor"),("skeleton","Barrowfields"),("orc","Bloodfields"),("troll","Deepmoss"),("demon","Ember Marches"),("dragonkin","Cinder Spine"))]
for j,(tid,title) in enumerate(bonus,1):
    jobs.append(("audio/theme/%s.ogg" % tid, "%s/Bonus/%02d %s.mp3" % (out, j, clean(title)), title, j, False))
def run(job):
    p, dst, title, n, loop = job
    d = dur(p); tail = 10.0
    meta = ["-metadata","title="+title,"-metadata","artist=Kingdom Fighters","-metadata","album=Kingdom Fighters: Original Soundtrack","-metadata","track=%d"%n,"-metadata","date=2026","-metadata","genre=Soundtrack"]
    if loop:
        # the loop once, then its first seconds again, fading out
        fc = "[0:a][1:a]concat=n=2:v=0:a=1,afade=t=out:st=%.3f:d=%.1f[a]" % (d, tail)
        cmd = ["ffmpeg","-loglevel","error","-y","-i",p,"-t",str(tail),"-i",p,"-filter_complex",fc,"-map","[a]"]
    else:
        cmd = ["ffmpeg","-loglevel","error","-y","-i",p]
    r = subprocess.run(cmd + ["-c:a","libmp3lame","-q:a","2"] + meta + [dst], capture_output=True, text=True)
    return (dst, r.returncode, r.stderr[-200:])
with ThreadPoolExecutor(4) as ex:
    res = list(ex.map(run, jobs))
bad = [r for r in res if r[1]]
print(len(res), "files,", len(bad), "failed", bad[:3])
with open(out + "/Track list.txt","w") as f:
    f.write("Kingdom Fighters: Original Soundtrack\nExported from the game's music as it is on main.\nEach track is its loop played once, then fading out over its first bars.\n\n")
    for p,dst,title,n,loop in jobs:
        if loop: f.write("%02d  %s\n" % (n, dict(tracks)[os.path.basename(p)[:-4]]))
    f.write("\nBonus\n")
    for p,dst,title,n,loop in jobs:
        if not loop: f.write("%02d  %s\n" % (n, title))
