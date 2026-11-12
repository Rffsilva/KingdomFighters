"""Sound frame v2 (2026-11-12): the combat slice rebuilt from real recordings (tools/audio/samples/,
CC0) in two candidate directions, written as throwaway banks (today's bank with the slice swapped in,
so every id plays and sound_audit measures them) and listening files. Not part of gen_audio.py: a
frame, not the rollout (see .claude/skills/sound-frames).

  A "Raw steel and bone": the recordings layered tight and dry, little processing.
  B "Heavy cinema": the same top layers, plus a copy pitched about an octave down and a real low boom
    or body drop under heavies, Specials and Supers, more saturation, a slightly bigger baked room on
    rungs 3 to 5. Tails still short.

  python3 tools/audio/sampled_frames.py <out dir> [--listen <listening dir>]

Writes <out dir>/A.bank and B.bank; with --listen, today-vs-A-vs-B.mp3 (+ .txt with timestamps),
today-fight.mp3, A-fight.mp3 and B-fight.mp3. Every sound is brought to today's blow loudness for its
id (sampled.blow_level), so the comparison is of character, not volume, and the game's mix holds.
"""
import os
import struct
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import sampled as sm  # noqa: E402
import sound_audit as sa  # noqa: E402

SLICE = ["hit_blunt_l", "hit_blunt_m", "hit_blunt_h", "hit_slash_l", "hit_slash_m", "hit_slash_h", "hit_pierce_h",
         "hit_fire_h", "hit_holy_h", "hit_super", "blast_fire", "blast_boom", "swing_blunt_h", "swing_slash_m",
         "block_ok", "parry_ok_plain", "parry_perfect", "ko", "kill_flesh", "super_start", "aftermath_debris"]
TAKES = {"hit_blunt_l": 3, "hit_blunt_m": 3, "hit_blunt_h": 2, "hit_slash_l": 3, "hit_slash_m": 3, "hit_slash_h": 2,
         "hit_pierce_h": 2, "block_ok": 3}
## The crack (sound_audit's DULL: the first 20 ms over 2.5 kHz): laid on from a recording to this share.
CRACK_SHARE = {"A": 0.22, "B": 0.20}
## Metal (clash) layers fall 30 dB within this, so nothing rings (Ricardo: no long bell metal).
METAL_DEC30 = 0.30
## How much longer than today's sound a candidate may be (B's room needs a little more).
LENGTH = {"A": 1.0, "B": 1.12}
## Clashes and cuts roll off over this (Hz): the metal stays a crack, not a fizz.
TOP = 6500
## Saturation drive (dB) of the body layers.
DRIVE = {"A": 3.0, "B": 8.0}
## B's octave copy: semitones and gain (dB) by tier.
UNDER = {"l": (-5, -12), "m": (-7, -8), "h": (-12, -6), "skill": (-12, -4)}
## B's baked room on rungs 3 to 5 (rt seconds, wet dB); A is dry.
ROOM_B = (0.45, -15.0)


def L(name):
    return sm.load(name)


def body(name, sec, drive, hp=85.0):
    """A punch or knock as the weight of a blow: its sub cut, its body band lifted, driven."""
    x = sm.trim(L(name), sec)
    x = sm.highpass(x, hp)
    x = sm.lowshelf(x, 130, -5.0)
    x = sm.peak(x, 280, 4.0, 0.8)
    return sm.sat(x, drive)


def metal(name, sec=0.3, hp=900.0):
    """A clash, damped so it cracks and stops instead of ringing, its fizz over TOP rolled off."""
    x = sm.trim(L(name), sec)
    return sm.lowpass(sm.damp(sm.highpass(x, hp), min(METAL_DEC30, sec * 0.9)), TOP)


def blade(name, sec, hp=1200.0, dec=0.12):
    return sm.lowpass(sm.damp(sm.highpass(sm.trim(L(name), sec), hp), dec), TOP)


def dark_tail(x, hz=2400.0, after=0.015, fade=0.012):
    """The crack keeps the first `after` seconds bright; from there the blow fades into its low passed
    self (the bible's TOP: no hiss in a tail)."""
    on = sm.onset(x)
    t = (np.arange(len(x)) - on) / sm.SR
    k = np.clip((t - after) / fade, 0.0, 1.0)
    return x * (1 - k) + sm.lowpass(sm.lowpass(x, hz), hz) * k


def front(x, boost=0.8, tau=0.012):
    """The first milliseconds from the onset lifted, so the blow is the peak (a recording's later
    layers must not outgrow it)."""
    on = sm.onset(x)
    t = np.maximum(np.arange(len(x)) - on, 0) / sm.SR
    return x * (1 + boost * np.exp(-t / tau))


def under(x, tier, hp=70.0):
    """B's copy an octave (or so) down: high passed and driven so its weight lands in the body band,
    not under it where phones cannot play it."""
    semis, db = UNDER[tier]
    y = sm.lowpass(sm.sat(sm.highpass(sm.pitch(x, semis), hp), 6.0), 1500)
    return y, 0.0, db


def boom(name, semis=-3, sec=0.6, db=-8.0, at=0.0):
    y = sm.trim(L(name), sec)
    y = sm.highpass(sm.pitch(y, semis), 50)
    return sm.sat(y, 4.0), at, db


def early(x):
    return sa.early_high(x, sm.SR)


def crack(x, share, src="m_skc15"):
    """Lays a recorded crack (the first 12 ms of a clash or a cut, 2.5 to 6.5 kHz) on the blow's front so
    the blow's first 20 ms hold `share` of their energy over 2.5 kHz. Never lowers what is there."""
    if early(x) >= share:
        return x
    c = sm.lowpass(sm.highpass(sm.trim(L(src), 0.012, fade=0.6), 2500), TOP)
    on = sm.onset(x)
    lo, hi = 0.0, 4.0
    for _ in range(18):
        g = (lo + hi) / 2
        y = x.copy()
        y[on:on + len(c)] += c[:len(y) - on] * g * np.abs(x).max()
        if early(y) < share:
            lo = g
        else:
            hi = g
    y = x.copy()
    y[on:on + len(c)] += c[:len(y) - on] * hi * np.abs(x).max()
    return y


def pick(seq, take):
    return seq[(take - 1) % len(seq)]


# --- The recipes: each returns the raw layered sound for direction d ("A" or "B") and take k ---

def hit_blunt(tier, d, k):
    drv = DRIVE[d]
    if tier == "l":
        x = sm.layer(body(pick(["p_hit15", "p_hit18", "p_hit31"], k), 0.14, drv),
                     (body(pick(["k_bfh01", "k_wood01", "k_bfh02"], k), 0.12, drv), 0, -4))
    elif tier == "m":
        x = sm.layer(body(pick(["p_hit12", "p_hit14", "p_hit01"], k), 0.2, drv),
                     (body(pick(["k_wood02", "k_hit06", "k_wood01"], k), 0.18, drv), 0, -3),
                     (sm.highpass(sm.trim(L("c_wood15"), 0.08), 400), 0.002, -12))
    else:
        x = sm.layer(body(pick(["p_hit05", "p_hit16"], k), 0.45, drv),
                     (body("k_hit06", 0.35, drv), 0, -3),
                     (body("d_jump02", 0.3, drv), 0.004, -6),
                     (sm.highpass(sm.trim(L("c_crack09"), 0.25), 300), 0.003, -8))
    if d == "B":
        x = sm.layer(x, under(x, tier))
        if tier == "h":
            x = sm.layer(x, boom("x_bang03", -3, 0.4, -10))
    return x


def hit_slash(tier, d, k):
    drv = DRIVE[d]
    if tier == "l":
        x = sm.layer((blade(pick(["b_sword3", "b_sword4", "b_sword6"], k), 0.12, 1500, 0.08), 0, -13),
                     (body(pick(["f_splat04", "f_splat03", "f_splat05"], k), 0.12, drv, 120), 0.002, 0),
                     (body(pick(["p_hit04", "p_hit01", "p_hit15"], k), 0.12, drv), 0, -2))
    elif tier == "m":
        x = sm.layer((blade(pick(["b_slice", "b_sword4", "b_sword6"], k), 0.18, 1300, 0.11), 0, -6 if k < 3 else -10),
                     (body(pick(["f_splat03", "f_splat04", "f_splat05"], k), 0.2, drv, 120), 0.004, -1),
                     (body(pick(["p_hit01", "p_hit12", "p_hit18"], k), 0.18, drv), 0, -4))
    else:
        x = sm.layer((blade(pick(["b_sword3", "b_slice"], k), 0.3, 1100, 0.16), 0, -4),
                     (blade(pick(["b_slice", "b_sword6"], k), 0.2, 1500, 0.1), 0.025, -6),
                     (body(pick(["f_splat05", "f_splat03"], k), 0.4, drv, 110), 0.006, 0),
                     (body(pick(["p_hit16", "p_hit05"], k), 0.35, drv), 0, -3),
                     (sm.highpass(sm.trim(L("c_crack09"), 0.2), 300), 0.006, -10))
    if d == "B":
        u, at, db = under(x, tier)
        x = sm.layer(x, (u, at, db - 3))
        if tier == "h":
            x = sm.layer(x, boom("x_bang03", -3, 0.4, -11))
    return x


def hit_pierce_h(d, k):
    drv = DRIVE[d]
    x = sm.layer(body(pick(["b_chop", "b_chop"], k), 0.2, drv, 200),
                 (blade(pick(["b_slice", "b_sword4"], k), 0.12, 1800, 0.07), 0, -6),
                 (body(pick(["f_splat03", "f_splat05"], k), 0.35, drv, 110), 0.01, -1),
                 (body(pick(["p_hit21", "p_hit16"], k), 0.35, drv), 0, -3))
    if d == "B":
        x = sm.layer(x, under(x, "h"), boom("x_bang03", -3, 0.4, -11))
    return x


def hit_fire_h(d, k):
    drv = DRIVE[d]
    x = sm.layer(body("p_hit05", 0.4, drv), (body("k_hit06", 0.3, drv), 0, -4),
                 (sm.sat(sm.highpass(sm.trim(L("e_fire07"), 0.5), 90), drv), 0.01, -4),
                 (sm.lowpass(sm.trim(L("e_fire02"), 0.5), 4500), 0.04, -9))
    if d == "B":
        x = sm.layer(x, under(x, "skill"), boom("x_expl", -5, 0.5, -8))
    return x


def hit_holy_h(d, k):
    drv = DRIVE[d]
    x = sm.layer(body("p_hit15", 0.35, drv), (body("s_imp7", 0.25, drv, 120), 0, -6),
                 (sm.lowpass(sm.pitch(sm.trim(L("e_magic1"), 0.45), -5), 2800), 0.015, -10))
    if d == "B":
        x = sm.layer(x, under(x, "skill"), boom("x_bang10", -5, 0.45, -10))
    return x


def hit_super(d, k):
    drv = DRIVE[d]
    x = sm.layer(body("p_hit21", 0.5, drv), (body("p_hit05", 0.5, drv), 0.006, -2),
                 (body("k_hit06", 0.35, drv), 0, -3),
                 (sm.highpass(sm.trim(L("c_crack09"), 0.3), 300), 0.004, -6),
                 (body("f_splat04", 0.4, drv, 110), 0.01, -6),
                 (sm.sat(sm.highpass(sm.trim(L("x_bang10"), 0.5), 60), drv), 0.0, -6),
                 (sm.sat(sm.highpass(sm.trim(L("x_bang03"), 0.6), 60), drv), 0.004, -4),
                 (sm.sat(sm.highpass(sm.trim(L("x_cannon02"), 0.7), 60), drv), 0.01, -3),
                 (body("d_wood17", 0.6, drv), 0.03, -4))
    if d == "B":
        x = sm.layer(x, under(x, "skill"), boom("x_bang03", -4, 0.55, -5))
    return x


def blast_fire(d, k):
    drv = DRIVE[d]
    x = sm.layer(sm.sat(sm.highpass(sm.trim(L("e_fire07"), 0.58), 80), drv),
                 (sm.lowpass(sm.trim(L("e_fire02"), 0.6), 5000), 0.02, -4),
                 (sm.sat(sm.highpass(sm.trim(L("x_expl"), 0.5), 70), drv), 0, -7),
                 (sm.sat(sm.highpass(sm.trim(L("x_bang03"), 0.55), 70), drv), 0.005, -1))
    if d == "B":
        x = sm.layer(x, under(x, "skill"), boom("x_cannon02", -5, 0.6, -6))
    return x


def blast_boom(d, k):
    drv = DRIVE[d]
    x = sm.layer(sm.sat(sm.highpass(sm.trim(L("x_bang03"), 0.8), 50), drv),
                 (sm.sat(sm.highpass(sm.trim(L("x_cannon02"), 0.8), 60), drv), 0.005, -4))
    if d == "B":
        x = sm.layer(x, under(x, "skill", 55), boom("x_bang10", -7, 0.7, -6))
    return x


def swing_blunt_h(d, k):
    x = sm.highpass(sm.trim(L("w_swosh20"), 0.4), 90)
    if d == "B":
        x = sm.layer(x, (sm.highpass(sm.pitch(x, -6), 70), 0.0, -5))
    return x


def swing_slash_m(d, k):
    x = sm.layer(sm.highpass(sm.trim(L("w_swish9"), 0.2), 120),
                 (sm.lowpass(sm.highpass(sm.trim(L("b_sword6"), 0.16), 1500), 6000), 0.02, -9))
    if d == "B":
        x = sm.layer(x, (sm.highpass(sm.pitch(x, -4), 90), 0.0, -8))
    return x


def block_ok(d, k):
    drv = DRIVE[d]
    x = sm.layer(body(pick(["s_imp6", "s_imp7", "s_imp8"], k), 0.3, drv, 110),
                 (metal(pick(["m_skc15", "m_clash5", "m_skc20"], k), 0.18), 0, -7),
                 (body(pick(["k_wood01", "k_bfh02", "k_wood02"], k), 0.2, drv), 0, -5),
                 (body("k_hit06", 0.3, drv), 0.002, -4))
    if d == "B":
        x = sm.layer(x, under(x, "m"))
    return x


def parry_ok_plain(d, k):
    drv = DRIVE[d]
    x = sm.layer((metal("m_clash8", 0.34), 0, -5), (body("s_imp3", 0.35, drv, 110), 0, 0),
                 (body("k_wood02", 0.2, drv), 0, -6))
    if d == "B":
        x = sm.layer(x, under(x, "m"))
    return x


def parry_perfect(d, k):
    """After SF6's parry: a bright, short double clash with a punch under it and a rush of air after."""
    drv = DRIVE[d]
    x = sm.layer((metal("m_clash5", 0.33, 1200), 0, -4), (metal("m_skc14", 0.3, 1500), 0.006, -8),
                 (body("p_hit21", 0.3, drv), 0, 0),
                 (sm.highpass(sm.trim(L("w_swish6"), 0.14), 150), 0.035, -8),
                 (sm.sat(sm.highpass(sm.trim(L("x_bang10"), 0.3), 80), drv), 0, -12))
    if d == "B":
        x = sm.layer(x, under(x, "m"))
    return x


def ko(d, k):
    drv = DRIVE[d]
    x = sm.layer(body("p_hit05", 0.5, drv), (body("p_hit16", 0.4, drv), 0.004, -4),
                 (sm.highpass(sm.trim(L("c_crack09"), 0.3), 300), 0.003, -6),
                 (body("d_wood17", 0.6, drv), 0.2, -7),
                 (body("d_jump02", 0.4, drv), 0.19, -9),
                 (sm.lowpass(sm.trim(L("r_rock02"), 0.4), 5000), 0.24, -12))
    if d == "B":
        x = sm.layer(x, under(x, "skill"), boom("x_bang03", -5, 0.5, -9, 0.19))
    return x


def kill_flesh(d, k):
    drv = DRIVE[d]
    x = sm.layer(body("f_splat04", 0.3, drv, 110), (body("p_hit31", 0.25, drv), 0, -4),
                 (sm.highpass(sm.trim(L("c_wood15"), 0.1), 600), 0.003, -10))
    if d == "B":
        x = sm.layer(x, under(x, "m"))
    return x


def super_start(d, k):
    """Air pulled in (a bamboo swish backwards, stretched a little, with the hiss of an explosion's tail
    backwards over it), cut dead. No pitch: the long swish whistles, and backwards it rises."""
    x = sm.highpass(sm.reverse(sm.pitch(sm.trim(L("w_swosh14"), 0.41, fade=0.4), -2.5)), 160)
    air = sm.highpass(sm.reverse(sm.trim(L("x_expl"), 0.5, fade=0.4)), 400)
    x = sm.layer(x, (air, max(0.0, (len(x) - len(air)) / sm.SR), -9))
    if d == "B":
        y = sm.reverse(sm.lowpass(sm.highpass(sm.pitch(sm.trim(L("e_magic1"), 0.25), -9), 70), 1500))
        x = sm.layer(x, (y, max(0.0, len(x) / sm.SR - len(y) / sm.SR), -10))
    x = x[:sm.n(0.48)]
    x[-sm.n(0.002):] *= np.linspace(1, 0, sm.n(0.002))
    return x


def aftermath_debris(d, k):
    x = sm.layer(sm.lowpass(sm.trim(L("r_stones01"), 0.5), 1800), (sm.lowpass(sm.trim(L("r_rock02"), 0.4), 1800), 0.06, 0))
    return sm.highpass(x, 150)


RECIPES = {
    "hit_blunt_l": lambda d, k: hit_blunt("l", d, k), "hit_blunt_m": lambda d, k: hit_blunt("m", d, k),
    "hit_blunt_h": lambda d, k: hit_blunt("h", d, k), "hit_slash_l": lambda d, k: hit_slash("l", d, k),
    "hit_slash_m": lambda d, k: hit_slash("m", d, k), "hit_slash_h": lambda d, k: hit_slash("h", d, k),
    "hit_pierce_h": hit_pierce_h, "hit_fire_h": hit_fire_h, "hit_holy_h": hit_holy_h, "hit_super": hit_super,
    "blast_fire": blast_fire, "blast_boom": blast_boom, "swing_blunt_h": swing_blunt_h, "swing_slash_m": swing_slash_m,
    "block_ok": block_ok, "parry_ok_plain": parry_ok_plain, "parry_perfect": parry_perfect, "ko": ko,
    "kill_flesh": kill_flesh, "super_start": super_start, "aftermath_debris": aftermath_debris,
}
## Rungs 3 to 5 get B's room.
ROOMED = ("hit_fire_h", "hit_holy_h", "hit_super", "blast_fire", "blast_boom", "ko", "parry_perfect")
## Sounds that must carry the crack (sound_audit's DULL list).
CRACKED = ("hit_", "block_", "parry_", "blast_fire", "ko", "kill_")


def finish(name, x, d, today):
    base = name if name in today else name.rsplit("_", 1)[0]
    ref = today[name] if name in today else today[base]
    if d == "B" and base in ROOMED:
        x = sm.room(x, ROOM_B[0], ROOM_B[1], seed=name)
    if base.startswith(CRACKED) and base != "blast_boom":
        x = crack(x, CRACK_SHARE[d], "b_sword3" if "slash" in base or "pierce" in base else "m_skc15")
    if base.startswith(CRACKED) or base == "blast_boom":
        x = front(dark_tail(x))
    if base != "super_start":
        x = sm.cut_tail(x, -42.0)
        cap = sm.n(len(ref) / sm.SR * LENGTH[d])
        if len(x) > cap:
            x = sm.trim(x, cap / sm.SR, start=0.0, fade=0.2)
    return sm.blow_level(x, sa.blow_db(ref, sm.SR))


def build(d, today):
    out = {}
    for base in SLICE:
        for k in range(1, TAKES.get(base, 1) + 1):
            name = base if k == 1 else "%s_%d" % (base, k)
            out[name] = finish(name, RECIPES[base](d, k), d, today)
    return out


def write_bank(sounds, path, rate=sm.SR):
    names = sorted(sounds)
    data = {k: (np.clip(sounds[k], -1, 1) * 32767).astype("<i2") for k in names}
    index, offset = bytearray(), 0
    for name in names:
        raw = name.encode()
        index += struct.pack("<B", len(raw)) + raw + struct.pack("<II", offset, data[name].nbytes)
        offset += data[name].nbytes
    with open(path, "wb") as f:
        f.write(b"KFSB" + struct.pack("<HIH", 2, rate, len(names)))
        f.write(index)
        for name in names:
            f.write(data[name].tobytes())
    return os.path.getsize(path)


def mp3(path, x, rate=sm.SR):
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(rate), "-ac", "1", "-i", "-",
                    "-b:a", "160k", path], input=data, check=True)


def compare(path, banks, labels):
    parts, lines, t = [], [], 0.0
    for name in SLICE:
        for bank, label in zip(banks, labels):
            x = bank[name]
            lines.append("%6.2f  %-18s %s" % (t, name, label))
            parts += [x, np.zeros(sm.n(0.5))]
            t += len(x) / sm.SR + 0.5
        parts.append(np.zeros(sm.n(0.5)))
        t += 0.5
    mp3(path, np.concatenate(parts))
    with open(os.path.splitext(path)[0] + ".txt", "w") as f:
        f.write("Each sound of the slice three times: today's bank, then A (Raw steel and bone), then B (Heavy cinema),\n"
                "0.5 s apart and 1 s between sounds, all at today's loudness for that sound. Seconds from the start:\n\n")
        f.write("\n".join(lines) + "\n")


## A 20 second mock fight: (seconds, sound, the game's mix by rung: SoundDirector HIT_MIX and friends).
FIGHT = [
    (0.30, "swing_slash_m", 1.0), (0.42, "hit_slash_l", 1.13),
    (0.95, "swing_slash_m", 1.0), (1.07, "hit_slash_m", 1.13),
    (1.60, "swing_blunt_h", 1.0), (1.86, "hit_blunt_h", 0.97),
    (2.90, "hit_blunt_l_2", 1.13),
    (3.50, "swing_blunt_h", 1.0), (3.76, "block_ok", 1.0),
    (4.60, "swing_slash_m", 1.0), (4.72, "parry_ok_plain", 1.0),
    (5.70, "swing_slash_m", 1.0), (5.82, "parry_perfect", 1.0),
    (6.30, "hit_pierce_h", 0.97),
    (7.20, "hit_blunt_l", 1.13), (7.48, "hit_blunt_m", 1.13), (7.80, "hit_blunt_h_2", 0.97),
    (9.00, "hit_fire_h", 0.77), (9.00, "blast_fire", 0.70), (9.22, "aftermath_debris", 0.70),
    (10.50, "hit_slash_l_2", 1.13), (10.76, "hit_slash_m_2", 1.13), (11.08, "hit_slash_h", 0.97),
    (12.30, "hit_holy_h", 0.77), (12.52, "aftermath_debris", 0.70),
    (13.70, "super_start", 1.0), (14.20, "hit_super", 0.57), (14.20, "blast_boom", 0.52),
    (14.45, "aftermath_debris", 0.70),
    (15.60, "block_ok_2", 1.0), (16.10, "swing_slash_m", 1.0), (16.22, "parry_perfect", 1.0),
    (16.80, "hit_slash_h_2", 0.97),
    (17.60, "swing_blunt_h", 1.0), (17.86, "hit_blunt_h", 0.97), (17.86, "ko", 1.0), (17.90, "kill_flesh", 0.56),
]


def fight(path, bank):
    out = np.zeros(sm.n(20.0))
    for at, name, g in FIGHT:
        x = bank[name] * g
        a = sm.n(at)
        out[a:a + len(x)] += x[:len(out) - a]
    pk = np.abs(out).max()
    if pk > 0.98:
        out = np.tanh(out / pk * 1.2) / np.tanh(1.2) * 0.98
    mp3(path, out)


def main():
    out = sys.argv[1]
    listen = sys.argv[sys.argv.index("--listen") + 1] if "--listen" in sys.argv else None
    os.makedirs(out, exist_ok=True)
    today, rate = sa.read_bank()
    assert rate == sm.SR
    banks = {}
    for d in ("A", "B"):
        new = build(d, today)
        bank = dict(today)
        bank.update(new)
        size = write_bank(bank, os.path.join(out, d + ".bank"))
        print("%s.bank: %d sounds, %.2f MB (today %.2f MB); the slice %.0f KB (today %.0f KB)" % (
            d, len(bank), size / 1048576.0, os.path.getsize(sa.BANK) / 1048576.0,
            sum(len(v) for v in new.values()) * 2 / 1024.0, sum(len(today[k]) for k in new) * 2 / 1024.0))
        banks[d] = bank
    if listen:
        os.makedirs(listen, exist_ok=True)
        compare(os.path.join(listen, "today-vs-A-vs-B.mp3"), [today, banks["A"], banks["B"]], ["today", "A", "B"])
        fight(os.path.join(listen, "today-fight.mp3"), today)
        fight(os.path.join(listen, "A-fight.mp3"), banks["A"])
        fight(os.path.join(listen, "B-fight.mp3"), banks["B"])


if __name__ == "__main__":
    main()
