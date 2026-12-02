"""Every menu sound made from recordings (2026-11-12, direction A "Keep of stone and iron").

Ricardo, 2026-11-12: "Menu sounds are horrible. Please revamp the whole thing." He heard three frames made
from CC0 recordings (project files sound-review/menu-frames/) and picked A: hands on stone, iron and wood
in a dark castle. Heavy, low, short, with a little room; nothing melodic, no bells, no blips.

This module holds the recipes. Its clips are the `u_` files in tools/audio/samples/ (listed in SOURCES.md,
under "Menu sounds") plus a few of the combat clips (`m_slam`, `r_*`, `x_bang03`, `v_breath`). sfx_lib.recipes()
takes these ids from here instead of from its synthesized recipes (as it does for sfx_sampled), and
gen_audio.py renders them into audio/sfx.bank without sfx32.polish.

  python3 tools/audio/sfx_menu.py --list            the ids this module makes
  python3 tools/audio/sfx_menu.py --freeze          rewrite menu_targets.json from today's bank (only before a
                                                    rollout: it would freeze the new sounds)
  python3 -I tools/audio/sfx_menu.py --cut <packs>  cut the u_ clips from the packs (each unpacked under its
                                                    slug in <packs>) and rewrite SOURCES.md's menu section

Levels: each id keeps the loudness the game's mix was made on, frozen in menu_targets.json from the bank
before the rollout: [length s, short-term dB (the loudest 50 ms), blow dB (RMS of the first 250 ms)]. A
sound is brought to the middle of the two (both land within a dB of the old). The exceptions (RELATIVE):
ui_move sits MOVE_UNDER dB under ui_select (it was 3 to 5 dB under), ui_slider under the move, the window
sounds under select. Peaks are held by a look-ahead limiter at CEILING.

The materials, by id:
  ui_move (4 takes)   a knuckle on oak with a grain of stone: a touch, not a step
  ui_select           an iron latch over a knock on stone and wood
  ui_back             a wooden door pulled shut, lower than select
  ui_tab              a stone lid slid aside
  ui_error            a locked bolt rattled twice, the second lower
  ui_start            an iron bolt drawn, then a vault door slammed in a stone hall
  ui_open / ui_close  a wooden lid lifted / let down on stone (shops and NPC windows)
  ui_slider           the smallest iron tick
  weapon_equip        iron set into a rack on stone
  quartermaster       coins counted onto a wooden counter (the buy); gold_pickup a few coins in the palm
  gem_upgrade(_fail)  the anvil struck over a drum / stone cracking and falling
  quest_done, skill_learned, jingle_levelup, the stings, the jingles: struck low drums (a taiko-like
                      drum and a hand drum, real drum hits), iron, a door, a breath; the rarer, the heavier
"""
import json
import os
import subprocess
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sampled as sm  # noqa: E402

TARGETS_PATH = os.path.join(HERE, "menu_targets.json")
SR = sm.SR

## The ids rebuilt here whose loudness and length are frozen from the bank before the rollout.
FROZEN = ["ui_move", "ui_select", "ui_back", "ui_tab", "ui_error", "ui_start", "weapon_equip", "quartermaster",
          "gold_pickup", "potion_pickup", "gem_upgrade", "gem_upgrade_fail", "gem_destroyed", "jewel_shuffle",
          "quest_done", "skill_learned", "book_open", "book_page", "bounty_take", "bounty_paid",
          "sting_normal", "sting_uncommon", "sting_rare", "sting_unique", "chest_open", "gate_open",
          "jingle_levelup", "jingle_victory", "jingle_defeat", "jingle_fight", "jingle_round_win", "jingle_hard_wave"]
MOVE_TAKES = 4
## ui_move under ui_select (dB, both measures); the slider under the move; the window sounds under select.
MOVE_UNDER = 7.5
RELATIVE = {"ui_slider": ("ui_move", -3.0), "ui_open": ("ui_select", -2.0), "ui_close": ("ui_select", -3.0)}
## The takes of ui_move a little apart in level (dB), so they never sound copied but stay even.
TAKE_DB = (0.0, -0.4, -0.2, -0.6)
## The longest each new sound may run (s); a frozen id may run as long as it was, unless capped here
## (the bank's cap: the jingles are shorter than the synthesized ones).
CAPS = {"ui_move": 0.055, "ui_select": 0.2, "ui_back": 0.24, "ui_error": 0.34, "ui_tab": 0.13, "ui_start": 1.25, "ui_slider": 0.03, "ui_open": 0.34, "ui_close": 0.3, "jingle_levelup": 1.5,
        "jingle_fight": 1.4, "jingle_round_win": 1.4, "jingle_hard_wave": 1.5, "jingle_victory": 2.4,
        "jingle_defeat": 2.4, "sting_unique": 2.4, "sting_rare": 1.4, "quest_done": 1.2, "skill_learned": 1.2, "skill_level_up": 0.9,
        "gem_upgrade": 1.0, "chest_open": 1.1, "gate_open": 1.2, "bounty_paid": 0.7, "gem_destroyed": 0.8}
CEILING = 0.9
## The big drum is never pitched lower than this (semitones): under it its boom is all sub, below the body band.
TAIKO_LOWEST = -2.0
## Where the tail is cut (dB under the peak) before the cap.
TAIL_DB = -50.0

# --------------------------------------------------------------- the clips
## u_ clip: (pack, path in the pack, start: None the onset or seconds into the file, length s).
## role: k knock (a knuckle, wood, clay), s stone, w wood, i iron, c coins, p paper, d drum, g grind, a air.
KIMP = "kenney-impact-sounds"
RPG50 = "50-rpg-sound-effects"
RPG80 = "80-cc0-rpg-sfx"
MW100 = "100-cc0-metal-and-wood-sfx"
SFX100 = "100-cc0-sfx"
BFH = "75-cc0-breaking-falling-hit-sfx"
SWISH = "swishes-sound-pack"
PERC = "cinematic-percussion-loop"
PREH = "prehistoric-drum-loop"
BOULDER = "moving-boulder"
## pack: (title, page, author), each page checked to name CC0 and no other licence (2026-11-12).
PACKS = {
    KIMP: ("Impact Sounds (1.0)", "https://kenney.nl/assets/impact-sounds", "Kenney"),
    RPG50: ("50 RPG sound effects", "https://opengameart.org/content/50-rpg-sound-effects", "Kenney"),
    RPG80: ("80 CC0 RPG SFX", "https://opengameart.org/content/80-cc0-rpg-sfx", "rubberduck"),
    MW100: ("100 CC0 metal and wood SFX", "https://opengameart.org/content/100-cc0-metal-and-wood-sfx", "rubberduck"),
    SFX100: ("100 CC0 SFX", "https://opengameart.org/content/100-cc0-sfx", "rubberduck"),
    BFH: ("75 CC0 breaking / falling / hit sfx", "https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx", "rubberduck"),
    SWISH: ("Swishes Sound Pack", "https://opengameart.org/content/swishes-sound-pack", "artisticdude"),
    PERC: ("Cinematic percussion loop", "https://opengameart.org/content/cinematic-percussion-loop", "Marwan Antonios"),
    PREH: ("Prehistoric Drum Loop", "https://opengameart.org/content/prehistoric-drum-loop", "hornpipe2"),
    BOULDER: ("Moving Boulder", "https://opengameart.org/content/moving-boulder", "themightyglider"),
}
PERC_FILE = "Cinematic percussion loop 2.wav"
CLIPS = {
    # knuckle taps (the move's takes) and knocks
    "u_k_tap0": (KIMP, "Audio/impactWood_light_000.ogg", None, 0.085),
    "u_k_tap1": (KIMP, "Audio/impactWood_light_001.ogg", None, 0.085),
    "u_k_tap2": (KIMP, "Audio/impactWood_light_002.ogg", None, 0.085),
    "u_k_tap3": (KIMP, "Audio/impactWood_light_004.ogg", None, 0.085),
    "u_k_knock": (KIMP, "Audio/impactWood_medium_002.ogg", None, 0.17),
    "u_k_pot": (SFX100, "pot_01.ogg", None, 0.2),
    "u_s_stone": (RPG80, "item_stone_01.ogg", None, 0.13),
    "u_s_slam": (SFX100, "slam_04.ogg", None, 0.19),
    "u_s_hit": (BFH, "bfh1_hit_07.ogg", None, 0.46),
    # wood
    "u_w_hammer": (MW100, "wood_hammer_02.ogg", None, 0.19),
    "u_w_door": (SFX100, "door_close_04.ogg", None, 0.5),
    "u_w_boxopen": (SFX100, "wooded_box_open.ogg", None, 0.37),
    "u_w_close": (MW100, "wood_close_02.ogg", None, 0.32),
    # iron
    "u_i_lock": (RPG80, "lock_02.ogg", None, 0.2),
    "u_i_bolt": (MW100, "lock_open_01.ogg", None, 0.36),
    "u_i_close": (MW100, "metal_close_01.ogg", None, 0.48),
    "u_i_hit": (MW100, "metal_hit_01.ogg", None, 0.13),
    # coins, paper, clay and glass
    "u_c_coins": (RPG50, "OGG/handleCoins2.ogg", None, 0.34),
    "u_c_spill": (RPG50, "OGG/handleCoins.ogg", None, 0.56),
    "u_p_close": (RPG50, "OGG/bookClose.ogg", None, 0.2),
    "u_p_open": (RPG50, "OGG/bookOpen.ogg", None, 0.15),
    "u_p_flip": (RPG50, "OGG/bookFlip1.ogg", None, 0.18),
    "u_p_paper": (SFX100, "paper_02.ogg", None, 0.15),
    "u_k_glass": (SFX100, "glass_02.ogg", None, 0.2),
    # air and stone grinding
    "u_a_swish": (SWISH, "swishes/swish-5.wav", None, 0.13),
    "u_g_boulder": (BOULDER, "move_boulder_0.ogg", None, 0.68),
    # drums: a taiko-like big drum and a hand drum, single hits cut from two loops where nothing rings under them
    "u_d_taiko0": (PERC, PERC_FILE, 0.0, 0.22),
    "u_d_taiko1": (PERC, PERC_FILE, 4.672, 0.22),
    "u_d_taiko2": (PERC, PERC_FILE, 11.236, 0.22),
    "u_d_hand0": (PREH, "select.wav", 0.0, 0.14),
    "u_d_hand1": (PREH, "select.wav", 0.586, 0.29),
}
SOURCES_MARK = "<!-- menu sounds: written by tools/audio/sfx_menu.py --cut -->"


def _decode(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(np.float64)


def _cut_one(x, start, length):
    x = x - x.mean()
    a = max(0, sm.onset(x) - sm.n(0.003)) if start is None else sm.n(start)
    y = x[a:a + sm.n(length)].copy()
    k = max(1, int(len(y) * 0.15))
    y[-k:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    y[:32] *= np.linspace(0, 1, 32)
    return y / (np.abs(y).max() or 1.0) * 10 ** (-1 / 20.0)


def cut(packs):
    total = 0
    rows = []
    for name, (pack, rel, start, length) in sorted(CLIPS.items()):
        y = _cut_one(_decode(os.path.join(packs, pack, rel)), start, length)
        path = os.path.join(sm.SAMPLES, name + ".wav")
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
        total += os.path.getsize(path)
        title, page, author = PACKS[pack]
        at = "" if start is None else " (from %.3f s)" % start
        rows.append("| `%s.wav` | `%s`%s | %s | %s | %s | CC0 |" % (name, rel, at, title, page, author))
    src = os.path.join(sm.SAMPLES, "SOURCES.md")
    text = open(src).read()
    if SOURCES_MARK in text:
        text = text[:text.index(SOURCES_MARK)].rstrip("\n") + "\n"
    text += "\n".join(["", SOURCES_MARK, "## Menu sounds (2026-11-12)", "",
                       "The `u_` clips, cut by `tools/audio/sfx_menu.py --cut` for the menu sounds (direction A, \"Keep of",
                       "stone and iron\"). Every pack's page names **CC0** and no other licence (checked 2026-11-12; Kenney's",
                       "Impact Sounds is from kenney.nl and carries a License.txt naming CC0). The two drum loops are renders",
                       "of sampled drum instruments; single hits are cut where nothing rings under them.", "",
                       "| Clip | Source file | Pack | Page | Author | Licence |", "|---|---|---|---|---|---|"] + rows) + "\n"
    with open(src, "w") as f:
        f.write(text)
    print("%d clips, %.0f KB" % (len(CLIPS), total / 1024.0))


# ------------------------------------------------------------------ tools

def L(name, sec, semis=0.0, start=None):
    x = sm.trim(sm.load(name), sec, start=start)
    return sm.pitch(x, semis) if semis else x


def lp(x, hz):
    return sm.lowpass(x, hz)


def hp(x, hz):
    return sm.highpass(x, hz)


def fit(x, sec):
    """At most `sec` long, a short fade at the end."""
    x = np.asarray(x, float)[:sm.n(sec)].copy()
    k = min(len(x), sm.n(min(0.012, sec * 0.3)))
    x[-k:] *= np.linspace(1, 0, k) ** 2
    return x


def fade_in(x, sec):
    x = np.asarray(x, float).copy()
    k = min(len(x), sm.n(sec))
    x[:k] *= np.linspace(0, 1, k) ** 2
    return x


def swell(x, sec):
    """A sound played backwards and shaped into a rise of `sec` seconds (air or a drum pulled in)."""
    r = sm.reverse(fit(x, sec))
    return fade_in(r, sec * 0.7)


def glide(x, s0, s1):
    """Resampled with the pitch moving from s0 to s1 semitones across the sound (a fall when s1 < s0)."""
    x = np.asarray(x, float)
    est = len(x) / 2 ** ((s0 + s1) / 24.0)
    rate = 2 ** (np.linspace(s0, s1, max(2, int(est))) / 12.0)
    pos = np.cumsum(rate)
    pos = pos[pos < len(x) - 1]
    return np.interp(pos, np.arange(len(x)), x)


def room(x, rt, wet_db, seed, tone=1700.0):
    return sm.room(x, rt=rt, wet_db=wet_db, tone=tone, seed="menu_" + seed)


def st_loud(x, ms=50.0):
    """Short-term loudness: the loudest `ms` of RMS, in dB."""
    x = np.asarray(x, float)
    w = max(1, sm.n(ms / 1000.0))
    if len(x) < w:
        x = np.concatenate([x, np.zeros(w - len(x))])
    e = np.convolve(x ** 2, np.ones(w) / w, mode="valid")
    return float(10 * np.log10(e.max() + 1e-12))


def limit(x, ceiling=CEILING, look_ms=2.0, release_ms=40.0):
    """A look-ahead peak limiter: the gain dips before a peak and recovers over `release_ms`, so a loud
    transient is turned down, never clipped or bent."""
    x = np.asarray(x, float)
    need = np.minimum(1.0, ceiling / (np.abs(x) + 1e-12))
    w = max(1, sm.n(look_ms / 1000.0))
    pad = np.concatenate([need, np.ones(w)])
    g = np.min(np.lib.stride_tricks.sliding_window_view(pad, w)[:len(x)], axis=1)
    rel = float(np.exp(-1.0 / max(1, sm.n(release_ms / 1000.0))))
    out = np.empty(len(g))
    cur = 1.0
    for i, v in enumerate(g.tolist()):
        cur = v if v < cur else v + (cur - v) * rel
        out[i] = cur
    return x * out


# ------------------------------------------------------------- the drums

def taiko(k=0, semis=0.0, sec=0.22):
    """The big drum: a taiko-like hit, its sub trimmed and its skin (about 170 Hz) lifted into the body band."""
    x = hp(L("u_d_taiko%d" % k, sec, semis), 45)
    return sm.peak(sm.peak(x, 170, 6.0, 0.8), 330, 3.0, 1.0)


def hand(k=0, semis=-4.0, sec=None):
    """A hand drum, pitched down into a frame drum's register."""
    return lp(L("u_d_hand%d" % k, sec or (0.14 if k == 0 else 0.28), semis), 2600)


def drum(k=0, semis=0.0, sub_db=-13.0, hand_k=0, damp=0.45):
    """One struck low drum: the hand drum's skin carries it (the body band), the big drum's boom under it,
    damped so it never rings on."""
    x = sm.layer(hand(hand_k, semis - 4.0), (taiko(k, max(semis, TAIKO_LOWEST)), 0.0, sub_db))
    return sm.damp(sm.sat(x, 3.0), damp, hold=0.02)


def knock(semis=-3.0):
    """A knock on stone and wood (the body of select, the window sounds and the equip)."""
    return sm.layer(lp(L("u_k_knock", 0.14, semis), 2600), (lp(L("u_s_stone", 0.1, semis - 2), 2200), 0.0, -7))


# ------------------------------------------------------------- the presses

def move(take):
    """A knuckle on oak with a grain of stone: a touch, 50 ms."""
    semis = (-2.3, -1.0, -1.8, -2.3)[take - 1]
    tap = lp(L("u_k_tap%d" % (take - 1), 0.07, semis), 2400)
    grain = lp(hp(L("u_s_stone", 0.03, -3 - take * 0.5), 400), 2600)
    x = sm.layer(tap, (grain, 0.0, -14))
    return fit(sm.damp(x, 0.04, hold=0.004), 0.05)


def select():
    sel = sm.layer(knock(-3), (lp(L("u_w_hammer", 0.12, -4), 3000), 0.0, -4),
                   (sm.damp(lp(L("u_i_hit", 0.1, -7), 2600), 0.06), 0.003, -9))
    return room(fit(sm.damp(sel, 0.11), 0.16), 0.35, -15, "sel", 2000)


def back():
    return room(fit(sm.damp(lp(L("u_w_door", 0.22, -5), 1100), 0.13), 0.2), 0.35, -15, "back", 1500)


def error():
    def refuse(sem):
        k = sm.layer(lp(lp(L("u_i_lock", 0.16, -6 + sem), 1300), 1600), (lp(L("u_s_slam", 0.15, -3 + sem), 1800), 0, 0))
        return fit(sm.damp(k, 0.1), 0.15)
    return room(sm.layer(refuse(0), (refuse(-2.5), 0.15, -2)), 0.3, -16, "err", 1800)


def tab():
    x = sm.layer(lp(L("r_stones01", 0.18, -7), 1700), (lp(L("u_a_swish", 0.13, -3), 2000), 0.0, -2))
    return fit(sm.damp(x, 0.13), 0.17)


def start():
    """The one big moment: an iron bolt drawn, then a vault door slammed in a stone hall."""
    bolt = lp(L("u_i_bolt", 0.24, -5), 2400)
    slam = sm.layer(L("m_slam", 0.5, -5), (L("x_bang03", 0.9, -2), 0.0, -1), (lp(L("u_w_door", 0.45, -5), 1800), 0.0, -3))
    x = sm.layer((bolt, 0.0, -7), (sm.damp(slam, 0.6, hold=0.03), 0.2))
    return room(lp(x, 3000), 1.4, -10, "start", 1600)


def slider():
    return fit(sm.layer(lp(L("u_i_hit", 0.04, -8), 2400), (lp(L("u_k_tap1", 0.04, -4), 2000), 0, -3)), 0.03)


def window_open():
    x = sm.layer(lp(L("u_w_boxopen", 0.3, -4), 2400), (knock(-5), 0.0, -5))
    return room(fit(sm.damp(x, 0.26), 0.3), 0.4, -14, "open", 1800)


def window_close():
    x = sm.layer(lp(L("u_w_close", 0.26, -4), 2200), (knock(-6), 0.0, -3))
    return room(fit(sm.damp(x, 0.2), 0.26), 0.4, -14, "close", 1800)


# ------------------------------------------------------- gear and gold

def weapon_equip():
    x = sm.layer(lp(lp(L("u_i_close", 0.4, -5), 2000), 2400), (knock(-3), 0.0, -1))
    return room(fit(sm.damp(x, 0.22), 0.36), 0.4, -15, "equip", 2000)


def quartermaster():
    """The buy: coins counted onto a wooden counter."""
    x = sm.layer((lp(L("u_c_coins", 0.3, -5), 3200), 0.0, -2), (lp(L("u_w_hammer", 0.15, -5), 2600), 0.07, -1))
    return room(fit(x, 0.36), 0.35, -16, "buy", 1800)


def gold_pickup():
    """A few coins closed in the palm: short, dark, no chime."""
    x = sm.layer(lp(L("u_c_coins", 0.16, -6), 2400), (lp(L("u_k_tap2", 0.06, -4), 2000), 0.0, -8))
    return fit(sm.damp(x, 0.12), 0.16)


def potion_pickup():
    """A clay flask set into a belt: a knock of clay, glass far under it."""
    x = sm.layer(lp(L("u_k_pot", 0.16, -3), 2400), (lp(L("u_k_glass", 0.18, -7), 2200), 0.01, -12),
                 (lp(L("u_k_tap3", 0.06, -3), 2000), 0.0, -8))
    return fit(sm.damp(x, 0.16), 0.22)


def gem_upgrade():
    """The anvil struck over a drum: stone gathering, then the blow."""
    rise = swell(lp(L("r_rock02", 0.4, -3), 1500), 0.3)
    hit = sm.layer(drum(1, -1, hand_k=1, damp=0.5), (sm.damp(lp(L("m_slam", 0.3, -7), 2600), 0.18), 0.0, -3))
    return room(sm.layer((rise, 0.0, -9), (hit, 0.28)), 0.8, -12, "up", 1600)


def gem_upgrade_fail():
    fail = sm.layer(lp(glide(L("r_break", 0.45), -3, -9), 2400), (glide(L("u_s_hit", 0.45), -2, -8), 0.02, 0))
    return room(fit(sm.damp(fail, 0.38), 0.5), 0.5, -14, "fail", 1600)


def gem_destroyed():
    """The piece shattered on the anvil: iron and stone breaking under a drum, falling."""
    x = sm.layer(sm.damp(lp(L("m_slam", 0.35, -6), 2600), 0.2), (lp(glide(L("r_break", 0.45), -4, -11), 2200), 0.0, -1),
                 (glide(L("u_s_hit", 0.45), -3, -9), 0.03, -2), (drum(2, -3, damp=0.5), 0.0, -3))
    return room(fit(sm.damp(x, 0.6, hold=0.05), 0.75), 0.6, -13, "destroyed", 1600)


def jewel_shuffle():
    """Stones tumbled in a cup and dropped on the anvil."""
    x = sm.layer((lp(L("r_stones01", 0.3, -5), 2400), 0.0, -6), (sm.damp(lp(L("m_slam", 0.2, -8), 2400), 0.1), 0.26, -2),
                 (knock(-4), 0.26, -1))
    return fit(sm.damp(x, 0.4, hold=0.28), 0.42)


def chest_open():
    """A chest broken open: wood, coins spilling, a low drum under it."""
    x = sm.layer((lp(L("u_w_boxopen", 0.37, -3), 2600), 0.0, -9), (drum(0, -2, damp=0.3), 0.0, 0),
                 (lp(L("u_c_spill", 0.5, -4), 3000), 0.14, -13), (knock(-4), 0.0, -1))
    return room(fit(sm.damp(sm.sat(x, 5.0), 0.7, hold=0.3), 0.9), 0.7, -13, "chest", 1600)


def gate_open():
    """A gate unbarred: the bolt drawn, stone grinding, the leaf knocking open."""
    x = sm.layer((lp(L("u_i_bolt", 0.3, -5), 2400), 0.0, -10), (lp(L("u_g_boulder", 0.68, -3), 1800), 0.28, -3),
                 (lp(L("u_w_door", 0.45, -5), 1800), 0.7, 0), (drum(1, -4, damp=0.4), 0.7, -3))
    return room(fit(x, 1.05), 0.9, -12, "gate", 1500)


# ------------------------------------------------------ books and bounties

def book_open():
    x = sm.layer(lp(L("u_p_open", 0.15, -4), 2400), (knock(-6), 0.0, -2), (lp(L("u_p_flip", 0.18, -5), 2600), 0.12, -9))
    return room(fit(sm.damp(x, 0.3), 0.36), 0.45, -15, "book", 1700)


def book_page():
    """A heavy page turned: paper pitched down and darkened, a knuckle of the cover under it."""
    x = sm.layer(lp(lp(hp(L("u_p_flip", 0.12, -7), 160), 1700), 1900), (lp(L("u_k_tap1", 0.05, -4), 2000), 0.0, -10))
    return fit(sm.damp(x, 0.08), 0.1)


def bounty_take():
    """A notice torn off the board: paper, then the nail's thunk."""
    x = sm.layer(lp(L("u_p_paper", 0.12, -5), 2600), (lp(L("u_w_hammer", 0.12, -5), 2400), 0.06, 0))
    return fit(sm.damp(x, 0.12, hold=0.07), 0.15)


def bounty_paid():
    """A job paid: the stamp on wood, coins, a drum under it."""
    x = sm.layer(knock(-4), (drum(2, -2, damp=0.35), 0.0, -4), (lp(L("u_c_spill", 0.45, -5), 2800), 0.1, -5))
    return room(fit(sm.damp(x, 0.5, hold=0.25), 0.6), 0.5, -14, "paid", 1700)


# --------------------------------------------------- rewards (real drums)

def quest_done():
    """Two struck drums, the second heavier, a door shut on the job."""
    d1 = sm.layer(drum(0, -1, hand_k=0, damp=0.3), (lp(L("u_w_door", 0.3, -6), 1600), 0.0, -6))
    d2 = sm.layer(drum(2, -3, hand_k=1, damp=0.55), (sm.damp(lp(L("m_slam", 0.3, -6), 2400), 0.2), 0.0, -9))
    return room(sm.layer((d1, 0.0, -3), (d2, 0.3)), 1.0, -11, "quest", 1500)


def skill_learned():
    """A drum pulled in (played backwards), the book shut, the drum struck."""
    pull = fade_in(sm.reverse(fit(lp(L("r_rock02", 0.5, -5), 1400), 0.4)), 0.12)
    x = sm.layer((pull, 0.0, -11), (L("u_p_close", 0.2, -6), 0.4, -2), (drum(1, -3, hand_k=1, damp=0.55), 0.4, 0))
    return room(x, 0.9, -12, "skill", 1500)


def skill_level_up():
    """A Skill grew: a drum pulled in, a hand drum, the struck drum (shorter than the character's level up)."""
    pull = swell(drum(0, -4, damp=0.6), 0.22)
    x = sm.layer((pull, 0.0, -8), (hand(0, -5), 0.2, -3), (drum(1, -3, hand_k=1, damp=0.6), 0.34, 0))
    return room(lp(x, 3000), 0.9, -12, "sklv", 1500)


def levelup():
    """The rise: a drum pulled in, a hand drum, then the big drum and iron struck together."""
    pull = swell(drum(0, -4, damp=0.6), 0.42)
    big = sm.layer(drum(2, -4, hand_k=1, damp=0.75), (sm.damp(lp(L("m_slam", 0.35, -6), 2400), 0.2), 0.0, -5),
                   (taiko(0, -7), 0.0, -14))
    x = sm.layer((pull, 0.0, -5), (hand(0, -5), 0.3, -4), (big, 0.44))
    return room(lp(x, 3200), 1.2, -11, "lv", 1500)


def sting(rarity):
    """The loot summary arriving: the rarer the best piece, the more drums and iron, the bigger the hall."""
    if rarity == "normal":
        x = sm.layer(lp(L("u_i_lock", 0.12, -6), 1600), (drum(0, -2, damp=0.35), 0.06, -2))
        return room(fit(x, 0.5), 0.45, -14, "st_n", 1600)
    if rarity == "uncommon":
        x = sm.layer(drum(0, -2, damp=0.3), (lp(L("u_w_boxopen", 0.3, -4), 2400), 0.0, -8),
                     (drum(1, -3, hand_k=1, damp=0.45), 0.22, 0))
        return room(fit(x, 0.8), 0.6, -13, "st_u", 1600)
    if rarity == "rare":
        x = sm.layer(drum(0, -2, damp=0.3), (drum(2, -3, damp=0.3), 0.2, -1),
                     (sm.layer(drum(1, -4, hand_k=1, damp=0.6), (sm.damp(lp(L("m_slam", 0.35, -6), 2400), 0.2), 0.0, -6)), 0.42))
        return room(x, 1.0, -12, "st_r", 1500)
    if rarity == "unique":
        breath = swell(lp(L("v_breath", 0.5, -5), 1800), 0.45)
        vault = sm.layer(L("m_slam", 0.5, -6), (lp(L("u_w_door", 0.45, -6), 1600), 0.0, -2), (taiko(2), 0.0, -6))
        x = sm.layer((breath, 0.0, -8), (drum(0, -3, damp=0.35), 0.42, -3), (drum(2, -3, damp=0.35), 0.66, -2),
                     (drum(1, -5, hand_k=1, damp=0.9), 0.92, 0), (sm.damp(vault, 0.8, hold=0.04), 0.92, -3),
                     (lp(L("r_rock02", 0.5, -6), 1400), 1.0, -10))
        return room(x, 1.6, -10, "st_x", 1400)
    raise KeyError(rarity)


# ------------------------------------------------------------- jingles

def jingle(kind):
    """Stings, not tunes: struck low drums, a door, a breath, iron."""
    if kind == "fight":
        breath = swell(lp(L("v_breath", 0.4, -4), 2000), 0.32)
        x = sm.layer((breath, 0.0, -2), (drum(0, -2, damp=0.35), 0.32, -1),
                     (sm.layer(drum(2, -3, hand_k=1, damp=0.55), (sm.damp(lp(L("m_slam", 0.3, -5), 2400), 0.18), 0.0, -5)), 0.56))
        return room(x, 0.9, -12, "j_fight", 1500)
    if kind == "round_win":
        x = sm.layer(drum(1, -2, damp=0.3), (drum(0, -3, hand_k=1, damp=0.6), 0.24, 0),
                     (lp(L("u_i_bolt", 0.24, -5), 2400), 0.24, -8))
        return room(x, 0.9, -12, "j_round", 1500)
    if kind == "hard_wave":
        x = sm.layer(drum(0, -4, damp=0.3), (drum(1, -4, damp=0.25), 0.26, 1), (drum(2, -5, damp=0.25), 0.44, 2),
                     (sm.layer(drum(0, -6, hand_k=1, damp=0.7), (lp(L("u_w_door", 0.45, -6), 1600), 0.0, -2),
                               (lp(L("r_rock02", 0.4, -7), 1400), 0.0, -8)), 0.6, 3))
        return room(x, 1.0, -11, "j_wave", 1400)
    if kind == "victory":
        vault = sm.layer(L("m_slam", 0.5, -6), (lp(L("u_w_door", 0.45, -5), 1600), 0.0, -2))
        exhale = fade_in(lp(L("v_breath", 0.5, -6), 1600), 0.08)
        x = sm.layer(drum(0, -2, damp=0.35), (drum(1, -3, damp=0.3), 0.36, -2), (drum(2, -3, damp=0.3), 0.54, -1),
                     (drum(0, -4, hand_k=1, damp=0.9), 0.78, 1), (sm.damp(vault, 0.7, hold=0.04), 0.78, -4),
                     (exhale, 1.15, -12))
        return room(x, 1.5, -10, "j_win", 1400)
    if kind == "defeat":
        door = lp(glide(L("u_w_door", 0.5), -5, -9), 1400)
        exhale = lp(glide(L("v_breath", 0.6), -5, -9), 1400)
        x = sm.layer(drum(2, -5, hand_k=1, damp=0.9), (sm.damp(door, 0.6), 0.5, -3),
                     (drum(1, -7, damp=0.7), 0.9, -3), (fade_in(exhale, 0.1), 1.0, -10))
        return room(x, 1.5, -11, "j_lose", 1300)
    raise KeyError(kind)


# ------------------------------------------------------------- the registry

def recipes():
    """id -> zero-argument function returning the raw (unleveled) sound."""
    r = {"ui_move": lambda: move(1)}
    for take in range(2, MOVE_TAKES + 1):
        r["ui_move_%d" % take] = lambda t=take: move(t)
    r.update({"ui_select": select, "ui_back": back, "ui_tab": tab, "ui_error": error, "ui_start": start,
              "ui_open": window_open, "ui_close": window_close, "ui_slider": slider,
              "weapon_equip": weapon_equip, "quartermaster": quartermaster, "gold_pickup": gold_pickup,
              "potion_pickup": potion_pickup, "gem_upgrade": gem_upgrade, "gem_upgrade_fail": gem_upgrade_fail,
              "gem_destroyed": gem_destroyed, "jewel_shuffle": jewel_shuffle, "chest_open": chest_open,
              "gate_open": gate_open, "book_open": book_open, "book_page": book_page, "bounty_take": bounty_take,
              "bounty_paid": bounty_paid, "quest_done": quest_done, "skill_learned": skill_learned,
              "skill_level_up": skill_level_up, "jingle_levelup": levelup})
    for rarity in ("normal", "uncommon", "rare", "unique"):
        r["sting_%s" % rarity] = lambda q=rarity: sting(q)
    for kind in ("fight", "round_win", "hard_wave", "victory", "defeat"):
        r["jingle_%s" % kind] = lambda k=kind: jingle(k)
    return r


def _targets():
    with open(TARGETS_PATH) as f:
        return json.load(f)


def target(name, t=None):
    """(short-term dB, blow dB, longest s) the id is made to."""
    t = t or _targets()
    if name.startswith("ui_move"):
        k = int(name.rsplit("_", 1)[1]) if name[-1].isdigit() else 1
        _, st, blow = t["ui_select"]
        return st - MOVE_UNDER + TAKE_DB[k - 1], blow - MOVE_UNDER + TAKE_DB[k - 1], CAPS["ui_move"]
    if name in RELATIVE:
        ref, db = RELATIVE[name]
        st, blow, _ = target(ref, t)
        return st + db, blow + db, CAPS[name]
    length, st, blow = t[name]
    return st, blow, CAPS.get(name, length)


def blow_db(x):
    return sm.blow_db(x)


def finish(name, x):
    """Its tail cut, its length capped, its loudness the middle of the old short-term and blow loudness,
    its peaks held under CEILING."""
    st_t, blow_t, cap = target(name)
    x = np.asarray(x, float)
    x = sm.cut_tail(x - np.mean(x), TAIL_DB)
    if len(x) > sm.n(cap):
        x = fit(x, cap)
        k = min(len(x), sm.n(min(0.06, cap * 0.25)))
        x[-k:] *= np.linspace(1, 0, k) ** 2
    if name not in FROZEN or (name.startswith("ui_") and name != "ui_start"):
        # The presses (and the new ids) are made to their short-term loudness only, as in the frames Ricardo
        # picked: they are longer than the old clicks (a little room), so an RMS over 250 ms would read
        # their tail as quietness.
        return _level(x, st_t, st_t - st_loud(x) + blow_db(x))
    c = _match_shape(x, st_t, blow_t)
    best = None
    # Where the limiter holds the sound under both old numbers, a little more compression brings it up.
    for extra, release in ((0.0, 40.0), (0.1, 40.0), (0.2, 40.0), (0.0, 20.0), (0.0, 10.0), (0.2, 10.0)):
        y = _level(_compress(x, c + extra) if c + extra else x, st_t, blow_t, release)
        miss = max(abs(st_t - st_loud(y)), abs(blow_t - blow_db(y)))
        if best is None or miss < best[0] - 0.05:
            best = (miss, y)
        if miss < 0.6:
            break
    return best[1]


## How far finish() may reshape a sound's dynamics (the exponent of its 20 ms envelope) so that its peak and
## its body stand to each other as the old sound's did, and both land near the old loudness.
SHAPE_MAX = 0.5
SHAPE_FLOOR_DB = -30.0


def _compress(x, c):
    """c > 0 lifts the quiet parts against the peaks (compression), c < 0 the reverse, by the envelope's power."""
    env = sm.envelope(x, 20.0)
    rel = np.clip(env / (env.max() or 1.0), sm.gain(SHAPE_FLOOR_DB), 1.0)
    return x * rel ** (-c)


def _level(x, st_t, blow_t, release_ms=40.0):
    g = 0.0
    y = x
    for _ in range(24):
        y = limit(x * sm.gain(g), release_ms=release_ms)
        d = ((st_t - st_loud(y)) + (blow_t - blow_db(y))) / 2.0
        if abs(d) < 0.05:
            break
        g += d
    return y


def _match_shape(x, st_t, blow_t):
    """The envelope exponent (within SHAPE_MAX) that makes short-term minus blow loudness `want`, as the old
    sound's was, measured after the limiter."""
    want = st_t - blow_t

    def gap(c):
        y = _level(_compress(x, c) if c else x, st_t, blow_t)
        return (st_loud(y) - blow_db(y)) - want
    if abs(gap(0.0)) < 1.0:
        return 0.0
    lo, hi = -SHAPE_MAX, SHAPE_MAX
    g_lo, g_hi = gap(lo), gap(hi)
    if g_lo * g_hi > 0:
        return lo if abs(g_lo) < abs(g_hi) else hi
    for _ in range(10):
        mid = (lo + hi) / 2.0
        g = gap(mid)
        if (g > 0) == (g_lo > 0):
            lo, g_lo = mid, g
        else:
            hi = mid
    return round((lo + hi) / 2.0, 3)


def render(name, fn=None):
    fn = fn or recipes()[name]
    return finish(name, fn())


def freeze():
    """Writes every frozen id's length and loudness from today's bank (run once, before a rollout)."""
    sys.path.insert(0, os.path.dirname(HERE))
    import sound_audit as sa
    bank, rate = sa.read_bank()
    out = {}
    for name in FROZEN:
        x = bank[name]
        out[name] = [round(len(x) / rate, 4), round(st_loud(x), 2), round(blow_db(x), 2)]
    with open(TARGETS_PATH, "w") as f:
        f.write("{\n" + ",\n".join('  "%s": [%s, %s, %s]' % (k, v[0], v[1], v[2]) for k, v in sorted(out.items())) + "\n}\n")
    print("%d ids frozen into %s" % (len(out), TARGETS_PATH))


if __name__ == "__main__":
    if "--freeze" in sys.argv:
        freeze()
    elif "--cut" in sys.argv:
        cut(sys.argv[sys.argv.index("--cut") + 1])
    else:
        print("\n".join(sorted(recipes())))
