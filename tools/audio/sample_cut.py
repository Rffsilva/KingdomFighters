"""Cuts the recordings the sampled sound frames use out of the CC0 packs, into tools/audio/samples/
(mono, 32 kHz, 16-bit WAV, trimmed to the onset, peak at -1 dBFS, a short fade at the end), and
writes tools/audio/samples/SOURCES.md from each pack's page (title, author, submitter, licence).

  python3 -I tools/audio/sample_cut.py <packs folder> <pages folder>

<packs folder> holds each pack unpacked under its opengameart.org slug; <pages folder> holds the
pack pages read by tools/audio/sample_pages.py (meta.json). Only CC0 packs may be cut: a pack whose
page names any other licence is refused. The packs are data: they are decoded by ffmpeg and never
run. Re-running gives the same files.

Each clip: (pack slug, path in the pack, start, length). start None cuts from the onset (the first
sample at a tenth of the peak, less PRE_ROLL); "peak" cuts from the loudest moment (the
envelope's peak, less PEAK_PRE: a recording whose swing or wind up comes before its hit); a number is
seconds into the file (for a file holding several hits).
"""
import json
import os
import subprocess
import sys
import wave

import numpy as np

SR = 32000
PRE_ROLL = 0.003
PEAK_PRE = 0.004
FADE = 0.15
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "samples")

PUNCH = "37-hitspunches"
SWORD = "20-sword-sound-effects-attacks-and-clashes"
SHIELD = "10-impactshield-blocks"
FANTASY = "fantasy-weapons-and-apparel-sfx-library"
SPLAT = "8-wet-squish-slurp-impacts"
BFH = "75-cc0-breaking-falling-hit-sfx"
RPG80 = "80-cc0-rpg-sfx"
RPG50 = "50-rpg-sound-effects"
SWISH = "swishes-sound-pack"
BAMBOO = "swish-bamboo-stick-weapon-swhoshes"
BANG = "25-cc0-bang-firework-sfx"
WOOD35 = "35-wooden-crackshitsdestructions"
WM2 = "wood-and-metal-sound-effects-volume-2"
CC2 = "100-cc0-sfx-2"
MAGIC = "magic-spell-sfx"
EXPL = "explosion-0"
## The rollout's raw material (2026-11-12): air, elements, bone, falls, breath.
AIR = "air-whoosh"
COMBAT150 = "150-combat-sound-effects"
FIRE_CATCH = "catching-fire"
ICE_SHATTER = "ice-breakingshattering"
ICE_SPELLS = "ice-spells"
ZAP = "electricity-game-sound-pack"
BUZZ = "electric-buzz"
CHANT = "creepy-incoherent-chanting"
CREATURE = "80-cc0-creature-sfx"
DARK = "3-dark-magic-spells"
DRAIN = "energy-drain"
WATER = "40-cc0-water-splash-slime-sfx"
ROCK = "breaking-rock"
CAVE = "cave-in"
BONE_DEEP = "deep-bone-crackbreak-sfx"
BONE_WET = "fleshy-bone-breaksnap-sfx"
CRUNCH = "5-break-crunch-impacts"
TOWEL_FLOOR = "12-wet-towel-hittingfallingpunching-floor-sounds"
TOWEL_BODY = "40-wet-towel-clubpoundhitattack-sounds"
EXPL4 = "explosions-4"
EXPL8 = "explosion-8"
MW100 = "100-cc0-metal-and-wood-sfx"
METAL_IMP = "metal-impact-sounds"
BONES2 = "bones-2"
THWACK = "thwack-sounds"

## role prefix: p punch (fist and body), k knock (wood, the body band), c crack (bone and splinter),
## b blade (a cut), f flesh (wet), m metal (a clash), s shield (a block), w swing (air), x boom,
## e element (fire, magic), d drop (a body falling), r rubble (debris).
CLIPS = {
    "p_hit01": (PUNCH, "hits/hit01.mp3.flac", "peak", 0.5),
    "p_hit04": (PUNCH, "hits/hit04.mp3.flac", "peak", 0.5),
    "p_hit05": (PUNCH, "hits/hit05.mp3.flac", "peak", 0.6),
    "p_hit12": (PUNCH, "hits/hit12.mp3.flac", "peak", 0.5),
    "p_hit14": (PUNCH, "hits/hit14.mp3.flac", "peak", 0.5),
    "p_hit15": (PUNCH, "hits/hit15.mp3.flac", "peak", 0.5),
    "p_hit16": (PUNCH, "hits/hit16.mp3.flac", "peak", 0.6),
    "p_hit18": (PUNCH, "hits/hit18.mp3.flac", "peak", 0.5),
    "p_hit21": (PUNCH, "hits/hit21.mp3.flac", "peak", 0.6),
    "p_hit31": (PUNCH, "hits/hit31.mp3.flac", "peak", 0.5),
    "k_wood01": (CC2, "sfx100v2_wood_hit_01.ogg", "peak", 0.35),
    "k_wood02": (CC2, "sfx100v2_wood_hit_02.ogg", None, 0.35),
    "k_bfh01": (BFH, "bfh1_wood_hit_01.ogg", None, 0.25),
    "k_bfh02": (BFH, "bfh1_wood_hit_02.ogg", "peak", 0.28),
    "k_hit06": (BFH, "bfh1_hit_06.ogg", None, 0.45),
    "c_crack09": (WOOD35, "wood_impact/crack09.mp3.flac", "peak", 0.45),
    "c_wood15": (WM2, "wood_and_metal_vol.2/wood15.aif", None, 0.4),
    "b_sword3": (SWORD, "sword - StarNinjas/sword.3.ogg", "peak", 0.45),
    "b_sword4": (SWORD, "sword - StarNinjas/sword.4.ogg", "peak", 0.45),
    "b_sword6": (SWORD, "sword - StarNinjas/sword.6.ogg", None, 0.45),
    "b_slice": (RPG50, "OGG/knifeSlice.ogg", "peak", 0.45),
    "b_chop": (RPG50, "OGG/chop.ogg", None, 0.24),
    "f_splat03": (SPLAT, "impsplat/impactsplat03.mp3.flac", "peak", 0.6),
    "f_splat04": (SPLAT, "impsplat/impactsplat04.mp3.flac", "peak", 0.6),
    "f_splat05": (SPLAT, "impsplat/impactsplat05.mp3.flac", "peak", 0.7),
    "f_splat07": (SPLAT, "impsplat/impactsplat07.mp3.flac", "peak", 0.45),
    "m_clash5": (SWORD, "sword_clash.5.ogg", "peak", 0.4),
    "m_clash8": (SWORD, "sword_clash.8.ogg", "peak", 0.4),
    "m_skc14": (FANTASY, "sfx/sword-knife-clash-14.wav", None, 0.4),
    "m_skc15": (FANTASY, "sfx/sword-knife-clash-15.wav", None, 0.4),
    "m_skc20": (FANTASY, "sfx/sword-knife-clash-20.wav", "peak", 0.4),
    "s_imp3": (SHIELD, "impact.3.ogg", "peak", 0.45),
    "s_imp6": (SHIELD, "impact.6.ogg", "peak", 0.4),
    "s_imp7": (SHIELD, "impact.7.ogg", "peak", 0.4),
    "s_imp8": (SHIELD, "impact.8.ogg", "peak", 0.4),
    "w_swish3": (SWISH, "swishes/swish-3.wav", None, 0.15),
    "w_swish6": (SWISH, "swishes/swish-6.wav", None, 0.15),
    "w_swish9": (SWISH, "swishes/swish-9.wav", None, 0.2),
    "w_swosh11": (BAMBOO, "swosh-11.flac", None, 0.32),
    "w_swosh14": (BAMBOO, "swosh-14.flac", None, 0.41),
    "w_swosh20": (BAMBOO, "swosh-20.flac", None, 0.45),
    "w_swosh28": (BAMBOO, "swosh-28.flac", None, 1.2),
    "x_bang03": (BANG, "bang_03.ogg", None, 0.9),
    "x_bang10": (BANG, "bang_10.ogg", "peak", 0.9),
    "x_cannon02": (BANG, "cannon_02.ogg", "peak", 1.0),
    "x_expl": (EXPL, "explosion.wav", None, 0.9),
    "e_fire07": (RPG80, "spell_fire_07.ogg", "peak", 0.65),
    "e_fire02": (RPG80, "spell_fire_02.ogg", "peak", 0.9),
    "e_magic1": (MAGIC, "magical_1_0.ogg", None, 1.0),
    "d_wood17": (WOOD35, "wood_impact/impactwood17.mp3.flac", "peak", 0.8),
    "d_jump02": (FANTASY, "sfx/boots-leather-jump-02.wav", "peak", 0.5),
    "r_rock02": (BFH, "bfh1_rock_falling_02.ogg", None, 0.5),
    "r_stones01": (RPG80, "stones_01.ogg", None, 0.68),
    # The rollout (2026-11-12). a air (a swing's breath), i ice, l lightning, h holy (a choir), q arcane
    # (a dark warp), n nature and poison (wet), v voice (a breath), t thud (a body falling).
    "a_whoosh": (AIR, "whoosh2_0.wav", 0.66, 1.1),
    "a_air02": (CC2, "sfx100v2_air_02.ogg", None, 1.0),
    "a_air03": (CC2, "sfx100v2_air_03.ogg", None, 0.28),
    "a_slice": (COMBAT150, "01_combat_melee/knife_slice2_48kHz_16bit_0.56s_d1b73212_s03.wav", None, 0.5),
    "a_cloth": (RPG50, "OGG/cloth1.ogg", None, 0.5),
    "a_feather": (FANTASY, "sfx/arrow-feathers-03.wav", None, 0.25),
    "e_fire03": (RPG80, "spell_fire_03.ogg", None, 1.1),
    "e_fire04": (RPG80, "spell_fire_04.ogg", None, 1.2),
    "e_flame": (FIRE_CATCH, "flame_0.ogg", None, 0.45),
    "e_whump": (COMBAT150, "04_magic_spells/Fire Spell Impact 3_s06.wav", None, 1.2),
    "i_shat1": (ICE_SHATTER, "IceShatters/LedasLuzta.ogg", None, 0.6),
    "i_shat4": (ICE_SHATTER, "IceShatters/LedasLuzta4.ogg", None, 0.9),
    "i_ice": (ICE_SPELLS, "ice.wav", None, 1.0),
    "i_snap": (ICE_SPELLS, "coldsnap.wav", None, 0.8),
    "i_glass": (COMBAT150, "03_explosions_destruction/BreakGlass_01_s01.wav", None, 0.36),
    "l_thunder": (CC2, "sfx100v2_thunder_01.ogg", 0.66, 1.6),
    "l_zap": (ZAP, "groundhit.wav", None, 0.28),
    "l_buzz": (BUZZ, "buzz_0.ogg", None, 0.8),
    "l_strike": (COMBAT150, "04_magic_spells/Lightning Spell Impact 5_s06.wav", None, 1.2),
    "h_chant17": (CHANT, "chant17.wav", "peak", 1.4),
    "h_chant22": (CHANT, "ethereal_chant_Subclip 22_22.wav", "peak", 1.4),
    "h_ooh": (CREATURE, "ooh.ogg", None, 0.4),
    "q_fout": (DARK, "dark_magic/fout-02.flac", None, 1.2),
    "q_drain": (DRAIN, "qubodup-PowerDrain/ogg/qubodup-PowerDrain.ogg", None, 1.2),
    "q_grav": (COMBAT150, "03_explosions_destruction/GravityBomb_01_s01.wav", None, 0.77),
    "n_splash": (WATER, "splash_03.ogg", None, 0.77),
    "n_slime": (WATER, "slime_09.ogg", None, 0.6),
    "n_plant": (COMBAT150, "04_magic_spells/Plant Spell Impact 3_s07.wav", None, 1.2),
    "n_wcrack": (MW100, "wood_cracking_02.ogg", None, 0.25),
    "r_break": (ROCK, "rock_break_0.ogg", None, 0.45),
    "r_cavein": (CAVE, "cave_in_-_starninjas_0.ogg", None, 1.0),
    "r_earth": (COMBAT150, "04_magic_spells/Earth Spell Impact 4_s07.wav", None, 1.2),
    "r_rockbrk": (BFH, "bfh1_rock_breaking_01.ogg", None, 1.0),
    "c_deep6": (BONE_DEEP, "Deep Break 6.wav", "peak", 0.5),
    "c_deep1": (BONE_DEEP, "Deep Break 1.wav", "peak", 0.6),
    "c_wet4": (BONE_WET, "Wet Break 4.wav", None, 0.6),
    "c_wet2": (BONE_WET, "Wet Break 2.wav", None, 0.6),
    "c_crunch4": (CRUNCH, "impcrunch/impactcrunch04.mp3.flac", "peak", 0.5),
    "c_bones": (BONES2, "bones-2.ogg", None, 1.1),
    "t_floor10": (TOWEL_FLOOR, "wet_towel_on_floor/wet_towel_on_floor-10.flac", None, 0.6),
    "t_floor05": (TOWEL_FLOOR, "wet_towel_on_floor/wet_towel_on_floor-05.flac", None, 0.4),
    "t_floor02": (TOWEL_FLOOR, "wet_towel_on_floor/wet_towel_on_floor-02.flac", None, 0.5),
    "p_towel05": (TOWEL_BODY, "wet_towel_on_body/wet_towel_on_body-05.flac", None, 0.4),
    "p_towel26": (TOWEL_BODY, "wet_towel_on_body/wet_towel_on_body-26.flac", None, 0.5),
    "p_towel27": (TOWEL_BODY, "wet_towel_on_body/wet_towel_on_body-27.flac", None, 0.5),
    "p_kmed": (COMBAT150, "01_combat_melee/impact_punch_medium_002_48kHz_16bit_0.42s_212c5895_s02.wav", None, 0.42),
    "v_breath": (CREATURE, "breath.ogg", None, 0.6),
    "x_crunch": (COMBAT150, "03_explosions_destruction/explosion_crunch_002_48kHz_16bit_1.26s_e0852ce0_s04.wav", None, 1.0),
    "x_expl4": (EXPL4, "explosions4.ogg", None, 0.56),
    "x_expl8": (EXPL8, "explosion_1.wav", None, 0.74),
    "m_slam": (MW100, "metal_slam_01.ogg", None, 0.5),
    "m_thud": (METAL_IMP, "thud3.wav", None, 0.42),
    "k_thwack": (THWACK, "PCM/thwack-02.wav", None, 0.21),
}


def decode(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(np.float64)


def cut(x, start, length):
    x = x - x.mean()
    if start is None:
        on = int(np.argmax(np.abs(x) > 0.1 * np.abs(x).max()))
        a = max(0, on - int(PRE_ROLL * SR))
    elif start == "peak":
        w = int(0.006 * SR)
        env = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, mode="same"))
        a = max(0, int(np.argmax(env)) - int(PEAK_PRE * SR))
    else:
        a = int(start * SR)
    y = x[a:a + int(length * SR)].copy()
    k = max(1, int(len(y) * FADE))
    y[-k:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    y[:32] *= np.linspace(0, 1, 32)
    return y / (np.abs(y).max() or 1.0) * 10 ** (-1 / 20.0)


def write_wav(path, y):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())


def main():
    packs, pages = sys.argv[1], sys.argv[2]
    meta = json.load(open(os.path.join(pages, "meta.json")))
    os.makedirs(OUT, exist_ok=True)
    for slug in sorted({c[0] for c in CLIPS.values()}):
        if meta[slug]["licenses"] != ["CC0"]:
            sys.exit("%s is not CC0 only: %s" % (slug, meta[slug]["licenses"]))
    total = 0
    lines = ["# Sampled sound sources", "",
             "Every clip in this folder is cut by `tools/audio/sample_cut.py` from a pack on OpenGameArt.org whose page",
             "names **CC0** (public domain) and no other licence, checked when the clip was cut (2026-11-12). CC0 asks",
             "for no credit; this list keeps it anyway. Author is the page's Author field, Submitter its uploader.", "",
             "| Clip | Source file | Pack | Page | Author (submitter) | Licence |", "|---|---|---|---|---|---|"]
    for name, (slug, rel, start, length) in sorted(CLIPS.items()):
        y = cut(decode(os.path.join(packs, slug, rel)), start, length)
        path = os.path.join(OUT, name + ".wav")
        write_wav(path, y)
        total += os.path.getsize(path)
        m = meta[slug]
        who = m["author"] if m["author"] == m["submitter"] else "%s (%s)" % (m["author"], m["submitter"])
        lines.append("| `%s.wav` | `%s` | %s | https://opengameart.org/content/%s | %s | CC0 |" % (
            name, rel, m["title"], slug, who))
    lines += ["", "The pack *150 Combat Sound Effects* gathers sounds from other CC0 sources; its LICENSES.txt names the",
              "source of each file by the postfix of its name (`_s02` Kenney, Impact Sounds; `_s03` Kenney, RPG Audio;",
              "`_s04` Kenney, Sci-fi Sounds; `_s06` lentikula, Basic Spell Impacts; `_s07` lentikula, Druid Spell Impacts;",
              "`_s01` CoMiGo, Bleeps and Bloops), every one CC0 1.0."]
    # The menu sounds' clips (tools/audio/sfx_menu.py --cut) keep their own section at the end.
    src = os.path.join(OUT, "SOURCES.md")
    mark = "<!-- menu sounds: written by tools/audio/sfx_menu.py --cut -->"
    menu = open(src).read() if os.path.exists(src) else ""
    menu = "\n" + menu[menu.index(mark):] if mark in menu else ""
    with open(src, "w") as f:
        f.write("\n".join(lines) + "\n" + menu)
    print("%d clips, %.0f KB" % (len(CLIPS), total / 1024.0))


if __name__ == "__main__":
    main()
