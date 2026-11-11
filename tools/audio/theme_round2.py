"""The second batch of candidate family tunes (2026-11-11, after Ricardo rejected the first three):
python3 tools/audio/theme_round2.py out.mp3 (run from the repository root)."""
import sys
sys.path.insert(0, "tools/audio"); sys.path.insert(0, "tools")
import music_lib as m, synth32 as s32, synth as s, theme_check as tc
s.SR = tc.SR
T = {
 "A the vow (a rising fifth, a hero's sadness)": ("aeolian", 72, ["Dm","F","Bb","Dm"],
   ["1:2 5:6 4:2 3:2 4:4", "5:4 7:4 6:2 5:6"], ["1':2 7:6 6:2 5:2 4:4", "3:4 2:4 1:8"]),
 "B the cradle song (rocking, three and three and two)": ("aeolian", 66, ["Dm","F","Dm","Gm"],
   ["1:3 3:3 5:2 6:3 5:3 3:2", "4:3 3:3 2:2 3:8"], ["1:3 3:3 5:2 1':3 7:3 5:2", "6:3 5:3 4:2 1:8"]),
 "C the banner (a march on repeated notes)": ("aeolian", 84, ["Dm","Bb","Gm","Dm"],
   ["5:3 5:1 5:4 1':6 7:2", "6:3 6:1 6:4 5:8"], ["4:3 4:1 4:4 6:6 5:2", "3:3 2:1 2:4 1:8"]),
 "D the long way down (falling sighs, a dark second)": ("phrygian", 60, ["Dm","Gm","Bb","Dm"],
   ["1':6 7:2 6:6 5:2", "4:6 3:2 5:8"], ["6:6 5:2 4:6 3:2", "2:6 1:2 1:8"]),
 "E the knock (three short, one long, stepping down)": ("aeolian", 76, ["Dm","C","Bb","Dm"],
   ["5:2 6:2 5:2 3:10", "4:2 5:2 4:2 2:10"], ["3:2 4:2 3:2 1:6 3:4", "2:4 7,:4 1:8"]),
}
parts, notes, at = [], [], 0.0
for name, (mode, bpm, chords, call, answer) in T.items():
    bars = call + answer
    for voice, key, label in ((s32.cello, "D3", "cello"), (s32.hum, "D3", "hummed")):
        tune = m.dmel(bars, key, mode)
        tr = m.Track("cand", bpm, len(bars) + 2, [
            m.Channel(tune, voice, 0.5, 0.0, 0.4),
            m.Channel(m.hold_roots(chords, 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.1),
            m.Channel(m.hold_roots(chords, 3, 16, 0.8), s32.cello, 0.12, 0.0, 0.3),
        ], rt60=2.6, wet=0.4)
        x = m.render_once(tr) * 1.6
        notes.append("%s  %s, %s" % (tc.stamp(at), name, label))
        parts += [x, tc.gap(1.2)]
        at += len(x) / tc.SR + 1.2
tc.write(sys.argv[1], parts)
print("\n".join(notes))
