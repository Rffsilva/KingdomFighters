"""The game's music: thirteen original looping tracks, synthesized from
code. Since 2026-11-07 they are all in the "Dread" style Ricardo picked:
dark modes (aeolian, phrygian, harmonic minor), low leads (a low horn,
cellos, a low whistle), a dark choir, drones, tolling bells and distant
taiko, 2:20 to 2:40 loops, the weight in the band phones play (voices in
synth32.py; the rules in .claude/skills/sound-bible).

Since Ricardo's first listen (2026-11-07: "too much trumpet vibe", more bass
and adrenaline, the gods "flat") no track has a horn: where the table says
horn, `marcato` low strings play it; and every boss and god theme runs
through fight() (double time, a bass ostinato, war drums, builds).

Since 2026-11-10 every land has a signature instrument (SIGNATURE, sign()):
the marcato and the cello are the Kingdom's; in a land's tracks the part the
table below calls horn or low strings is played by the land's own voice (the
goblins' wheel fiddle, the skeletons' grave glass, the orcs' horse-head
fiddle, the trolls' stone voice, the demons' ash reed, the dragonkin's long
zither), and the land's hall has its own air (HALLS).

Since 2026-11-11 one tune runs through the game (FAMILY_CALL, FAMILY_ANSWER,
the cradle song Ricardo picked): the lands play only its call, bent on their instrument
(BEND, weave()); the whole tune is the courtyard's, the lullaby's and a
fallen god's; a god's theme (GOD_THEME) lies in four pieces under its field
bosses. The stings, camp tunes and lullaby (audio/theme/) and the keys the
Perfect parry is tuned to (score(), read from the table below) are rendered
by gen_audio.py --theme.

  title          D aeolian, 60 bpm. The family's call (never its answer) on low strings, cellos, dark choir, drone, taiko (Dread).
  courtyard      E phrygian, 60 bpm. Low horn, cellos, a dark choir, a drone, a toll, distant taiko (Dread, 2026-11-07).
  hall           E aeolian, 50 bpm. The throne room: the family's tune at rest, a lone cello, the Kingdom's low strings, a soft choir, a drone; no brass, no bells (the castle, 2026-11-12).
  siege          D aeolian, 100 bpm. Defend the castle: the family's call bent into a march on low strings, cellos, war drums and low toms marching (Dread, 2026-11-11).
  battle         E phrygian_dom, 132 bpm. Low string ostinato, taiko, low horn, choir (Dread).
  training       A aeolian, 92 bpm. Pizzicato walk, rim clicks, cellos, low horn (Dread).
  arena          D phrygian, 140 bpm. Survive: tremolo strings, taiko and kicks, horn, choir (Dread).
  boss           C harmonic, 120 bpm. Taiko, a circling horn, a chanting choir, a toll (Dread).
  crypt          C# aeolian, 72 bpm. Drips, a heartbeat, the goblins' wheel fiddle over a cello, a whistle far off (Dread).
  graveyard      F# phrygian, 66 bpm. Rattling pizzicato, a lament on the grave glass over a cello, a cracked music box (Dread).
  warcamp        A phrygian, 104 bpm. Throat-sung drone, war drums, the horse-head fiddle's call, a chant (Orcs, Dread).
  troll_caverns  C aeolian, 60 bpm. A drone, a cave organ, the stone voice, dripping metal (Trolls, Dread).
  ember_forge    F# phrygian_dom, 120 bpm. Anvils, an organ, the ash reed, a chanting choir (Demons, Dread).
  dragons_roost  B harmonic, 112 bpm. A galloping taiko, racing tremolo, the long zither, full choir (Dragonkin, Dread).

  scrapmoor      D phrygian, 88 bpm. Low whistle over the wheel fiddle's drone, plucked pedal, limping drum, scraped metal (the goblin lands, Dread).

Boss themes (60 to 90 s loops, one per boss, from its personality):

  boss_choir         D phrygian, 54 bpm. The Hollow Choir: a drowned plainchant, a new voice and key each phrase.
  boss_knell         G aeolian, 56 bpm. Knell: a funeral march, tolling bell, muffled drum, shovel scrape.
  boss_marrow        A harmonic, 126 bpm. Sir Marrow-and-Wren: a cruel waltz, harpsichord, rapier taps, the wren.
  boss_cartographer  B locrian, 90 bpm. The Bone Cartographer: clock and quill, a music box changing every beat.
  ember_cinderwick   E aeolian, 108 bpm. Cinderwick: a clerk's slow waltz, a clock tick, a rising muted horn.
  ember_brimstone    C# phrygian, 50 bpm. Lady Brimstone: lava breathing, a high warning, a brass flood, the ebb.
  ember_magistrate   G phrygian, 64 bpm. The Ashen Magistrate: organ, gavel, a chant on one note, dead silence.
  ember_axel         D phrygian, 150 bpm. Forgeborn Axel: a heavy 6/8 of anvils and bellows, low power chords.
  boss_brakka        D aeolian, 64 bpm. Brakka Skullbanner: a marching dirge, a snare, a lone whistle for the dead.
  boss_urzha         E phrygian, 100 bpm. Urzha Warchanter: drums that add a layer every four bars, then the slam.
  boss_gorrek        A aeolian, 96 bpm. Gorrek Cleaver-Twin: a call and its mirror on low strings, blades for drums.
  boss_hakka         B phrygian, 110 bpm. Bloodrage Hakka: breathing and a war drum that doubles, then brass screams.
  boss_snaggle       G phrygian, 100 bpm. Snaggle the Pit Queen: a limping gallop, a rumble, the boar's bell.
  boss_fenwick       D harmonic, 112 bpm. Old Fenwick: a clockwork of pizzicato and ratchets, a crooked music box.
  boss_gutrot        F aeolian, 84 bpm. Gutrot the Cart Baron: a pompous oom-pah march, creaking wheels, a charge roll.
  boss_mazka         E phrygian_dom, 132 bpm. Mazka Flamecaller: a hypnotic 6/8 of hand drums, a hex on a whistle.

The gods (godlike: full choir, horns in octaves, organ, great drums, a hall):

  boss_morwen        F# aeolian, 56 bpm. Morwen: a requiem, a voice more at each rebirth, a heartbeat between.
  ember_zulvahar     Bb phrygian, 72 bpm. Zul'Vahar: one theme rebuilt for each of his five clauses.
  boss_skrabba       D phrygian, 76 bpm. Skrabba: greed made huge, organ, horns, coins, her court's whistle.
  boss_mossback      A aeolian, 58 bpm. Mossback: slow, damp, patient: bowed cellos, a bog drone, wooden clacks, a choir that swells with the moss.
  boss_boulderchin   D phrygian, 96 bpm. Boulderchin: a lumbering 6/8 stomp, deep toms, a sling whistle before each volley, the beat gone when the stock is.
  boss_greasetooth   A phrygian, 84 bpm. Greasetooth: a queasy 6/8 swing, two saws a hair apart, bubbling bass, a choking drone that climbs.
  boss_stalagmaw     E phrygian, 80 bpm. Stalagmaw: a ringing cave, scraped metal and stone knocks, a growl; the enrage grinds.
  ulgrim_1           D aeolian, 50 bpm. Ulgrim I: the Heave, a heartbeat under a cathedral drone and a stone choir.
  ulgrim_2           D aeolian, 60 bpm. Ulgrim II: the walls close, a grinding that climbs.
  ulgrim_3           D aeolian, 66 bpm. Ulgrim III: the slope, a falling figure a step lower every bar.
  ulgrim_4           D aeolian, 70 bpm. Ulgrim IV: four quarters, four voices passing the chord's notes round.
  ulgrim_5           D aeolian, 64 bpm. Ulgrim V: the Mountain stands, the whole choir and a bell on every strike.
  gorthak_1          E phrygian, 84 bpm. Gor'Thak I: the shield wall, stamping and a deep horn.
  gorthak_2          E phrygian, 120 bpm. Gor'Thak II: the pikes, a staccato march.
  gorthak_3          E phrygian, 60 bpm. Gor'Thak III: the siege, thuds and a groaning choir.
  gorthak_4          E phrygian, 150 bpm. Gor'Thak IV: the wolves, a stampede of drums.
  gorthak_5          E phrygian, 64 bpm. Gor'Thak V: the Maw opens, a roar, one voice, then the host.

The dungeon bosses (boss_<unit id>, played when the boss wakes):

  boss_goblin_warlord         C phrygian. Gruk Crown-of-Nails: war drums, a brute's horn, shouted chant.
  boss_goblin_hexmaster       B phrygian_dom. Zhog the Hexmaster: a hex on a whistle, hand drums, bowed metal.
  boss_goblin_bomb_king       G harmonic. Boom the Bomb King: a ticking fuse, an oom-pah, the bang.
  boss_skeleton_bone_king     E aeolian. The Bone King: a dead king's dirge, organ, toll, rattling bones.
  boss_skeleton_lich          C# locrian. The Lich: a cold choir, a music box in orbit, bowed metal.
  boss_skeleton_grave_knight  D aeolian. The Grave Knight: a martial snare, a knight's horn.
  boss_orc_warchief           A phrygian. Throk Bloodaxe: throat-sung drone, war drums, horn.
  boss_orc_bonecaller         F# phrygian. Grasha the Bonecaller: a ghost wail, rattles, throat song.
  boss_orc_siegebreaker       D phrygian. Dukar Ironjaw: ram thuds, anvils, a battle horn.
  boss_troll_mountain         C aeolian. Mogrash the Mountain: one huge drum, a slow horn, organ.
  boss_troll_bog              Bb phrygian. Murkgut the Bog Troll: bubbling plucks, a swamp whistle.
  boss_troll_frost            F# aeolian. Frostgrim the Ice Troll: icy music box, glass, a cold horn.
  boss_demon_forgelord        E phrygian_dom. Azrakul the Forgelord: anvils, organ, the smith-king's horn.
  boss_demon_ashwitch         C harmonic. Vexara the Ashen Witch: a dance of death in 3.
  boss_demon_pitwarden        G locrian. Malphas the Pit Warden: rattling chains, a warden's whistle.
  boss_skaldrake      G aeolian, 66 bpm. Skaldrake: thunder rolls, a circling bowed-metal glide, held silence, the crash.
  boss_emberquill     C aeolian, 58 bpm. Emberquill: breathing bass, a choir that sours, popping embers.
  boss_ossuun         E phrygian, 72 bpm. Ossuun: a low chant, bone clicks, a slow pipe, a quickening heartbeat.
  boss_vael           F# aeolian, 44 bpm. Glacial Vael: glass, a held choir, a very low swell, ice cracks.
  boss_aurelion       A dorian, 52 bpm. The Sky Roost before the fight: a drone, far choir, one bell.
  boss_aurelion_1     A dorian, 58 bpm. Aurelion I, the dive: airy, a far choir, a golden bell.
  boss_aurelion_2     A dorian, 96 bpm. Aurelion II, the storm: thunder percussion, rods ringing.
  boss_aurelion_3     A dorian, 120 bpm. Aurelion III, the wing: a driving ostinato under a rushing wind.
  boss_aurelion_4     A dorian, 100 bpm. Aurelion IV, brood and beam: a rising sunbeam over snapping rhythms.
  boss_aurelion_5     A dorian, 72 bpm. Aurelion V, the last sky: everything, stripping to choir and bell.
  boss_dragonkin_wyrm         B harmonic. The Elder Wyrm: horns in octaves, a high choir, great drums.
  boss_dragonkin_ember        D phrygian. Skarn the Ember Drake: a galloping flight, racing strings.
  boss_dragonkin_frost        A aeolian. Nyssara the Frost Wyrm: a winter choir, a music box, glass.

Every melody here is composed for this game; none quotes another work.

Notation. A bar is 16 steps (sixteenth notes). A melody bar is a string of
tokens `NOTE:steps` ('-' is a rest, steps default to 1) that must add up to
16, or the render stops with an error. Chords are named (Am, F, B7, Em, D7,
Gm, Bb...) and the accompaniment is built from them by the helpers below.
"""
import numpy as np

import synth as s
import synth32 as s32
from synth import note

MUSIC_SR = 32000
## The loudness every track is brought to (root mean square, full scale 1).
TARGET_RMS = 0.2
STEPS = 16

CHORD_TONES = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "dim": [0, 3, 6]}
_ROOTS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def chord_midi(symbol, octave):
    """'Am' in octave 3 -> MIDI numbers of the chord's tones, root first."""
    root = _ROOTS[symbol[0]]
    i = 1
    while i < len(symbol) and symbol[i] in "#b":
        root += 1 if symbol[i] == "#" else -1
        i += 1
    tones = CHORD_TONES[symbol[i:]]
    base = 12 * (octave + 1) + root
    return [base + t for t in tones]


def midi_freq(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


# --- Reading patterns --------------------------------------------------

def parse_bar(text):
    """'D5:3 D5:1 F5:4 -:8' -> [(start_step, steps, note name)], 16 steps."""
    events, at = [], 0
    for token in text.split():
        name, _, length = token.partition(":")
        length = int(length) if length else 1
        if name not in ("-", "r"):
            events.append((at, length, name))
        at += length
    if at != STEPS:
        raise ValueError("bar adds up to %d steps, not %d: %s" % (at, STEPS, text))
    return events


def melody(bars, vel=1.0):
    """Melody bars (strings) -> events (start_step, steps, freq, velocity)."""
    out = []
    for b, text in enumerate(bars):
        for start, length, name in parse_bar(text):
            out.append((b * STEPS + start, length, note(name), vel))
    return out


def half_bars(chords):
    """['Am', 'F', ('Am', 'B7')] -> one (chord, first step, steps) per half or
    whole bar; a tuple is two chords sharing a bar."""
    out, at = [], 0
    for c in chords:
        if isinstance(c, tuple):
            out.append((c[0], at, STEPS // 2))
            out.append((c[1], at + STEPS // 2, STEPS // 2))
        else:
            out.append((c, at, STEPS))
        at += STEPS
    return out


def arpeggio(chords, octave=4, pattern=(0, 1, 2, 1), length=1, vel=0.8, span=None):
    """Chord tones in a repeating pattern, one per `length` steps (the
    pulse channel's broken chords)."""
    out = []
    for symbol, start, steps in half_bars(chords):
        tones = chord_midi(symbol, octave)
        tones = tones + [t + 12 for t in tones]
        for k in range(0, steps, length):
            idx = pattern[(k // length) % len(pattern)]
            out.append((start + k, length, midi_freq(tones[idx % len(tones)]), vel))
    return out


def stabs(chords, hits, octave=4, length=1, vel=0.8):
    """Short chords on the given steps of every bar (house stabs): each tone
    of the chord is its own event."""
    out = []
    for symbol, start, steps in half_bars(chords):
        for h in hits:
            if start <= (start // STEPS) * STEPS + h < start + steps:
                step = (start // STEPS) * STEPS + h
                for m in chord_midi(symbol, octave):
                    out.append((step, length, midi_freq(m), vel * 0.7))
    return out


def pad(chords, octave=3, vel=0.5):
    """Held chords, every tone for the whole bar."""
    out = []
    for symbol, start, steps in half_bars(chords):
        for m in chord_midi(symbol, octave):
            out.append((start, steps, midi_freq(m), vel))
    return out


def bass_line(chords, rhythm, octave=2):
    """A bass pattern from the chords. `rhythm` is a bar of tokens where
    the names are chord degrees instead of notes: 'r' root, 'o' root an
    octave up, '3' third, '5' fifth, '7' seventh (or octave), '-' rest."""
    out = []
    for symbol, start, steps in half_bars(chords):
        tones = chord_midi(symbol, octave)
        degree = {"r": tones[0], "o": tones[0] + 12, "3": tones[1], "5": tones[2],
                  "7": tones[3] if len(tones) > 3 else tones[0] + 12, "d": tones[0] - 12}
        at = 0
        for token in rhythm.split():
            name, _, length = token.partition(":")
            length = int(length) if length else 1
            if name != "-" and at < steps:
                out.append((start + at, length, midi_freq(degree[name]), 1.0))
            at += length
            if at >= steps:
                break
    return out


def drum_bars(bars):
    """Drum bars: 16 characters each, k kick, K hard kick, s snare, g ghost
    snare, x clap, h hat, e quiet hat, o open hat, t / T / u toms, c crash,
    C crash and kick together, r ride, d taiko, m rim, a handpan (an anvil until 2026-11-11), f frame drum, j shaker, '.' nothing."""
    out = []
    for b, text in enumerate(bars):
        assert len(text) == STEPS, text
        for i, ch in enumerate(text):
            at = b * STEPS + i
            if ch == ".":
                continue
            if ch == "g":
                out.append((at, 1, "s", 0.3))
            elif ch == "e":
                out.append((at, 1, "h", 0.45))
            elif ch == "C":
                out.append((at, 1, "c", 1.0))
                out.append((at, 1, "K", 1.0))
            else:
                out.append((at, 1, ch, 1.0))
    return out


def harmonize(events, chords, below=(3, 5), vel_scale=0.6, shift=0):
    """A second voice under (or over, with `shift` octaves) a melody, every
    note a chord tone of the chord sounding at that step, 3 to 5 semitones
    below the melody when one fits (a third or a fourth): the pulse channel
    that doubles the theme like a brass section."""
    spans = half_bars(chords)
    out = []
    for start, steps, freq, vel in events:
        symbol = next(c for c, at, n in spans if at <= start < at + n)
        midi = round(69 + 12 * np.log2(freq / 440.0))
        tones = [m + 12 * o for m in chord_midi(symbol, 0) for o in range(0, 10)]
        fits = [m for m in tones if below[0] <= midi - m <= below[1]]
        pick = max(fits) if fits else max(m for m in tones if m < midi - 2)
        out.append((start, steps, midi_freq(pick + 12 * shift), vel * vel_scale))
    return out




def power(events, mute_below=0.15):
    """Power chords: each note of a riff becomes root, fifth and octave."""
    out = []
    for start, steps, freq, vel in events:
        for ratio, g in ((1.0, 1.0), (1.4983, 0.85), (2.0, 0.7)):
            out.append((start, steps, freq * ratio, vel * g))
    return out


def riff(chords, rhythm, octave=2):
    """A guitar riff from chord roots. Tokens are `offset:steps`, the offset
    in semitones above the bar's chord root ('m3' is three below), '-' rests;
    a riff of one rhythm string is repeated on every chord."""
    out = []
    for symbol, start, steps in half_bars(chords):
        root = chord_midi(symbol, octave)[0]
        at = 0
        for token in rhythm.split():
            name, _, length = token.partition(":")
            length = int(length) if length else 1
            if name != "-" and at < steps:
                off = -int(name[1:]) if name.startswith("m") else int(name)
                out.append((start + at, length, midi_freq(root + off), 1.0))
            at += length
            if at >= steps:
                break
    return out


def only(events, first_bar, last_bar):
    """Events starting in bars first_bar .. last_bar - 1."""
    return [e for e in events if first_bar * STEPS <= e[0] < last_bar * STEPS]


def per_bar(chords, rhythms, octave=2):
    """riff() with a different rhythm for each bar (a list as long as the
    chords, or shorter and repeated)."""
    out = []
    for b, c in enumerate(chords):
        out += _bar_riff(c, rhythms[b % len(rhythms)], b, octave)
    return out


def _bar_riff(chord, rhythm, bar, octave=2):
    return [(e[0] + bar * STEPS,) + tuple(e[1:]) for e in riff([chord], rhythm, octave)]


def octave_up(events, n=1):
    return [(a, b, f * 2 ** n, v) for a, b, f, v in events]


def scale_vel(events, k):
    return [(a, b, f, v * k) for a, b, f, v in events]


def power_stabs(chords, hits, octave=3, length=1):
    out = []
    for symbol, start, steps in half_bars(chords):
        root = chord_midi(symbol, octave)[0]
        for h in hits:
            step = (start // STEPS) * STEPS + h
            if start <= step < start + steps:
                out.append((step, length, midi_freq(root), 1.0))
    return power(out)


def hold_roots(chords, octave=2, steps=None, vel=1.0):
    """The chord root held for the whole bar (a drone or a pedal)."""
    return [(start, steps or n, midi_freq(chord_midi(c, octave)[0]), vel) for c, start, n in half_bars(chords)]


# --- Modes and degree melodies (the Dread music, 2026-11-07) ---------------

MAJOR = [0, 2, 4, 5, 7, 9, 11]
MODES = {
    "aeolian": [0, 2, 3, 5, 7, 8, 10], "phrygian": [0, 1, 3, 5, 7, 8, 10], "dorian": [0, 2, 3, 5, 7, 9, 10],
    "harmonic": [0, 2, 3, 5, 7, 8, 11], "locrian": [0, 1, 3, 5, 6, 8, 10], "phrygian_dom": [0, 1, 4, 5, 7, 8, 10],
}


def _midi(name):
    return int(round(69 + 12 * np.log2(note(name) / 440.0)))


def degree(token, tonic, mode):
    """'1' the tonic, '5' the fifth, 'b2' / '#4' altered, "1'" an octave up,
    '5,' an octave down -> MIDI number."""
    up = token.count("'") - token.count(",")
    core = token.strip("',")
    shift = 0
    while core and core[0] in "b#":
        shift += -1 if core[0] == "b" else 1
        core = core[1:]
    k = int(core) - 1
    # A plain degree follows the mode; an altered one ('b2', '#4') is read
    # against the major scale, so 'b2' is always a minor second up.
    scale = MAJOR if shift else MODES[mode]
    return _midi(tonic) + scale[k % 7] + 12 * (k // 7 + up) + shift


def dmel(bars, tonic, mode, vel=1.0):
    """Melody bars written in scale degrees ('1:4 b2:2 1:2 -:8') of `mode`
    on `tonic` (a note name) -> events. A bar adds up to 16 steps."""
    out = []
    for b, text in enumerate(bars):
        at = 0
        for tok in text.split():
            name, _, length = tok.partition(":")
            length = int(length) if length else 1
            if name not in ("-", "r"):
                out.append((b * STEPS + at, length, midi_freq(degree(name, tonic, mode)), vel))
            at += length
        if at != STEPS:
            raise ValueError("bar adds up to %d steps: %s" % (at, text))
    return out


def at_bar(events, bar):
    """Events moved to start `bar` bars later."""
    return _shift(events, bar * STEPS)


def every_bars(events, k, phase=0):
    return [e for e in events if (e[0] // STEPS) % k == phase]


def scale_events(events, k):
    return [(e[0], e[1], e[2], e[3] * k) for e in events]


# --- Rendering ---------------------------------------------------------

class Channel:
    """One part. `pan` -1..1, `send` how much goes to the reverb, `chorus`
    widens it, `echo` is (delay seconds, feedback) for a ping-pong delay."""

    def __init__(self, events, inst, gain=1.0, pan=0.0, send=0.2, chorus=False, echo=None, extra=False):
        ## A part laid over a finished track (weave): the fight layer and the stems do not read it.
        self.extra = extra
        self.events = events
        self.inst = inst
        self.gain = gain
        self.pan = pan
        self.send = send
        self.chorus = chorus
        self.echo = echo


class Track:
    def __init__(self, name, bpm, bars, channels, drums=None, drum_gain=0.8, rt60=1.8, wet=0.35,
                 drum_send=0.12, rms=None, drum_low=1.0, steps=16, low_cut=None, damp=4800):
        self.name = name
        self.bpm = bpm
        self.bars = bars
        self.channels = channels
        self.drums = drums or []
        self.drum_gain = drum_gain
        self.rt60 = rt60
        self.wet = wet
        self.drum_send = drum_send
        self.rms = rms
        ## How much of the drums under DRUM_LOW_HZ is kept (the Dread tracks
        ## keep a fifth: the taiko's weight is its body, which phones play).
        self.drum_low = drum_low
        ## Sixteenths in a bar (12 for a waltz or a 6/8; see bar_of).
        self.steps = steps
        ## The master low shelf's cut for this track (None: LOW_CUT).
        self.low_cut = low_cut
        ## Where the hall's echo rolls off (Hz): a land's air (HALLS) sets it.
        self.damp = damp


DRUM_LOW_HZ = 90
DRUM_PAN = {"k": 0.0, "K": 0.0, "s": 0.02, "x": 0.05, "h": 0.35, "o": 0.4, "t": -0.35, "T": -0.1,
            "u": 0.35, "c": -0.25, "r": 0.3, "d": 0.0, "m": -0.2, "a": 0.1, "f": -0.15, "j": 0.3}
## Every track's drums against its own drum_gain (2026-11-11, Ricardo: "there is not enough drums and
## percussion elements"): one lift for all of them.
DRUM_LIFT = 1.35
## The handpan rings where the anvil clanked: its level against a track's drum_gain.
HANDPAN_GAIN = 0.5
DRUM_SEND = {"f": 1.2, "j": 0.6, "s": 2.4, "x": 2.4, "t": 2.0, "T": 2.0, "u": 2.0, "c": 0.6, "d": 1.6, "a": 1.4, "m": 1.4}


def _loop_fold(buf, n, tail):
    looped = buf[..., :n].copy()
    looped[..., :tail] += buf[..., n:n + tail]
    return looped


def _lay(events, make, n, tail, step_s):
    buf = np.zeros(n + tail)
    for start, steps, freq, vel in events:
        at = int(round(start * step_s * s.SR))
        if at >= n:
            continue
        wave = np.asarray(make(freq, steps * step_s * 0.97, vel))
        end = min(len(buf), at + len(wave))
        buf[at:end] += wave[:end - at]
    return _loop_fold(buf, n, tail)


## The beds (2026-11-11, Ricardo: "the organ is overpowering the rest of the
## instruments ... making the songs sound muffled"). The held voices (the
## drone, the dark choir's chords, the organ, the tremolo) are stacks of
## low passed sines that never stop: measured per voice they were the loudest
## thing in nearly every track, over the lead, and they sit in the lead's own
## band (150 to 600 Hz). Every channel that plays one of them is turned down by
## its share here, in one place, so a track cannot bury its tune under its
## bed; a channel's own gain still sets it against the other beds.
BED = {"drone": 0.50, "dark_choir": 0.60, "organ": 0.55, "low_trem": 0.80, "pad": 0.70}


def bed_gain(ch):
    return ch.gain * BED.get(getattr(ch.inst, "__name__", ""), 1.0)


def render(track):
    """The track as a seamlessly looping stereo float array, shape (n, 2)."""
    step_s = 60.0 / track.bpm / 4.0
    n = int(round(track.bars * track.steps * step_s * s.SR))
    tail = int(6.0 * s.SR)
    left = np.zeros(n)
    right = np.zeros(n)
    send = np.zeros(n)
    for ch in track.channels:
        mono = _lay(ch.events, ch.inst, n, tail, step_s)
        gain = bed_gain(ch)
        if ch.chorus:
            st = s32.chorus(mono)
            gl, gr = s32.pan_gains(ch.pan)
            left += st[0] * gain * gl * 1.4
            right += st[1] * gain * gr * 1.4
        else:
            gl, gr = s32.pan_gains(ch.pan)
            left += mono * gain * gl * 1.414
            right += mono * gain * gr * 1.414
        if ch.echo:
            e = s32.ping_pong(mono, ch.echo[0], ch.echo[1]) * gain
            left += e[0]
            right += e[1]
            send += (e[0] + e[1]) * 0.3 * ch.send
        send += mono * gain * ch.send
    if track.drums:
        by_kind = {}
        for start, length, kind, vel in track.drums:
            by_kind.setdefault(kind, []).append((start, length, 1.0, vel))
        for kind, events in by_kind.items():
            if kind == "a":
                # The handpan (once an anvil) is in the track's key: its tonic on the beat, the fifth off it.
                tonic = note(KEYS.get(track.name.replace(STEM_SUFFIX, ""), ("D", ""))[0] + "3")
                tonic *= 2.0 if tonic < 150 else 1.0
                tuned = [(st, ln, tonic * (1.0 if st % 4 == 0 else 1.5), v) for st, ln, _, v in events]
                mono = _lay(tuned, lambda f, d, v: s32.handpan(f, 0.5, v), n, tail, step_s) * track.drum_gain * HANDPAN_GAIN
                gl, gr = s32.pan_gains(DRUM_PAN["a"])
                left += mono * gl * 1.414
                right += mono * gr * 1.414
                send += mono * track.drum_send * DRUM_SEND["a"]
                continue
            sample = s32.drum_sample(kind)
            if track.drum_low < 1.0:
                # A blend with the hit high-passed twice (causal, so the hit
                # still starts from silence: no step at its first sample).
                high = s32.hp(s32.hp(sample, DRUM_LOW_HZ), DRUM_LOW_HZ)
                sample = track.drum_low * sample + (1.0 - track.drum_low) * high
            mono = _lay(events, lambda f, d, v, smp=sample: smp * v, n, tail, step_s) * track.drum_gain * DRUM_LIFT
            gl, gr = s32.pan_gains(DRUM_PAN.get(kind, 0.0))
            left += mono * gl * 1.414
            right += mono * gr * 1.414
            send += mono * track.drum_send * DRUM_SEND.get(kind, 1.0)
    wet = s32.reverb(send, track.rt60, track.damp) * track.wet
    left += wet[0]
    right += wet[1]
    out = np.stack([left, right], axis=1)
    out -= out.mean(axis=0)
    out = master_eq(out, track.low_cut)
    out = widen(out)
    rms = max(float(np.sqrt(np.mean(out ** 2))), 1e-9)
    out *= (track.rms or TARGET_RMS) / rms
    return s32.soft_limit(out, 1.5)


## The master tone: how much of everything under LOW_HZ is taken out (a
## low shelf) and how much of everything over HIGH_HZ is added (air). The
## sums of many bass voices and a reverb run dark and heavy without it.
LOW_HZ, LOW_CUT = 170, 0.55
## Presence (2026-11-11, with BED): the tracks had next to nothing over 2 kHz,
## which read as muffled. A lift of what is over PRESENCE_HZ gives the bow, the
## pluck and the drum skin back their edge; it is not the old air lift (4.2 kHz
## and up, which made the tracks bright).
PRESENCE_HZ, PRESENCE_LIFT = 1600, 1.0
# The air lift is off since the Dread direction (2026-11-07): it brightened
# every track. Tracks may still ask for it with Track(air=...).
HIGH_HZ, HIGH_LIFT = 4200, 0.0


## Stereo width (mastering pass, 2026-11-07): the tracks measured 0.96 to 0.98
## stereo correlation, nearly mono. The side signal above WIDTH_HZ is lifted by
## WIDTH_SIDE and a delayed, high passed copy of the middle is mixed into it
## (decorrelation), so strings, choir and reverb open up; everything under
## WIDTH_HZ (the bass, the kick, the drone) stays in the middle, so a small
## speaker or a mono sum loses nothing (the sum of left and right is the middle,
## untouched).
WIDTH_HZ, WIDTH_SIDE, WIDTH_DECORR, WIDTH_DELAY_MS = 250, 1.6, 0.35, 17


def widen(out):
    pad = 8192
    left, right = out[:, 0], out[:, 1]
    mid = (left + right) / 2
    side = (left - right) / 2
    delay = int(WIDTH_DELAY_MS / 1000 * s.SR)

    def circ(fn, x):
        return fn(np.concatenate([x[-pad:], x, x[:pad]]))[pad:-pad]

    side_hi = circ(lambda y: s32.hp(y, WIDTH_HZ), side)
    mid_hi = circ(lambda y: s32.hp(y, 600), mid)
    wide = WIDTH_SIDE * side_hi + WIDTH_DECORR * np.roll(mid_hi, delay)
    # The decorrelated part is subtracted from the middle's own copy of itself in mono: it has no sum
    # (left + right = 2 mid), so it never changes the mono mix.
    return np.stack([mid + wide, mid - wide], axis=1)


def master_eq(out, low_cut=None):
    """The tone above, filtering the loop as a circle (its end feeds its
    start) so the seam has no filter warm-up click."""
    pad = 4096
    shaped = np.empty_like(out)
    for c in range(2):
        x = out[:, c]
        ext = np.concatenate([x[-pad:], x, x[:pad]])
        y = ext - (LOW_CUT if low_cut is None else low_cut) * s32.lp(ext, LOW_HZ, 2) + HIGH_LIFT * s32.hp(ext, HIGH_HZ) + PRESENCE_LIFT * s32.hp(ext, PRESENCE_HZ)
        shaped[:, c] = y[pad:-pad]
    return shaped


def _shift(events, steps):
    return [(e[0] + steps,) + tuple(e[1:]) for e in events]


def _rep(pattern, times):
    return list(pattern) * times


# =======================================================================
# courtyard: E phrygian, 60 bpm. The castle in a dangerous world: low
# horn, cellos, a dark choir, a drone, a tolling bell, distant taiko.
# =======================================================================

## The family's theme (see "One family theme" below): the call and its answer, in scale degrees.
## Ricardo's pick (2026-11-11, "Number 2 is my favorite. I like it"): the cradle song, rocking in three and
## three and two. The first three candidates (the title's own tune among them) were rejected.
FAMILY_CALL = ["1:3 3:3 5:2 6:3 5:3 3:2", "4:3 3:3 2:2 3:8"]
FAMILY_ANSWER = ["1:3 3:3 5:2 1':3 7:3 5:2", "6:3 5:3 4:2 1:8"]


def courtyard_track():
    """The castle in a dangerous world (2026-11-07, "Dread"): E phrygian, 60
    bpm, 40 bars (2:40). A held drone and a dark "oh" choir; a low horn
    leans on the flat second (F over E); cellos answer; tremolo strings and
    distant taiko come and go. A home that is not safe.
      A  1-8   choir, drone, the horn's question
      B  9-16  the horn's answer, low tremolo strings, taiko far off
      C 17-24  cellos alone over a tolling bell (the quiet middle): the family's tune, whole
      A' 25-32 horn and cellos together, the drums closer
      D 33-40  thinning back to the drone, so the loop comes round softly"""
    T, M = "E3", "phrygian"
    chords = (["Em", "F", "Em", "Em", "Dm", "F", "Em", "Em"]
              + ["Am", "F", "Em", "F", "Dm", "C", "F", "Em"]
              + ["Em", "Am", "Em", "Em", "Am", "Am", "F", "Em"]
              + ["Em", "F", "Em", "Em", "Dm", "F", "Em", "Em"]
              + ["Am", "F", "Em", "F", "Em", "F", "Em", "Em"])
    q = ["1:8 -:8", "b2:6 1:2 -:8", "b3:4 b2:4 1:8", "-:16",
         "b7,:8 b2:4 1:4", "b2:8 b3:4 4:4", "b3:4 b2:4 1:8", "-:16"]
    a = ["4:8 b6:4 5:4", "b6:6 5:2 4:8", "5:4 b6:4 5:4 b3:4", "b2:8 1:8",
         "b2:4 4:4 b7:8", "b6:4 5:4 b3:8", "b2:8 b3:4 b2:4", "1:16"]
    cello_mid = ["1,:8 b2,:8", "b3,:12 b2,:4", "b2,:8 1,:8", "1,:16",
                 "4,:8 b3,:4 b2,:4", "4,:8 5,:8", "b2,:8 b3,:4 b2,:4", "1,:16"]
    horn = dmel(q + a, T, M) + at_bar(dmel(q, T, M, 0.9), 24) + at_bar(dmel(a[:4] + ["b2:16", "1:16", "-:16", "-:16"], T, M, 0.8), 32)
    # Home is where the family's tune is heard whole (2026-11-11): the cellos' quiet middle opens on the
    # call and its answer (FAMILY_CALL, FAMILY_ANSWER, below), then sinks into their old line.
    cellos = (at_bar(dmel(FAMILY_CALL + FAMILY_ANSWER, "E3", M) + at_bar(dmel(cello_mid[4:], "E3", M), 4), 16)
              + at_bar(scale_events(dmel(a, "E2", M), 0.8), 24))
    choir = only(pad(chords, 3, 0.45), 0, 16) + only(pad(chords, 3, 0.4), 24, 40)
    trem = only(pad(chords, 2, 0.5), 8, 16) + only(pad(chords, 2, 0.45), 24, 32)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.7) if 16 <= e[0] // STEPS < 24 and (e[0] // STEPS) % 2 == 0]
    tolls += [e for e in hold_roots(chords, 2, 16, 0.6) if (e[0] // STEPS) in (0, 32, 36)]
    drums = []
    for bar in range(40):
        if 8 <= bar < 16 or 24 <= bar < 32:
            drums.append("d...............") if bar % 4 == 0 else drums.append("d.......t...T..." if bar % 4 == 2 else "................")
            if bar >= 24 and bar % 4 == 3:
                drums[-1] = "........d...d.d."
        else:
            drums.append("................")
    return Track("courtyard", 60, len(chords), [
        Channel(horn, s32.marcato, 0.50, 0.05, 0.45),
        Channel(cellos, s32.cello, 0.45, -0.25, 0.35),
        Channel(choir, s32.dark_choir, 0.40, 0.0, 0.55, chorus=True),
        Channel(trem, s32.low_trem, 0.22, -0.2, 0.40),
        Channel(hold_roots(["Em"] * 40, 2, 16, 1.0), s32.drone, 0.32, 0.0, 0.10),
        Channel(tolls, s32.toll, 0.20, 0.25, 0.75),
    ], drum_bars(drums), 0.55, rt60=3.2, wet=0.45, drum_send=0.2, drum_low=0.2)


def hall_track():
    """The throne room (the castle, step 1, 2026-11-12): the family's tune at rest. E aeolian, 50 bpm, 32 bars
    (2:34), slower and barer than the courtyard: no horn, no toll, no taiko. The whole tune (call and answer) is
    heard, because this is home's own room.
      A  1-8   a lone cello sings the tune over a drone and a low "oh" choir, then holds
      B  9-16  the Kingdom's low strings take the tune, the cello under them; a frame drum far off
      C 17-24  the breath: plucked roots and the handpan on the downbeats, the cello hums only the call
      A' 25-32 cello and low strings together, then thinning back to the drone"""
    T, M = "E3", "aeolian"
    tune_ch = ["Em", "Am", "Em", "Em"]
    rest_ch = ["C", "Am", "Bm", "Em"]
    chords = (tune_ch + rest_ch) * 4
    tune = FAMILY_CALL + FAMILY_ANSWER
    held = ["1:16", "b6,:16", "5,:16", "1:16"]
    cello = (dmel(tune + held, T, M, 0.85)
             + at_bar(dmel(["1,:16", "4,:16", "1,:16", "1,:16", "b6,:16", "4,:16", "5,:16", "1,:16"], T, M, 0.6), 8)
             + at_bar(dmel(FAMILY_CALL + ["-:16", "-:16"] + FAMILY_CALL + ["-:16", "-:16"], "E2", M, 0.7), 16)
             + at_bar(dmel(tune + ["1:16", "-:16", "-:16", "-:16"], T, M, 0.8), 24))
    strings = (at_bar(dmel(tune + ["5:8 4:4 3:4", "4:8 3:8", "2:8 5,:8", "1:16"], T, M, 0.75), 8)
               + at_bar(scale_events(dmel(tune, "E2", M), 0.6), 24))
    choir = only(pad(chords, 3, 0.35), 0, 16) + only(pad(chords, 3, 0.3), 24, 30)
    plucks = only(pulse(chords, [0, 8], 2, 3, 0.55), 16, 24)
    drums = []
    for bar in range(32):
        if 8 <= bar < 16 or 24 <= bar < 28:
            drums.append("d..............." if bar % 2 == 0 else "................")
        elif 16 <= bar < 24:
            drums.append("a.......a......." if bar % 2 == 0 else "a...............")
        else:
            drums.append("................")
    return Track("hall", 50, len(chords), [
        Channel(cello, s32.cello, 0.50, -0.15, 0.40),
        Channel(strings, s32.marcato, 0.40, 0.15, 0.45),
        Channel(choir, s32.dark_choir, 0.34, 0.0, 0.60, chorus=True),
        Channel(plucks, s32.pizz, 0.30, 0.2, 0.40),
        Channel(hold_roots(["Em"] * 32, 2, 16, 1.0), s32.drone, 0.28, 0.0, 0.12),
    ], drum_bars(drums), 0.45, rt60=3.6, wet=0.5, drum_send=0.25, drum_low=0.2)


# =======================================================================
# The Dread area tracks (2026-11-07): title, training, battle, arena,
# boss, scrapmoor. Each is a plan of sections (arrange), 2:20 to 2:40.
# =======================================================================

def rep(bars, n):
    """`bars` repeated to `n` bars."""
    return (list(bars) * (n // len(bars) + 1))[:n]


def pulse(chords, hits, octave=2, length=2, vel=0.8):
    """The chord's root on the given steps of every bar (pizzicato, plucks)."""
    out = []
    for symbol, start, steps in half_bars(chords):
        for h in hits:
            step = (start // STEPS) * STEPS + h
            if start <= step < start + steps:
                out.append((step, length, midi_freq(chord_midi(symbol, octave)[0]), vel))
    return out


def arrange(plan, sections):
    """plan: section names in order; sections: name -> dict with `chords`
    (one per bar, sets the section's length), `drums` (bar patterns, cycled)
    and `parts` (channel name -> events of the section, from bar 0).
    -> (chords, {channel: events}, drum bars)."""
    chords, parts, drums = [], {}, []
    for name in plan:
        sec = sections[name]
        bar = len(chords)
        n = len(sec["chords"])
        chords += sec["chords"]
        drums += rep(sec.get("drums", ["." * STEPS]), n)
        for ch, ev in sec.get("parts", {}).items():
            parts.setdefault(ch, []).extend(at_bar(ev, bar))
    return chords, parts, drums


def title_track():
    """The Kingdom's theme in the dark (2026-11-07, "Dread"): D aeolian, 60
    bpm, 36 bars (2:24). The low strings sing the family's call over a drone
    and a dark choir; the cellos take it up without answering it; the taiko come in for the full
    statement; it sinks back to the drone so the loop comes round."""
    T, M = "D3", "aeolian"
    # Since 2026-11-11 the title sings the family's call (FAMILY_CALL) and never its answer: the
    # question is asked here and answered only at home, in the courtyard.
    theme = FAMILY_CALL + ["5:6 4:2 3:4 2:4", "1:12 -:4"] + FAMILY_CALL + ["5:4 6:4 5:4 4:4", "5:12 -:4"]
    answer = ["1':8 b7:4 b6:4", "5:8 4:4 b3:4", "4:4 b3:4 2:4 b3:4", "1:16"] + FAMILY_CALL + ["4:4 3:4 2:4 5,:4", "1:16"]
    tc = ["Dm", "Gm", "Dm", "Dm", "Dm", "Gm", "Bb", "A"]
    ac = ["Bb", "Am", "Gm", "Dm", "Dm", "Gm", "A", "Dm"]
    dk = "d...............", "d.......d...T...", "d.......d.d.T.T."
    sections = {
        "A": dict(chords=tc, parts={"horn": dmel(theme, T, M, 0.9), "choir": pad(tc, 3, 0.4)}),
        "B": dict(chords=ac, drums=[dk[0], "................"],
                  parts={"cello": dmel(answer, "D2", M), "choir": pad(ac, 3, 0.35), "trem": pad(ac, 2, 0.4)}),
        "C": dict(chords=tc, drums=[dk[1], dk[1], dk[1], dk[2]],
                  parts={"horn": dmel(theme, T, M), "cello": dmel(theme, "D2", M, 0.8),
                         "choir": pad(tc, 3, 0.5), "trem": pad(tc, 2, 0.45)}),
        "D": dict(chords=ac, drums=[dk[1]],
                  parts={"horn": dmel(answer, T, M, 0.9), "choir": pad(ac, 3, 0.5), "trem": pad(ac, 2, 0.4)}),
        "E": dict(chords=["Dm", "Bb", "Dm", "Dm"], parts={"choir": scale_events(pad(["Dm", "Bb", "Dm", "Dm"], 3), 0.6)}),
    }
    chords, p, drums = arrange("A B C D E".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.7) if (e[0] // STEPS) % 8 == 0]
    return Track("title", 60, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.45),
        Channel(p["cello"], s32.cello, 0.45, -0.25, 0.35),
        Channel(p["choir"], s32.dark_choir, 0.40, 0.0, 0.55, chorus=True),
        Channel(p["trem"], s32.low_trem, 0.22, -0.2, 0.40),
        Channel(hold_roots(["Dm"] * len(chords), 2, 16, 1.0), s32.drone, 0.24, 0.0, 0.10),
        Channel(tolls, s32.toll, 0.20, 0.25, 0.75),
    ], drum_bars(drums), 0.55, rt60=3.2, wet=0.45, drum_send=0.2, drum_low=0.2)


def training_track():
    """The training pen (2026-11-07, "Dread"): A aeolian, 92 bpm, 56 bars
    (2:26). Practice under a grey sky: a pizzicato walk and a rim click keep
    time, the cellos sing, a low horn takes the tune, a choir in the break."""
    T, M = "A2", "aeolian"
    tune = ["1:4 b3:4 5:6 4:2", "b3:8 2:4 1:4", "b6,:4 1:4 b3:4 2:4", "5,:16",
            "1:4 b3:4 5:4 b6:4", "5:6 4:2 b3:8", "4:4 b3:4 2:4 b7,:4", "1:16"]
    tc = ["Am", "C", "F", "E", "Am", "F", "Dm", "Am"]
    walk = pulse(tc, [0, 4, 8, 12], 2, 2, 0.7)
    rims = ["m...m...m...m...", "m...m...m...m.m."]
    beat = ["d...m...d.d.m...", "d...m...d.d.m.m."]
    sections = {
        "in": dict(chords=tc, drums=rims, parts={"pizz": walk}),
        "cello": dict(chords=tc, drums=beat, parts={"pizz": walk, "cello": dmel(tune, T, M), "trem": pad(tc, 3, 0.35)}),
        "horn": dict(chords=tc, drums=beat, parts={"pizz": walk, "horn": dmel(tune, "A3", M, 0.9), "cello": scale_events(dmel(tune, "A1", M), 0.6), "trem": pad(tc, 3, 0.4)}),
        "break": dict(chords=tc, drums=rims, parts={"choir": pad(tc, 3, 0.45), "pizz": scale_events(walk, 0.6)}),
    }
    chords, p, drums = arrange("in cello cello horn break cello horn".split(), sections)
    return Track("training", 92, len(chords), [
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.30),
        Channel(p["horn"], s32.marcato, 0.45, 0.1, 0.40),
        Channel(p["pizz"], s32.pizz, 0.40, 0.25, 0.25),
        Channel(p["trem"], s32.low_trem, 0.20, -0.25, 0.40),
        Channel(p["choir"], s32.dark_choir, 0.38, 0.0, 0.55, chorus=True),
        Channel(hold_roots(chords, 2, 16, 0.6), s32.cello, 0.20, 0.0, 0.15),
    ], drum_bars(drums), 0.45, rt60=2.4, wet=0.35, drum_send=0.15, drum_low=0.2)


def battle_track():
    """A fight (2026-11-07, "Dread"): E phrygian dominant, 132 bpm, 80 bars
    (2:25). A low string ostinato and driving taiko under a low horn; the
    choir and the cellos join for the climb; a break of choir and bell."""
    T, M = "E3", "phrygian_dom"
    h = ["1:4 b2:4 3:6 b2:2", "1:8 -:8", "4:4 5:4 b6:6 5:2", "3:4 b2:4 1:8",
         "5:4 b6:4 5:4 4:4", "3:6 4:2 3:4 b2:4", "1:4 b2:4 3:4 5:4", "b6:8 5:8"]
    c = ["1':6 b7:2 b6:4 5:4", "b6:4 5:4 4:4 3:4", "4:4 3:4 b2:4 1:4", "b2:12 -:4",
         "1':6 b7:2 b6:4 5:4", "b6:4 5:4 4:4 3:4", "b2:4 3:4 b2:4 b7,:4", "1:16"]
    hc = ["E", "F", "Am", "E", "Am", "E", "E", "F"]
    cc = ["Am", "Dm", "Am", "F", "Am", "Dm", "F", "E"]
    osti = dmel(["1:2 1:2 b2:2 1:2 4:2 b3:2 b2:2 1:2"] * 8, "E3", M, 0.8)
    intro = ["d.......d.......", "d.......d...d.d."]
    main = ["d..m..d.d..m.d..", "d..m..d.d..m.d..", "d..m..d.d..m.d..", "d.d.d.dddd.dTTTT"]
    big = ["K..mT.d.K..mT.dd", "K..mT.d.K..mT.dd", "K..mT.d.K..mT.dd", "d.d.d.dddd.dTTTT"]
    sections = {
        "in": dict(chords=["E"] * 8, drums=intro, parts={"osti": osti}),
        "h": dict(chords=hc, drums=main, parts={"osti": osti, "horn": dmel(h, T, M)}),
        "c": dict(chords=cc, drums=big, parts={"osti": osti, "horn": dmel(c, T, M), "cello": dmel(c, "E2", M, 0.8), "choir": pad(cc, 3, 0.45)}),
        "br": dict(chords=["Am", "Am", "F", "F", "Dm", "Dm", "E", "E"], drums=intro,
                   parts={"choir": pad(["Am", "Am", "F", "F", "Dm", "Dm", "E", "E"], 3, 0.5), "osti": scale_events(osti, 0.5)}),
        "hc": dict(chords=hc, drums=main, parts={"osti": osti, "cello": dmel(h, "E2", M), "horn": scale_events(dmel(h, "E3", M), 0.5)}),
    }
    chords, p, drums = arrange("in h h c c br hc c c in".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.6) if (e[0] // STEPS) in (40, 44)]
    return Track("battle", 132, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.30),
        Channel(p["osti"], s32.low_trem, 0.40, 0.2, 0.20),
        Channel(p["choir"], s32.dark_choir, 0.38, 0.0, 0.50, chorus=True),
        Channel(hold_roots(chords, 2, 16, 0.6), s32.cello, 0.22, 0.0, 0.15),
        Channel(tolls, s32.toll, 0.22, 0.25, 0.75),
    ], drum_bars(drums), 0.6, rt60=2.2, wet=0.35, drum_send=0.2, drum_low=0.2)



# =======================================================================
# siege: D aeolian, 100 bpm. Battles, step 1 (2026-11-11): the Kingdom
# defends its own gate. The family's call, bent toward a march.
# =======================================================================

## The family's call (FAMILY_CALL) bent into a march: the same notes, the rocking 3 + 3 + 2 made a dotted
## step (3 + 1 + 4), and its last note cut to leave a breath for the drums. Like a land, the siege plays only
## the call: the answer is home's (the courtyard's), and the siege's win sting borrows only its last bar.
MARCH_CALL = ["1:3 3:1 5:4 6:3 5:1 3:4", "4:3 3:1 2:4 3:6 -:2"]


def siege_track():
    """Defend the castle (Battles, step 1, 2026-11-11, "Dread"): D aeolian, 100
    bpm, 64 bars (2:34). The Kingdom's own voice, the marcato strings and the
    cellos, never a land's instrument. War drums and low toms keep a
    soldier's step (a snare only in the fills: a
    march snare made the track bright); the low strings sing the family's call as a march; the
    cellos take it up under a second strain in the relative major's chords;
    a breath of choir, drone and handpan in the middle, before the whole
    host plays the call again. Its fight stem (siege_fight, the fight layer
    in "stomp") comes in while the blows land, so a lull between waves is
    still a march and a wave is a battle.
      in   1-4   war drums far off, a pizzicato pulse on D
      A    5-12  the call on the marcato, the toms marching
      A   13-20  the call again, the cellos under it
      B   21-28  the second strain on the marcato, the call on the cellos below
      C   29-36  the breath: choir, drone, handpan, the cellos alone with the call at half speed
      F   37-44  the whole host: the call in octaves, choir and tremolo, the heaviest drums
      B   45-52  the second strain again, fuller
      F   53-60  the call once more
      out 61-64  back to the far drums, so the loop comes round"""
    T, M = "D3", "aeolian"
    call = MARCH_CALL + ["5:3 4:1 3:4 2:3 1:1 7,:4", "1:12 -:4"] + MARCH_CALL + ["5:3 6:1 5:4 4:3 3:1 2:4", "1:16"]
    ac = ["Dm", "Gm", "C", "Dm", "Dm", "Gm", "Am", "Dm"]
    strain = ["3:4 4:4 5:8", "6:3 5:1 4:4 3:8", "4:4 3:4 2:4 1:4", "2:8 7,:4 5,:4",
              "3:4 4:4 5:8", "1':3 7:1 6:4 5:8", "4:4 3:4 2:6 3:2", "1:16"]
    bc = ["F", "Bb", "Gm", "C", "F", "Bb", "Gm", "Dm"]
    slow = ["1:6 3:2 5:8", "6:6 5:2 3:8", "4:6 3:2 2:8", "3:16"]
    cc = ["Dm", "Bb", "Gm", "Dm", "Dm", "Bb", "Gm", "Dm"]
    far = ["d.......d.......", "d.......d...g.g."]
    step = ["d...t.t.d...T.t.", "d...t.t.d.d.T.tt"]
    host = ["d..td..td..tT.T.", "d..td..td.ddTTTT"]
    breath = ["a.......d.......", "a...a...a......."]
    full = ["K..td.ttK..td.tt", "K..td.ttK..td.tt", "K..td.ttK..td.tt", "K..td.gsK.ddTTuu"]
    sections = {
        "in": dict(chords=["Dm"] * 4, drums=far, parts={"pizz": pulse(["Dm"] * 4, [0, 8], 2, 2, 0.6)}),
        "A": dict(chords=ac, drums=step, parts={"horn": dmel(call, T, M, 0.9), "pizz": pulse(ac, [0, 6, 8, 14], 2, 2, 0.6)}),
        "A2": dict(chords=ac, drums=step, parts={"horn": dmel(call, T, M), "cello": dmel(call, "D2", M, 0.7),
                                                 "pizz": pulse(ac, [0, 6, 8, 14], 2, 2, 0.6), "trem": pad(ac, 2, 0.35)}),
        "B": dict(chords=bc, drums=host, parts={"horn": dmel(strain, T, M, 0.9), "cello": dmel(call, "D2", M, 0.8),
                                                "choir": pad(bc, 3, 0.35), "pizz": pulse(bc, [0, 4, 8, 12], 2, 2, 0.55)}),
        "C": dict(chords=cc, drums=breath, parts={"cello": dmel(slow + slow, "D2", M, 0.9), "choir": pad(cc, 3, 0.4)}),
        "F": dict(chords=ac, drums=full, parts={"horn": dmel(call, T, M), "cello": dmel(call, "D2", M, 0.85),
                                                "choir": pad(ac, 3, 0.42), "trem": pad(ac, 2, 0.45),
                                                "pizz": pulse(ac, [0, 6, 8, 14], 2, 2, 0.65)}),
        "out": dict(chords=["Dm"] * 4, drums=far, parts={"pizz": pulse(["Dm"] * 4, [0, 8], 2, 2, 0.5)}),
    }
    chords, p, drums = arrange("in A A2 B C F B F out".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.6) if (e[0] // STEPS) in (28, 32)]
    return Track("siege", 100, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.44, -0.25, 0.30),
        Channel(p["pizz"], s32.pizz, 0.36, 0.25, 0.20),
        Channel(p["choir"], s32.dark_choir, 0.36, 0.0, 0.50, chorus=True),
        Channel(p["trem"], s32.low_trem, 0.20, -0.2, 0.35),
        Channel(hold_roots(["Dm"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
        Channel(tolls, s32.toll, 0.20, 0.25, 0.70),
    ], drum_bars(drums), 0.6, rt60=2.2, wet=0.35, drum_send=0.2, drum_low=0.2)


def arena_track():
    """Survive (2026-11-07, "Dread"): D phrygian, 140 bpm, 84 bars (2:24). The
    horde never stops: a sixteenth-note tremolo, taiko and hard kicks, a low
    horn call, the choir over the top, scraped metal in the break."""
    T, M = "D3", "phrygian"
    r = ["1:2 1:2 b2:4 1:2 1:2 b3:4", "b2:8 1:8", "4:2 4:2 b3:4 4:2 5:2 b6:4", "5:8 b2':8",
         "1':4 b7:4 b6:4 5:4", "b6:4 5:4 4:4 b3:4", "b2:4 b3:4 4:4 b2:4", "1:16"]
    rc = ["Dm", "Eb", "Gm", "Cm", "Bb", "Cm", "Eb", "Dm"]
    osti = dmel(["1:1 1:1 1:1 b2:1 1:1 1:1 b3:1 1:1 1:1 1:1 b2:1 1:1 4:1 b3:1 b2:1 1:1"] * 8, "D3", M, 0.7)
    drive = ["K.d.m.d.K.d.m.dd", "K.d.m.d.K.d.m.dd", "K.d.m.d.K.d.m.dd", "K.dTd.dTK.dddTTT"]
    sections = {
        "in": dict(chords=["Dm"] * 4, drums=["d...d...d...d...", "d...d...d...dddd"], parts={"osti": scale_events(osti[:64], 0.8)}),
        "main": dict(chords=rc, drums=drive, parts={"osti": osti, "horn": dmel(r, T, M)}),
        "choir": dict(chords=rc, drums=drive, parts={"osti": osti, "horn": dmel(r, T, M), "choir": pad(rc, 3, 0.5)}),
        "break": dict(chords=["Dm", "Dm", "Eb", "Eb", "Dm", "Dm", "Cm", "Cm"], drums=["d...............", "........d.......", "d...........d.d.", "d...d...dddd.ddd"],
                      parts={"choir": pad(["Dm", "Dm", "Eb", "Eb", "Dm", "Dm", "Cm", "Cm"], 3, 0.4), "metal": pulse(["Dm"] * 8, [0], 3, 16, 0.6)}),
        "cello": dict(chords=rc, drums=drive, parts={"osti": osti, "cello": dmel(r, "D2", M)}),
        "full": dict(chords=rc, drums=drive, parts={"osti": osti, "horn": dmel(r, T, M), "cello": dmel(r, "D2", M, 0.8), "choir": pad(rc, 3, 0.5)}),
        "thin": dict(chords=rc, drums=["d...m...d...m..."], parts={"osti": scale_events(osti, 0.6), "choir": pad(rc, 3, 0.3)}),
    }
    chords, p, drums = arrange("in main main choir choir break cello full full full thin".split(), sections)
    return Track("arena", 140, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.30),
        Channel(p["osti"], s32.low_trem, 0.40, 0.2, 0.20),
        Channel(p["choir"], s32.dark_choir, 0.38, 0.0, 0.50, chorus=True),
        Channel(p["metal"], s32.bowed_metal, 0.30, -0.3, 0.70),
        Channel(hold_roots(chords, 2, 16, 0.6), s32.cello, 0.22, 0.0, 0.15),
    ], drum_bars(drums), 0.65, rt60=2.0, wet=0.32, drum_send=0.2, drum_low=0.2)


def boss_track():
    """A boss (2026-11-07, "Dread"; until each boss has its own theme): C
    harmonic minor, 120 bpm, 72 bars (2:24). Taiko and hard kicks, a horn
    that circles the flat second and the raised seventh, a chanting choir,
    a tolling bell."""
    T, M = "C3", "harmonic"
    b = ["1:6 b2:2 1:8", "5,:6 b6,:2 5,:8", "1:4 b3:4 b2:4 1:4", "7,:12 -:4",
         "b3:6 4:2 5:8", "b6:6 5:2 4:4 b3:4", "b2:4 1:4 7,:4 b2:4", "1:16"]
    bc = ["Cm", "Ab", "Fm", "G", "Cm", "Ab", "Db", "Cm"]
    chant = dmel(["1:2 -:2 1:2 -:2 1:2 -:2 b2:2 -:2"] * 8, "C4", M, 0.7)
    heavy = ["K...d.K.K...d.dd", "K...d.K.K...d.dd", "K...d.K.K...d.dd", "K.TTd.TTK.dddTTT"]
    sections = {
        "in": dict(chords=["Cm"] * 8, drums=["d...............", "........d...d...", "d...............", "d...d...dd.ddddd"], parts={"choir": pad(["Cm"] * 8, 3, 0.35)}),
        "horn": dict(chords=bc, drums=heavy, parts={"horn": dmel(b, T, M), "trem": pad(bc, 2, 0.4)}),
        "chant": dict(chords=bc, drums=heavy, parts={"horn": dmel(b, T, M), "chant": chant, "trem": pad(bc, 2, 0.45)}),
        "break": dict(chords=["Cm", "Cm", "Db", "Db", "Cm", "Cm", "G", "G"], drums=["d...........d...", "d.......d.d.d..."],
                      parts={"choir": pad(["Cm", "Cm", "Db", "Db", "Cm", "Cm", "G", "G"], 3, 0.5)}),
        "cello": dict(chords=bc, drums=heavy, parts={"cello": dmel(b, "C2", M), "chant": scale_events(chant, 0.6), "trem": pad(bc, 2, 0.4)}),
        "full": dict(chords=bc, drums=heavy, parts={"horn": dmel(b, T, M), "cello": dmel(b, "C2", M, 0.8), "chant": chant, "choir": pad(bc, 3, 0.45), "trem": pad(bc, 2, 0.45)}),
    }
    chords, p, drums = arrange("in horn horn chant chant break cello full full".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.7) if (e[0] // STEPS) % 8 == 0]
    return Track("boss", 120, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.30),
        Channel(p["chant"], s32.dark_choir, 0.35, 0.15, 0.45),
        Channel(p["choir"], s32.dark_choir, 0.35, -0.1, 0.55, chorus=True),
        Channel(p["trem"], s32.low_trem, 0.25, -0.2, 0.35),
        Channel(hold_roots(chords, 2, 16, 0.6), s32.cello, 0.22, 0.0, 0.15),
        Channel(tolls, s32.toll, 0.24, 0.25, 0.75),
    ], drum_bars(drums), 0.65, rt60=2.6, wet=0.38, drum_send=0.22, drum_low=0.2)


def scrapmoor_track():
    """The goblin lands (2026-11-07, "Dread"): D phrygian, 88 bpm, 56 bars
    (2:33). Sly and mean: a low whistle over a plucked pedal and a limping
    drum, pizzicato, scraped metal; two stretches of near silence (only the
    drone and the scrape) so the moor breathes."""
    T, M = "D4", "phrygian"
    w = ["5:3 b6:1 5:4 b2':4 1':4", "b7:2 b6:2 5:8 -:4", "4:3 5:1 b6:4 5:2 4:2 b3:4", "b2:4 1:8 -:4",
         "1:2 b2:2 b3:4 4:2 b3:2 b2:4", "1:4 5,:4 b6,:4 5,:4", "1:3 b3:1 5:4 b6:2 5:2 b2':4", "1':12 -:4"]
    a = ["b6:4 5:4 4:4 b3:4", "b2:6 b3:2 1:8", "4:4 b3:2 b2:2 1:4 b7,:4", "1:16",
         "5:4 b6:2 5:2 b2':8", "1':4 b7:4 b6:8", "5:3 4:1 b3:4 b2:4 b7,:4", "1:12 -:4"]
    wc = ["Dm", "Cm", "Gm", "Dm", "Dm", "Bb", "Cm", "Dm"]
    ac = ["Bb", "Eb", "Gm", "Dm", "Dm", "Cm", "Eb", "Dm"]
    pluck = dmel(["1:2 1:1 b2:1 1:2 5,:2 1:2 1:1 b2:1 b3:2 b2:2"] * 8, "D3", M, 0.7)
    limp = ["d..m..d.m...d.m.", "d..m..d.m...dmm."]
    scrape = pulse(["Dm"] * 8, [0], 3, 16, 0.5)
    quiet = pulse(["Dm"] * 8, [8], 3, 16, 0.4)
    sections = {
        "in": dict(chords=["Dm"] * 8, drums=["d.......d.......", "................"], parts={"metal": every_bars(scrape, 4)}),
        "w": dict(chords=wc, drums=limp, parts={"pluck": pluck, "whistle": dmel(w, T, M, 0.9), "gurdy": dmel(["1:16", "b7,:16", "4,:16", "1:16", "1:16", "b6,:16", "b7,:16", "1:16"], "D3", M, 0.5)}),
        "a": dict(chords=ac, drums=limp, parts={"pluck": pluck, "whistle": dmel(a, T, M, 0.9), "pizz": pulse(ac, [0, 6, 10], 2, 2, 0.7), "gurdy": dmel(["b6,:16", "b3:16", "5,:16", "1:16", "1:16", "b7,:16", "b3:16", "1:16"], "D3", M, 0.5)}),
        "gap": dict(chords=["Dm"] * 8, parts={"metal": every_bars(quiet, 2)}),
        "wc": dict(chords=wc, drums=limp, parts={"pluck": pluck, "whistle": dmel(w, T, M), "gurdy": dmel(["1:16", "b7,:16", "4,:16", "1:16", "1:16", "b6,:16", "b7,:16", "1:16"], "D3", M, 0.7)}),
        "af": dict(chords=ac, drums=limp, parts={"pluck": pluck, "whistle": dmel(a, T, M), "pizz": pulse(ac, [0, 6, 10], 2, 2, 0.8), "cello": dmel(a, "D2", M, 0.6), "gurdy": dmel(a, "D3", M, 0.75)}),
    }
    chords, p, drums = arrange("in w a gap wc af gap".split(), sections)
    return Track("scrapmoor", 88, len(chords), [
        Channel(p["whistle"], s32.low_whistle, 0.42, 0.15, 0.40, echo=(0.34, 0.2)),
        Channel(p["pluck"], s32.pluck_dark, 0.40, -0.25, 0.25),
        Channel(p["pizz"], s32.pizz, 0.35, 0.3, 0.25),
        Channel(p["cello"], s32.cello, 0.38, -0.1, 0.30),
        Channel(p["gurdy"], s32.gurdy, 0.40, -0.05, 0.35),
        Channel(p["metal"], s32.bowed_metal, 0.30, 0.3, 0.70),
        Channel(hold_roots(["Dm"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
    ], drum_bars(drums), 0.5, rt60=2.4, wet=0.38, drum_send=0.2, drum_low=0.2)



# =======================================================================
# The Dread dungeon tracks (2026-11-07): one per theme, 2:24 to 2:30.
# =======================================================================

def crypt_track():
    """The Crypt, goblins underground (2026-11-07, "Dread"): C# aeolian, 72
    bpm, 44 bars (2:27). Water dripping, a heartbeat, a cello that sinks to
    the flat second (the Neapolitan D), a goblin whistle answering far off."""
    T, M = "C#3", "aeolian"
    m = ["1:8 b3:4 2:4", "1:6 b7,:2 b6,:8", "b6,:4 b7,:4 1:4 b3:4", "2:16",
         "b3:8 4:4 5:4", "b6:6 5:2 4:4 b3:4", "2:4 b3:4 b2:4 1:4", "1:16"]
    mc = ["C#m", "A", "F#m", "G#", "C#m", "F#m", "D", "C#m"]
    whistle = dmel(["-:8 5:2 b6:2 5:4", "-:16", "-:8 b3:2 2:2 1:4", "-:16"] * 2, "C#4", M, 0.8)
    drips = dmel(["-:6 5':1 -:9", "-:16", "-:11 1'':1 -:4", "-:16", "-:3 b3':1 -:12", "-:16", "-:9 5':1 -:6", "-:16"], "C#4", M, 0.5)
    heart = ["T..T............", "T..T............", "T..T............", "T..T.......d...."]
    pedal = ["C#m"] * 8
    sections = {
        "in": dict(chords=pedal, drums=heart, parts={"drips": drips}),
        "a": dict(chords=mc, drums=heart, parts={"horn": dmel(m, T, M, 0.8), "cello": scale_events(dmel(m, "C#2", M), 0.6), "drips": drips, "trem": pad(mc, 3, 0.3)}),
        "aw": dict(chords=mc, drums=heart, parts={"horn": dmel(m, T, M, 0.85), "cello": scale_events(dmel(m, "C#2", M), 0.6), "whistle": whistle, "trem": pad(mc, 3, 0.35)}),
        "br": dict(chords=pedal, drums=["d...............", "................"], parts={"choir": pad(pedal, 3, 0.4), "drips": drips}),
        "h": dict(chords=mc, drums=heart, parts={"horn": dmel(m, "C#3", M, 0.9), "cello": scale_events(dmel(m, "C#2", M), 0.7), "whistle": whistle, "choir": pad(mc, 3, 0.35)}),
        "out": dict(chords=pedal[:4], parts={"drips": drips[:3]}),
    }
    chords, p, drums = arrange("in a aw br h out".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.6) if (e[0] // STEPS) in (24, 28)]
    return Track("crypt", 72, len(chords), [
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.35),
        Channel(p["horn"], s32.marcato, 0.45, 0.1, 0.45),
        Channel(p["whistle"], s32.low_whistle, 0.28, 0.5, 0.70, echo=(0.42, 0.35)),
        Channel(p["drips"], s32.pizz, 0.22, -0.4, 0.80, echo=(0.31, 0.3)),
        Channel(p["trem"], s32.low_trem, 0.20, -0.2, 0.40),
        Channel(p["choir"], s32.dark_choir, 0.38, 0.0, 0.55, chorus=True),
        Channel(hold_roots(["C#m"] * len(chords), 2, 16, 1.0), s32.drone, 0.26, 0.0, 0.10),
        Channel(tolls, s32.toll, 0.20, 0.25, 0.75),
    ], drum_bars(drums), 0.5, rt60=3.4, wet=0.48, drum_send=0.25, drum_low=0.2)


def graveyard_track():
    """The Graveyard, the skeletons (2026-11-07, "Dread"): F# phrygian, 66
    bpm, 40 bars (2:25). Bones rattling (dry pizzicato), a cello's lament
    on the flat second, a cracked music box above it, a tolling bell."""
    T, M = "F#2", "phrygian"
    g = ["1:4 b2:4 1:4 b7,:4", "b6,:8 5,:8", "1:4 b3:4 4:4 b3:4", "b2:12 -:4",
         "5:6 b6:2 5:4 4:4", "b3:4 4:4 b3:4 b2:4", "1:4 b2:4 b3:4 b2:4", "1:16"]
    gc = ["F#m", "D", "Bm", "G", "D", "Bm", "Em", "F#m"]
    box = dmel(["-:8 1':4 b7:4", "b6:16", "-:8 5:4 4:4", "b3:16"] * 2, "F#4", M, 0.6)
    rattle = every_bars(dmel(["1:1 b2:1 1:1 -:5 1:1 b2:1 1:1 -:5"] * 8, "F#3", M, 0.6), 2)
    toms = ["T.......T.......", "T.......T...t.t."]
    pedal = ["F#m"] * 8
    sections = {
        "in": dict(chords=pedal, parts={"choir": pad(pedal, 3, 0.35), "rattle": rattle}),
        "a": dict(chords=gc, parts={"horn": dmel(g, "F#3", M, 0.8), "cello": scale_events(dmel(g, T, M), 0.6), "rattle": rattle, "trem": pad(gc, 3, 0.3)}),
        "b": dict(chords=gc, drums=toms, parts={"horn": dmel(g, "F#3", M, 0.85), "cello": scale_events(dmel(g, T, M), 0.6), "box": box, "rattle": rattle, "trem": pad(gc, 3, 0.35)}),
        "br": dict(chords=["F#m", "F#m", "G", "G", "Em", "Em", "F#m", "F#m"], parts={"choir": pad(["F#m", "F#m", "G", "G", "Em", "Em", "F#m", "F#m"], 3, 0.45)}),
        "h": dict(chords=gc, drums=toms, parts={"horn": dmel(g, "F#3", M, 0.9), "cello": scale_events(dmel(g, T, M), 0.6), "box": box, "choir": pad(gc, 3, 0.3)}),
    }
    chords, p, drums = arrange("in a b br h".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.7) if (e[0] // STEPS) % 4 == 0]
    return Track("graveyard", 66, len(chords), [
        Channel(p["cello"], s32.cello, 0.48, -0.15, 0.35),
        Channel(p["horn"], s32.marcato, 0.45, 0.1, 0.45),
        Channel(p["box"], s32.music_box, 0.22, 0.35, 0.60, echo=(0.45, 0.3)),
        Channel(p["rattle"], s32.pizz, 0.30, -0.35, 0.30),
        Channel(p["trem"], s32.low_trem, 0.20, -0.2, 0.40),
        Channel(p["choir"], s32.dark_choir, 0.40, 0.0, 0.55, chorus=True),
        Channel(hold_roots(["F#m"] * len(chords), 2, 16, 1.0), s32.drone, 0.24, 0.0, 0.10),
        Channel(tolls, s32.toll, 0.22, 0.3, 0.75),
    ], drum_bars(drums), 0.45, rt60=3.4, wet=0.48, drum_send=0.25, drum_low=0.2)


def warcamp_track():
    """The Warcamp, the orcs (2026-11-07, "Dread"): A phrygian, 104 bpm, 64
    bars (2:28). A throat-sung drone, stomping war drums, a low horn's
    battle call, a chanting choir in the break."""
    T, M = "A3", "phrygian"
    o = ["1:2 1:2 1:4 b2:4 1:4", "b3:4 b2:4 1:8", "4:2 4:2 4:4 b3:4 b2:4", "1:16",
         "5:4 4:4 b3:4 4:4", "5:8 b6:4 5:4", "4:4 b3:4 b2:4 b3:4", "1:12 -:4"]
    oc = ["Am", "Bb", "Dm", "Am", "Dm", "Am", "Gm", "Am"]
    stomp = ["K...d...K.K.d...", "K...d...K.K.d.dd", "K...d...K.K.d...", "d.d.d.d.ddddTTTT"]
    chant = dmel(["1:2 -:2 1:2 -:2 b2:2 -:2 1:4"] * 8, "A3", M, 0.7)
    pedal = ["Am"] * 8
    sections = {
        "in": dict(chords=pedal, drums=["K.......K.......", "K.......K...d.d."], parts={}),
        "a": dict(chords=oc, drums=stomp, parts={"horn": dmel(o, T, M)}),
        "b": dict(chords=oc, drums=stomp, parts={"horn": dmel(o, T, M), "cello": dmel(o, "A2", M, 0.8), "choir": pad(oc, 3, 0.4)}),
        "br": dict(chords=pedal, drums=["K...d...K...d...", "K...d...K.d.d.dd"], parts={"chant": chant}),
        "full": dict(chords=oc, drums=stomp, parts={"horn": dmel(o, T, M), "cello": dmel(o, "A2", M, 0.8), "chant": scale_events(chant, 0.7), "choir": pad(oc, 3, 0.4)}),
        "out": dict(chords=pedal, drums=["K...d...K.K.d..."], parts={"chant": scale_events(chant, 0.5)}),
    }
    chords, p, drums = arrange("in a a b br full full out".split(), sections)
    return Track("warcamp", 104, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.30),
        Channel(p["chant"], s32.dark_choir, 0.36, 0.15, 0.45),
        Channel(p["choir"], s32.dark_choir, 0.34, -0.1, 0.55, chorus=True),
        Channel(hold_roots(["Am"] * len(chords), 2, 16, 1.0), s32.throat_sing, 0.30, 0.0, 0.15),
    ], drum_bars(drums), 0.65, rt60=2.2, wet=0.35, drum_send=0.2, drum_low=0.2)


def troll_track():
    """The Troll Caverns (2026-11-07, "Dread"): C aeolian, 60 bpm, 36 bars
    (2:24). Huge and slow: a drone, a cave organ, a low horn that climbs and
    falls back, scraped metal dripping, one great drum."""
    T, M = "C3", "aeolian"
    t = ["1:8 b3:8", "2:8 1:4 b7,:4", "b6,:12 5,:4", "1:16",
         "b3:8 4:8", "5:8 b6:4 5:4", "4:4 b3:4 2:4 b2:4", "1:16"]
    tc = ["Cm", "Bb", "Ab", "Cm", "Cm", "Fm", "Db", "Cm"]
    drips = every_bars(pulse(["Cm"] * 8, [6], 4, 16, 0.4), 2)
    great = ["d...............", "................"]
    sections = {
        "in": dict(chords=["Cm"] * 4, parts={"metal": drips[:2]}),
        "a": dict(chords=tc, drums=great, parts={"horn": dmel(t, T, M), "metal": drips}),
        "b": dict(chords=tc, drums=great, parts={"cello": dmel(t, "C2", M), "organ": pad(tc, 3, 0.35), "metal": drips}),
        "br": dict(chords=["Cm", "Cm", "Ab", "Ab", "Db", "Db", "Cm", "Cm"], parts={"choir": pad(["Cm", "Cm", "Ab", "Ab", "Db", "Db", "Cm", "Cm"], 3, 0.4), "metal": drips}),
        "full": dict(chords=tc, drums=["d.......d.......", "d...........d.d."], parts={"horn": dmel(t, T, M), "cello": dmel(t, "C2", M, 0.7), "organ": pad(tc, 3, 0.4)}),
    }
    chords, p, drums = arrange("in a b br full".split(), sections)
    return Track("troll_caverns", 60, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.45),
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.35),
        Channel(p["organ"], s32.organ, 0.25, 0.1, 0.50),
        Channel(p["choir"], s32.dark_choir, 0.38, 0.0, 0.55, chorus=True),
        Channel(p["metal"], s32.bowed_metal, 0.28, 0.35, 0.75),
        Channel(hold_roots(["Cm"] * len(chords), 2, 16, 1.0), s32.drone, 0.26, 0.0, 0.10),
    ], drum_bars(drums), 0.6, rt60=3.8, wet=0.5, drum_send=0.3, drum_low=0.2)


def ember_track():
    """The Ember Forge, the demons (2026-11-07, "Dread"): F# phrygian
    dominant, 120 bpm, 72 bars (2:24). Anvils on the offbeat, an organ, a
    horn that leans on the flat second and the bright third (the hellish
    "Spanish" mode), a chanting choir."""
    T, M = "F#3", "phrygian_dom"
    e = ["1:4 b2:4 3:4 4:4", "5:8 b6:4 5:4", "4:4 3:4 b2:4 3:4", "1:16",
         "b6:6 5:2 4:4 3:4", "4:4 3:4 b2:4 1:4", "b2:4 3:4 5:4 b6:4", "5:16"]
    ec = ["F#", "G", "F#", "F#", "Bm", "F#", "G", "F#"]
    forge = ["K...a.d.K..ad.a.", "K...a.d.K..ad.a.", "K...a.d.K..ad.a.", "K.d.a.d.ddaaTTTT"]
    chant = dmel(["1:2 -:2 1:2 -:2 b2:2 -:2 1:2 -:2"] * 8, "F#3", M, 0.7)
    pedal = ["F#"] * 8
    sections = {
        "in": dict(chords=pedal, drums=["a.......a.......", "a.......a...a.a."], parts={"organ": pad(["F#m"] * 8, 3, 0.3)}),
        "a": dict(chords=ec, drums=forge, parts={"horn": dmel(e, T, M), "organ": pad(ec, 3, 0.3)}),
        "b": dict(chords=ec, drums=forge, parts={"horn": dmel(e, T, M), "chant": chant, "organ": pad(ec, 3, 0.35)}),
        "br": dict(chords=["Bm", "Bm", "G", "G", "Bm", "Bm", "F#", "F#"], drums=["a...............", "........a......."],
                   parts={"choir": pad(["Bm", "Bm", "G", "G", "Bm", "Bm", "F#", "F#"], 3, 0.45)}),
        "c": dict(chords=ec, drums=forge, parts={"cello": dmel(e, "F#2", M), "chant": chant, "organ": pad(ec, 3, 0.3)}),
        "full": dict(chords=ec, drums=forge, parts={"horn": dmel(e, T, M), "cello": dmel(e, "F#2", M, 0.7), "chant": chant, "choir": pad(ec, 3, 0.4), "organ": pad(ec, 3, 0.3)}),
        "out": dict(chords=pedal, drums=["K...a.d.K..ad.a."], parts={"organ": pad(["F#m"] * 8, 3, 0.3)}),
    }
    chords, p, drums = arrange("in a a b br c full full out".split(), sections)
    tolls = [e_ for e_ in hold_roots(chords, 2, 16, 0.7) if (e_[0] // STEPS) in (32, 36)]
    return Track("ember_forge", 120, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.30),
        Channel(p["organ"], s32.organ, 0.24, 0.15, 0.45),
        Channel(p["chant"], s32.dark_choir, 0.34, 0.2, 0.45),
        Channel(p["choir"], s32.dark_choir, 0.36, -0.1, 0.55, chorus=True),
        Channel(hold_roots(["F#"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
        Channel(tolls, s32.toll, 0.22, 0.25, 0.75),
    ], drum_bars(drums), 0.6, rt60=2.4, wet=0.36, drum_send=0.2, drum_low=0.2)


def dragons_track():
    """The Dragon's Roost (2026-11-07, "Dread"): B harmonic minor, 112 bpm, 68
    bars (2:26). The last dungeon, grand and doomed: a galloping taiko,
    racing tremolo strings, the low horn's theme, the choir at full voice."""
    T, M = "B2", "harmonic"
    d = ["1:6 5,:2 1:4 b3:4", "5:8 4:4 b3:4", "b6:6 5:2 4:4 b3:4", "7,:12 -:4",
         "1:6 5,:2 1:4 b3:4", "5:8 b6:4 7:4", "1':8 7:4 b6:4", "5:16"]
    c = ["1':8 7:4 b6:4", "5:8 4:4 b3:4", "4:6 b3:2 2:4 1:4", "7,:8 1:8",
         "b6:8 5:4 4:4", "b3:8 2:4 1:4", "2:4 b3:4 4:4 7,:4", "1:16"]
    dc = ["Bm", "Bm", "G", "F#", "Bm", "Em", "G", "F#"]
    cc = ["Bm", "Em", "Em", "F#", "G", "Bm", "F#", "Bm"]
    race = dmel(["1:1 2:1 b3:1 2:1 1:1 2:1 b3:1 4:1 5:1 4:1 b3:1 2:1 1:1 2:1 b3:1 2:1"] * 8, "B3", M, 0.55)
    gallop = ["d.ddd.ddd.ddd.dd", "d.ddd.ddd.ddd.dd", "d.ddd.ddd.ddd.dd", "d.ddd.ddK.d.TTTT"]
    sections = {
        "in": dict(chords=["Bm"] * 4, drums=gallop, parts={"race": race[:64]}),
        "a": dict(chords=dc, drums=gallop, parts={"horn": dmel(d, "B3", M), "race": race}),
        "b": dict(chords=cc, drums=gallop, parts={"horn": dmel(c, "B3", M), "cello": dmel(c, T, M, 0.8), "choir": pad(cc, 3, 0.45), "race": race}),
        "br": dict(chords=["Bm", "Bm", "G", "G", "Em", "Em", "F#", "F#"], drums=["d...............", "d.......d.d....."],
                   parts={"choir": pad(["Bm", "Bm", "G", "G", "Em", "Em", "F#", "F#"], 3, 0.5)}),
        "a2": dict(chords=dc, drums=gallop, parts={"cello": dmel(d, T, M), "horn": scale_events(dmel(d, "B3", M), 0.5), "race": race}),
        "full": dict(chords=cc, drums=gallop, parts={"horn": dmel(c, "B3", M), "cello": dmel(c, T, M, 0.8), "choir": pad(cc, 3, 0.5), "race": race}),
        "out": dict(chords=["Bm"] * 8, drums=["d.ddd.ddd.ddd.dd", "d..............."], parts={"race": scale_events(race, 0.6)}),
    }
    chords, p, drums = arrange("in a a b br a2 full full out".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.7) if (e[0] // STEPS) in (36, 40)]
    return Track("dragons_roost", 112, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.30),
        Channel(p["race"], s32.low_trem, 0.30, 0.25, 0.25),
        Channel(p["choir"], s32.dark_choir, 0.40, 0.0, 0.55, chorus=True),
        Channel(hold_roots(chords, 2, 16, 0.6), s32.cello, 0.20, 0.0, 0.15),
        Channel(tolls, s32.toll, 0.22, 0.25, 0.75),
    ], drum_bars(drums), 0.6, rt60=2.6, wet=0.38, drum_send=0.2, drum_low=0.2)



# =======================================================================
# Boss themes (2026-11-07, Ricardo: "Each boss should have their own music
# and it should be inspired by their own personality / theme"). Loops of
# 60 to 90 s from the bosses' music briefs (docs/design/barrowfields.md,
# ember-marches.md, orc-lands.md), played while a boss's yard is awake
# (WorldRegion.boss_music) or its room is (DungeonTheme boss_music).
# =======================================================================

class bar_of:
    """Builds a track's events in bars of `steps` sixteenths (12: a bar of
    3/4 or 6/8); the Track must say the same steps."""

    def __init__(self, steps):
        self.steps = steps

    def __enter__(self):
        global STEPS
        self.saved, STEPS = STEPS, self.steps

    def __exit__(self, *exc):
        global STEPS
        STEPS = self.saved


def beat_arps(chords, octave=4, vel=0.5, per_beat=4):
    """A rising triad on every beat, the chord changing each beat (one
    chord per beat in `chords`)."""
    out = []
    for i, c in enumerate(chords):
        tones = chord_midi(c, octave)
        for k in range(min(3, per_beat)):
            out.append((i * 4 + k, 1, midi_freq(tones[k]), vel))
    return out


def boss_choir_track():
    """The Hollow Choir: a drowned choir's plainchant in an empty cathedral.
    D phrygian, 54 bpm, no beat; each of four phrases moves the chant up a
    minor third with a new voice (iron: bass men; arrows: thin high voices;
    runes: whispers; light: a clean organ), over a drone and bowed glass.
    Menace through stillness."""
    chant = ["1:4 b2:4 1:4 b3:4", "4:8 b3:4 b2:4", "1:4 b3:4 4:4 5:4", "4:6 b3:2 1:8"]
    keys = ["D3", "F3", "G#3", "B2"]
    bars = 2 + 4 * len(keys)
    voices = {"bass": [], "high": [], "whisper": [], "organ": [], "fifth": []}
    for i, (k, v) in enumerate(zip(keys, ["bass", "high", "whisper", "organ"])):
        ev = at_bar(dmel(chant, k, "phrygian", 0.9), 2 + i * 4)
        voices[v] += ev
        # Organum: the chant doubled a fifth below, quietly.
        voices["fifth"] += [(e[0], e[1], e[2] * 2 / 3, e[3] * 0.5) for e in ev]
    glass = [(b * STEPS, 32, midi_freq(74 + (b // 4) % 3), 0.35) for b in range(0, bars, 4)]
    return Track("boss_choir", 54, bars, [
        Channel(voices["bass"], s32.dark_choir, 0.50, 0.0, 0.60),
        Channel(voices["high"], s32.choir, 0.32, 0.1, 0.70, chorus=True),
        Channel(voices["whisper"], s32.low_whistle, 0.30, -0.2, 0.80, echo=(0.5, 0.3)),
        Channel(voices["organ"], s32.organ, 0.40, 0.0, 0.55),
        Channel(voices["fifth"], s32.dark_choir, 0.30, -0.15, 0.60),
        Channel(glass, s32.bowed_metal, 0.22, 0.4, 0.80),
        Channel(hold_roots(["Dm"] * bars, 2, 16, 1.0), s32.drone, 0.30, 0.0, 0.15),
    ], [], 0.5, rt60=4.5, wet=0.55, drum_send=0.2)


def boss_knell_track():
    """Knell, the gravedigger: a funeral march. G aeolian, 56 bpm. A tolling
    bell, a muffled drum, a shovel's scrape in the rhythm, a low horn and a
    cracked organ; in the second half the bell tolls every beat, as a grave
    nears its ring. Grim, patient, weary."""
    T, M = "G2", "aeolian"
    march = ["1:6 1:2 1:4 b3:4", "2:6 1:2 b7,:8", "b6,:6 b7,:2 1:4 2:4", "b3:12 2:4",
             "4:6 b3:2 2:4 1:4", "b7,:6 b6,:2 5,:8", "b6,:4 b7,:4 1:4 b2:4", "1:16"]
    mc = ["Gm", "Dm", "Eb", "Cm", "Cm", "Gm", "Eb", "Gm"]
    step = ["T.....g.T...g...", "T.....g.T...g.g."]
    sections = {
        "in": dict(chords=["Gm"] * 2, drums=step, parts={}),
        "a": dict(chords=mc, drums=step, parts={"horn": dmel(march, "G3", M), "organ": pad(mc, 3, 0.35)}),
        "b": dict(chords=mc, drums=step, parts={"cello": dmel(march, T, M), "horn": scale_events(dmel(march, "G3", M), 0.5), "choir": pad(mc, 3, 0.4), "organ": pad(mc, 3, 0.3)}),
        "out": dict(chords=["Gm"] * 2, drums=["T.......T......."], parts={}),
    }
    chords, p, drums = arrange("in a b out".split(), sections)
    tolls = []
    for b in range(len(chords)):
        hits = (0, 4, 8, 12) if 10 <= b < 18 else (0, 8)
        tolls += [(b * STEPS + h, 8, midi_freq(43), 0.7) for h in hits]
    return Track("boss_knell", 56, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.45),
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.35),
        Channel(p["organ"], s32.organ, 0.26, 0.15, 0.50),
        Channel(p["choir"], s32.dark_choir, 0.36, 0.0, 0.55, chorus=True),
        Channel(tolls, s32.toll, 0.26, 0.25, 0.70),
        Channel(hold_roots(["Gm"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
    ], drum_bars(drums), 0.5, rt60=3.0, wet=0.45, drum_send=0.2, drum_low=0.2)


def boss_marrow_track():
    """Sir Marrow-and-Wren, the duellist: a minor waltz in 3, courtly and
    cruel. A harmonic minor, 126 bpm: a harpsichord-like pluck, a plucked
    cello's oom-pah-pah, a rapier tapping the floor, and the wren's whistle
    (his parry cue) every few bars."""
    T, M = "A3", "harmonic"
    with bar_of(12):
        a = ["5:6 b6:2 5:2 4:2", "b3:6 2:2 1:4", "7,:4 1:4 2:4", "b3:12",
             "4:6 5:2 4:2 b3:2", "2:6 1:2 7,:4", "1:4 b3:4 7,:4", "1:12"]
        b = ["1':4 7:4 b6:4", "5:4 b6:2 5:2 4:4", "b3:4 4:2 b3:2 2:4", "7,:12",
             "1':4 7:4 b6:4", "5:2 4:2 b3:2 2:2 1:4", "7,:4 2:4 7,:4", "1:12"]
        ac = ["Am", "Am", "E", "Am", "Dm", "Dm", "E", "Am"]
        bc = ["Am", "Dm", "Dm", "E", "Am", "Dm", "E", "Am"]
        wren = dmel(["-:8 5':1 4':1 5':2", "-:12", "-:12", "-:12"] * 2, "A3", M, 0.6)
        taps = ["m.......m.m.", "m.......m..."]

        def oompah(ch):
            return pulse(ch, [0], 2, 4, 0.8) + stabs(ch, [4, 8], 3, 2, 0.5)
        sections = {
            "in": dict(chords=ac[:4], drums=taps, parts={"oom": oompah(ac[:4])}),
            "a": dict(chords=ac, drums=taps, parts={"oom": oompah(ac), "lead": dmel(a, T, M)}),
            "b": dict(chords=bc, drums=taps, parts={"oom": oompah(bc), "lead": dmel(b, T, M), "wren": wren}),
            "bc": dict(chords=bc, drums=taps, parts={"oom": oompah(bc), "cello": dmel(b, "A2", M), "lead": scale_events(dmel(b, T, M), 0.5)}),
            "out": dict(chords=ac[:4], drums=taps, parts={"oom": oompah(ac[:4]), "wren": wren[:3]}),
        }
        chords, p, drums = arrange("in a b a bc a out".split(), sections)
        dbars = drum_bars(drums)
        drone = hold_roots(["Am"] * len(chords), 2, None, 1.0)
    return Track("boss_marrow", 126, len(chords), [
        Channel(drone, s32.drone, 0.30, 0.0, 0.10),
        Channel(p["lead"], s32.pluck_dark, 0.40, 0.15, 0.35),
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.35),
        Channel(p["oom"], s32.pizz, 0.40, -0.15, 0.30),
        Channel(p["wren"], s32.low_whistle, 0.30, 0.45, 0.55, echo=(0.24, 0.25)),
    ], dbars, 0.4, rt60=2.4, wet=0.40, drum_send=0.15, steps=12)


def boss_cartographer_track():
    """The Bone Cartographer: calm, precise, unsettling. B locrian, 90 bpm. A
    ticking clock and a scratching quill for drums, a detuned music box whose
    chord changes every beat (a new pattern drawn), a bowed saw's long line,
    then a cello's."""
    T, M = "B3", "locrian"
    line = ["1:8 2:8", "3:16", "2:8 5:8", "4:16", "6:8 5:4 4:4", "3:16", "2:8 7,:8", "1:16"]
    beats = ["Bdim", "C", "Em", "F", "Am", "Dm", "G", "Bdim"] * 4
    box = beat_arps(beats, 4, 0.45)
    lc = ["Bdim", "C", "G", "Dm", "F", "Em", "Am", "Bdim"]
    tick = ["m.m.m.m.m.m.m.m.", "m.m.m.m.m.m.m.m."]
    quill = ["m.m.mhm.m.m.mhmh", "m.mhm.m.mhm.m.m."]
    sections = {
        "in": dict(chords=["Bdim"] * 4, drums=tick, parts={"box": box[:48]}),
        "a": dict(chords=lc, drums=tick, parts={"saw": dmel(line, T, M), "box": box}),
        "b": dict(chords=lc, drums=quill, parts={"cello": dmel(line, "B2", M), "box": box, "trem": pad(lc, 3, 0.25)}),
    }
    chords, p, drums = arrange("in a b a".split(), sections)
    return Track("boss_cartographer", 90, len(chords), [
        Channel(p["saw"], s32.bowed_metal, 0.40, 0.1, 0.55),
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.35),
        Channel(p["box"], s32.music_box, 0.25, 0.3, 0.50, echo=(0.33, 0.25)),
        Channel(p["trem"], s32.low_trem, 0.18, -0.25, 0.40),
        Channel(hold_roots(["Bdim"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
    ], drum_bars(drums), 0.35, rt60=2.2, wet=0.35, drum_send=0.15, drum_low=0.2)


def ember_cinderwick_track():
    """Cinderwick, the clerk with a smile: polite, precise, patient, cruel in
    small print. E aeolian, a slow waltz in 3 at 108 bpm: pizzicato and a
    harpsichord-like pluck, a clock tick on every beat, a muted horn that
    rises bar by bar like a contract being named, and a sour major chord
    that curdles to minor. One more voice joins each time round."""
    T, M = "E3", "aeolian"
    with bar_of(12):
        c = ["1:4 5,:4 1:4", "b3:6 2:2 1:4", "2:4 b3:4 4:4", "5:12",
             "b6:4 5:4 4:4", "b3:6 4:2 b3:4", "2:4 1:4 b7,:4", "1:12"]
        cc = ["E", "Em", "Am", "Em", "C", "Am", "B", "Em"]
        rise = dmel(["1:12", "2:12", "b3:12", "4:6 5:6"] * 2, "E3", M, 0.6)
        tick = ["m...m...m...", "m...m...m.m."]

        def oompah(ch):
            return pulse(ch, [0], 2, 4, 0.7) + stabs(ch, [4, 8], 3, 2, 0.45)
        sections = {
            "in": dict(chords=cc[:4], drums=tick, parts={"oom": oompah(cc[:4])}),
            "a": dict(chords=cc, drums=tick, parts={"oom": oompah(cc), "lead": dmel(c, T, M)}),
            "a2": dict(chords=cc, drums=tick, parts={"oom": oompah(cc), "lead": dmel(c, T, M), "horn": rise}),
            "b": dict(chords=cc, drums=tick, parts={"oom": oompah(cc), "cello": dmel(c, "E2", M), "lead": scale_events(dmel(c, "E4", M), 0.4), "horn": rise}),
            "out": dict(chords=cc[:4], drums=tick, parts={"oom": oompah(cc[:4])}),
        }
        chords, p, drums = arrange("in a a2 b a2 out".split(), sections)
        dbars = drum_bars(drums)
        drone = hold_roots(["Em"] * len(chords), 2, None, 1.0)
    return Track("ember_cinderwick", 108, len(chords), [
        Channel(drone, s32.drone, 0.28, 0.0, 0.10),
        Channel(p["lead"], s32.pluck_dark, 0.42, 0.15, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.2, 0.35),
        Channel(p["horn"], s32.marcato, 0.32, 0.05, 0.45),
        Channel(p["oom"], s32.pizz, 0.40, -0.15, 0.30),
    ], dbars, 0.4, rt60=2.4, wet=0.40, drum_send=0.15, steps=12)


def ember_brimstone_track():
    """Lady Brimstone, the duchess over the lake: regal, bored, dangerous.
    C# phrygian, 50 bpm. A slow pulse like lava breathing and a cello
    tolling the root; a high choir on the warning, a swell of low brass on
    the flood, near silence on the ebb (so the island call is heard)."""
    T, M = "C#3", "phrygian"
    flood = ["1:8 b2:8", "b3:4 b2:4 1:8", "b6,:8 5,:8", "1:16"]
    breath = [(b * STEPS + h, 8, midi_freq(37), 0.5 + 0.2 * (h == 0)) for b in range(16) for h in (0, 8)]
    ped = ["C#m"] * 4
    sections = {
        "breathe": dict(chords=ped, drums=["d.......d.......", "d.......d......."], parts={"metal": pulse(ped, [4], 3, 12, 0.4)}),
        "warn": dict(chords=["C#m", "D", "C#m", "D"], drums=["d.......d......."], parts={"high": pad(["C#m", "D", "C#m", "D"], 4, 0.35)}),
        "flood": dict(chords=["C#m", "A", "F#m", "C#m"], drums=["d...d...d...d..."], parts={"horn": dmel(flood, T, M), "choir": pad(["C#m", "A", "F#m", "C#m"], 3, 0.45)}),
        "ebb": dict(chords=ped, parts={}),
    }
    chords, p, drums = arrange("breathe warn flood ebb".split(), sections)
    toll = [e for e in hold_roots(chords, 2, 16, 0.8) if (e[0] // STEPS) < 12]
    return Track("ember_brimstone", 50, len(chords), [
        Channel(p["horn"], s32.marcato, 0.52, 0.05, 0.45),
        Channel(p["high"], s32.choir, 0.30, 0.1, 0.65, chorus=True),
        Channel(p["choir"], s32.dark_choir, 0.38, -0.1, 0.55, chorus=True),
        Channel(p["metal"], s32.bowed_metal, 0.26, 0.35, 0.75),
        Channel(toll, s32.cello, 0.40, -0.2, 0.40),
        Channel(breath, s32.low_trem, 0.28, 0.0, 0.30),
        Channel(hold_roots(["C#m"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
    ], drum_bars(drums), 0.4, rt60=3.6, wet=0.50, drum_send=0.25, drum_low=0.2)


def ember_magistrate_track():
    """The Ashen Magistrate, the court in session: grave, procedural,
    absolute. G phrygian, 64 bpm. A pipe organ, a wooden gavel on the beat, a
    low chant reading the clause on one note; the music stops dead for a bar
    (the verdict), then the organ falls back in with the gavel doubled."""
    T, M = "G3", "phrygian"
    clause = ["1:2 1:2 1:2 1:2 1:2 1:2 b2:2 1:2", "1:2 1:2 1:2 b3:2 b2:4 1:4",
              "1:2 1:2 1:2 1:2 4:4 b3:4", "b2:8 1:8"]
    sentence = ["1:8 b2:8", "b3:8 b2:8", "4:4 b3:4 b2:4 1:4", "1:16"]
    oc = ["Gm", "Gm", "Ab", "Gm", "Cm", "Cm", "Ab", "Gm"]
    sections = {
        "in": dict(chords=["Gm"] * 2, drums=["T.......T......."], parts={"organ": pad(["Gm"] * 2, 3, 0.4)}),
        "a": dict(chords=oc, drums=["T.......T......."], parts={"chant": dmel(clause * 2, "G2", M, 0.8), "organ": pad(oc, 3, 0.4)}),
        "verdict": dict(chords=["Gm"], parts={}),
        "b": dict(chords=oc, drums=["T...T...T...T..."], parts={"horn": dmel(sentence * 2, T, M), "organ": pad(oc, 3, 0.45), "chant": scale_events(dmel(clause * 2, "G2", M), 0.5)}),
    }
    chords, p, drums = arrange("in a verdict b verdict".split(), sections)
    drone = [e for e in hold_roots(["Gm"] * len(chords), 1, 16, 1.0) if (e[0] // STEPS) not in (10, 19)]
    return Track("ember_magistrate", 64, len(chords), [
        Channel(p["chant"], s32.dark_choir, 0.45, 0.0, 0.50),
        Channel(p["horn"], s32.marcato, 0.45, 0.1, 0.45),
        Channel(p["organ"], s32.organ, 0.32, -0.1, 0.55),
        Channel(drone, s32.organ, 0.22, 0.0, 0.40),
    ], drum_bars(drums), 0.45, rt60=3.4, wet=0.45, drum_send=0.25, drum_low=0.2)


def ember_axel_track():
    """Forgeborn Axel, the forge: proud, loud, rhythmic. D phrygian in a heavy
    6/8 (150 bpm, a dotted beat of 75): anvil, chain and bellows for drums,
    low power chords under a horn that hammers the root, the choir on the
    second time round."""
    T, M = "D3", "phrygian"
    with bar_of(12):
        x = ["1:6 b2:6", "1:4 b3:2 b2:6", "4:6 b3:3 b2:3", "1:12",
             "5:6 b6:6", "5:4 4:2 b3:6", "b2:3 b3:3 4:3 b3:3", "1:12"]
        xc = ["Dm", "Eb", "Gm", "Dm", "Am", "Bb", "Eb", "Dm"]
        forge = ["K.a.a.K.a.a.", "K.a.a.Koa.a.", "K.a.a.K.a.a.", "K.aaa.Kdaddd"]
        sections = {
            "in": dict(chords=["Dm"] * 4, drums=["K.....K.....", "K.....K.a.a."], parts={"pow": power_stabs(["Dm"] * 4, [0, 6], 2, 3)}),
            "a": dict(chords=xc, drums=forge, parts={"horn": dmel(x, T, M), "pow": power_stabs(xc, [0, 6], 2, 3)}),
            "b": dict(chords=xc, drums=forge, parts={"horn": dmel(x, T, M), "cello": dmel(x, "D2", M, 0.8), "choir": pad(xc, 3, 0.4), "pow": power_stabs(xc, [0, 3, 6, 9], 2, 2)}),
        }
        chords, p, drums = arrange("in a b a b a b".split(), sections)
        dbars = drum_bars(drums)
    return Track("ember_axel", 150, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.40, -0.25, 0.30),
        Channel(p["choir"], s32.dark_choir, 0.34, 0.0, 0.50, chorus=True),
        Channel(p["pow"], lambda f, d, v: s32.guitar_dist(f, d, v, mute=d < 0.15), 0.16, -0.1, 0.15),
    ], dbars, 0.65, rt60=2.0, wet=0.32, drum_send=0.2, drum_low=0.2, steps=12)


def boss_brakka_track():
    """Brakka Skullbanner, a one-eyed standard bearer who keeps a dead
    tribe's pride: a slow marching dirge. D aeolian, 64 bpm. Low war horns, a
    snare that never quite resolves; then the drums thin out and a lone tin
    whistle mourns the dead tribe."""
    T, M = "D3", "aeolian"
    horn = ["1:6 1:2 b3:4 1:4", "4:8 b3:4 2:4", "1:6 b7,:2 b6,:4 b7,:4", "1:16",
            "b3:6 4:2 5:4 b6:4", "5:8 4:4 b3:4", "2:6 b3:2 4:4 2:4", "1:16"]
    hc = ["Dm", "Gm", "Bb", "Dm", "F", "Gm", "Am", "Dm"]
    whistle = ["5:8 4:4 b3:4", "2:16", "b3:4 2:4 1:4 b7,:4", "1:16"] * 2
    snare = ["k...s.gg.k..s.g.", "k...s.gg.k..sgg.", "k...s.gg.k..s.g.", "k.g.s.gg.ksgs.g."]
    sections = {
        "in": dict(chords=["Dm"] * 2, drums=["....s.gg....s.g.", "....s.gg....sgg."], parts={}),
        "a": dict(chords=hc, drums=snare, parts={"horn": dmel(horn, T, M), "low": scale_events(dmel(horn, "D2", M), 0.6), "choir": pad(hc, 3, 0.3)}),
        "b": dict(chords=["Dm", "Dm", "Gm", "Dm"] * 2, drums=["................", "............g..."], parts={"whistle": dmel(whistle, "D4", M, 0.85)}),
        "out": dict(chords=["Dm"] * 2, drums=["....s.gg....s.g."], parts={}),
    }
    chords, p, drums = arrange("in a b out".split(), sections)
    return Track("boss_brakka", 64, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.40),
        Channel(p["low"], s32.marcato, 0.32, -0.15, 0.35),
        Channel(p["whistle"], s32.low_whistle, 0.42, 0.2, 0.55, echo=(0.47, 0.3)),
        Channel(p["choir"], s32.dark_choir, 0.32, 0.0, 0.55, chorus=True),
        Channel(hold_roots(["Dm"] * len(chords), 2, 16, 1.0), s32.drone, 0.24, 0.0, 0.10),
    ], drum_bars(drums), 0.5, rt60=2.8, wet=0.42, drum_send=0.2, drum_low=0.2)


def boss_urzha_track():
    """Urzha Warchanter, a shaman whose drumming is the fight: hand drums and
    bone rattles from the first bar, a layer more every four bars (chant,
    horn calls, a throat singer, a cello's ostinato), then the slam: one long
    hit of every drum at once, and a held breath. E phrygian, 100 bpm."""
    T, M = "E3", "phrygian"
    chant = dmel(["1:2 -:2 1:2 b2:2 1:4 -:4"] * 4, T, M, 0.75)
    call = dmel(["-:8 1:2 b2:2 1:4", "-:16"] * 2, "E3", M, 0.8)
    osti = dmel(["1:2 1:2 b2:2 1:2 b3:2 b2:2 1:2 b7,:2"] * 4, "E2", M, 0.7)
    l1, l2 = "t.u.m.t.t.u.m.mu", "d.u.m.t.d.u.m.mu"
    full = "d.uTm.tdd.uTmdmu"
    sections = {
        "s1": dict(chords=["Em"] * 4, drums=[l1], parts={}),
        "s2": dict(chords=["Em"] * 4, drums=[l2], parts={}),
        "s3": dict(chords=["Em"] * 4, drums=[l2], parts={"chant": chant}),
        "s4": dict(chords=["Em"] * 4, drums=[full], parts={"chant": chant, "horn": call}),
        "s5": dict(chords=["Em"] * 4, drums=[full], parts={"chant": chant, "horn": call, "throat": hold_roots(["Em"] * 4, 2, 16, 1.0)}),
        "s6": dict(chords=["Em", "F", "Em", "Em"] * 2, drums=[full, full, full, "dTdTdTdTddddTTTT"],
                   parts={"chant": chant + at_bar(chant, 4), "horn": call + at_bar(call, 4), "throat": hold_roots(["Em"] * 8, 2, 16, 1.0), "cello": osti + at_bar(osti, 4)}),
        "slam": dict(chords=["Em"], drums=["C..............."], parts={"throat": hold_roots(["Em"], 2, 16, 0.8)}),
        "breath": dict(chords=["Em"] * 3, parts={}),
    }
    chords, p, drums = arrange("s1 s2 s3 s4 s5 s6 slam breath".split(), sections)
    return Track("boss_urzha", 100, len(chords), [
        Channel(p["chant"], s32.dark_choir, 0.42, 0.1, 0.45),
        Channel(p["horn"], s32.marcato, 0.45, -0.1, 0.40),
        Channel(p["throat"], s32.throat_sing, 0.34, 0.0, 0.25),
        Channel(p["cello"], s32.cello, 0.40, -0.25, 0.30),
    ], drum_bars(drums), 0.7, rt60=2.2, wet=0.35, drum_send=0.2, drum_low=0.2)


def boss_gorrek_track():
    """Gorrek Cleaver-Twin, two brothers with one life: a call and its mirror
    on low strings, blades struck together for drums; first the brothers
    answer each other, then they play over each other, then one line plays
    alone, faster, until the other comes back. A aeolian, 96 bpm."""
    M = "aeolian"
    call = dmel(["1:4 b3:4 4:4 5:4", "b6:8 5:8", "-:16", "-:16"] * 2, "A2", M, 0.9)
    mirror = dmel(["-:16", "-:16", "1':4 b6:4 5:4 4:4", "b3:8 4:8"] * 2, "A2", M, 0.9)
    both_a = dmel(["1:4 b3:4 4:4 5:4", "b6:8 5:8", "4:4 b3:4 2:4 1:4", "2:8 1:8"] * 2, "A2", M, 0.9)
    both_b = dmel(["1':4 b6:4 5:4 4:4", "b3:8 4:8", "5:4 b6:4 b7:4 1':4", "b7:8 1':8"] * 2, "A2", M, 0.8)
    alone = dmel(["1':2 b6:2 5:2 4:2 b3:4 4:4", "1':2 b6:2 5:2 4:2 b3:2 2:2 1:4"] * 2, "A2", M, 0.9)
    cc = ["Am", "F", "Dm", "Am"] * 2
    blades = ["k...a...k.a.a...", "k...a...k.a.a.aa"]
    sections = {
        "in": dict(chords=["Am"] * 2, drums=["a.......a.......", "a.......a...a.a."], parts={}),
        "a": dict(chords=cc, drums=blades, parts={"one": call, "two": mirror}),
        "b": dict(chords=cc, drums=blades, parts={"one": both_a, "two": both_b, "choir": pad(cc, 3, 0.35)}),
        "c": dict(chords=["Am", "Dm", "Am", "Dm"], drums=["a.a.a.a.a.a.a.a."], parts={"two": alone}),
    }
    chords, p, drums = arrange("in a b c a".split(), sections)
    return Track("boss_gorrek", 96, len(chords), [
        Channel(p["one"], s32.cello, 0.48, -0.45, 0.30),
        Channel(p["two"], s32.low_trem, 0.42, 0.45, 0.30),
        Channel(p["choir"], s32.dark_choir, 0.32, 0.0, 0.55, chorus=True),
        Channel(hold_roots(["Am"] * len(chords), 2, 16, 1.0), s32.drone, 0.24, 0.0, 0.10),
    ], drum_bars(drums), 0.55, rt60=2.2, wet=0.35, drum_send=0.2, drum_low=0.2)


def boss_hakka_track():
    """Bloodrage Hakka, a berserker fed by pain: heavy breathing and a
    distorted war drum that doubles and thickens every eight bars with his
    rage; no melody until the rage peaks, then a scream of brass. B phrygian,
    110 bpm."""
    T, M = "B3", "phrygian"
    breath = [(b * STEPS + h, 7, midi_freq(47), 0.6 if h == 0 else 0.4) for b in range(32) for h in (0, 8)]
    scream = dmel(["1':8 b7:4 1':4", "b2':12 1':4", "b7:8 b6:4 5:4", "1:16"] * 2, T, M)
    cc = ["Bm", "C", "Bm", "Bm"] * 2
    sections = {
        "s1": dict(chords=["Bm"] * 8, drums=["K.......K......."], parts={}),
        "s2": dict(chords=["Bm"] * 8, drums=["K...K...K...K..."], parts={"pow": power_stabs(["Bm"] * 8, [0, 8], 2, 3)}),
        "s3": dict(chords=["Bm", "C"] * 4, drums=["K.K.K.K.KdK.KdKd"], parts={"pow": power_stabs(["Bm", "C"] * 4, [0, 4, 8, 12], 2, 2), "trem": hold_roots(["Bm", "C"] * 4, 2, 16, 0.8)}),
        "peak": dict(chords=cc, drums=["KdKdKdKdKdKdKKdd", "KdKdKdKdKdKdKKdd", "KdKdKdKdKdKdKKdd", "KdKdKdKdTTTTTTTT"],
                     parts={"horn": scream, "low": scale_events(dmel(["1:16", "b2:16", "1:16", "1:16"] * 2, "B2", M), 0.8), "pow": power_stabs(cc, [0, 2, 4, 6, 8, 10, 12, 14], 2, 1), "choir": pad(cc, 3, 0.45)}),
    }
    chords, p, drums = arrange("s1 s2 s3 peak".split(), sections)
    return Track("boss_hakka", 110, len(chords), [
        Channel(p["horn"], s32.marcato, 0.55, 0.05, 0.35),
        Channel(p["low"], s32.marcato, 0.35, -0.15, 0.30),
        Channel(p["choir"], s32.dark_choir, 0.34, 0.0, 0.50, chorus=True),
        Channel(p["trem"], s32.low_trem, 0.30, 0.2, 0.25),
        Channel(p["pow"], lambda f, d, v: s32.guitar_dist(f, d, v, mute=d < 0.15), 0.16, -0.1, 0.15),
        Channel(breath, s32.low_trem, 0.24, 0.0, 0.30),
    ], drum_bars(drums), 0.65, rt60=2.0, wet=0.32, drum_send=0.2, drum_low=0.2)


def boss_snaggle_track():
    """Snaggle the Pit Queen, a goblin queen riding a burrowing boar: a
    limping gallop in the mud, a rumble under the earth, a sneering low
    whistle, and the little bell that warns the boar is about to erupt.
    G phrygian, 100 bpm."""
    T, M = "G3", "phrygian"
    tune = ["1:3 b2:1 1:4 b3:4 1:4", "4:4 b3:2 b2:2 1:8", "5:3 b6:1 5:4 4:2 b3:2 b2:4", "1:12 -:4"] * 2
    tc = ["Gm", "Cm", "Gm", "Gm", "Gm", "Cm", "Ab", "Gm"]
    gallop = ["d.dd..d.d.dd..d.", "d.dd..d.d.dd.dd."]
    rumble = [(b * STEPS, 16, midi_freq(43), 0.7) for b in range(8)]
    bell = dmel(["-:16", "-:16", "-:16", "-:12 5':2 5':2"] * 2, "G3", M, 0.5)
    sections = {
        "in": dict(chords=["Gm"] * 4, drums=gallop, parts={"rumble": rumble[:4]}),
        "a": dict(chords=tc, drums=gallop, parts={"whistle": dmel(tune, T, M), "pizz": pulse(tc, [0, 6, 10], 2, 2, 0.7), "rumble": rumble}),
        "b": dict(chords=tc, drums=gallop, parts={"horn": dmel(tune, T, M), "pizz": pulse(tc, [0, 6, 10], 2, 2, 0.7), "rumble": scale_events(rumble, 1.3), "bell": bell}),
    }
    chords, p, drums = arrange("in a b a".split(), sections)
    return Track("boss_snaggle", 100, len(chords), [
        Channel(p["whistle"], s32.low_whistle, 0.44, 0.15, 0.40),
        Channel(p["horn"], s32.marcato, 0.48, 0.05, 0.35),
        Channel(p["pizz"], s32.pizz, 0.40, -0.25, 0.25),
        Channel(p["rumble"], s32.low_trem, 0.34, 0.0, 0.25),
        Channel(p["bell"], s32.toll, 0.30, 0.35, 0.60),
    ], drum_bars(drums), 0.55, rt60=2.2, wet=0.35, drum_send=0.2, drum_low=0.2)


def boss_fenwick_track():
    """Old Fenwick Trapwright, a tinkerer: clockwork. D harmonic minor, 112
    bpm. A pizzicato mechanism turning in sixteenths, ratchet clicks, a
    creaking cello, a crooked music-box tune, then a low horn for the
    springing of the traps."""
    T, M = "D3", "harmonic"
    osti = dmel(["1:1 5:1 b6:1 5:1 1:1 5:1 b6:1 5:1 1:1 5:1 b6:1 5:1 7,:1 5:1 b6:1 5:1"] * 8, T, M, 0.55)
    tune = ["5:4 b6:4 5:4 4:4", "b3:8 2:8", "1:4 2:4 b3:4 4:4", "5:16"] * 2
    creak = dmel(["1:16", "b6,:16", "4,:16", "5,:16"] * 2, "D2", M, 0.7)
    tc = ["Dm", "Bb", "Gm", "A"] * 2
    clicks = ["k...m.mmm...m.m.", "k...m.mmmk..mmmm"]
    sections = {
        "in": dict(chords=["Dm"] * 4, drums=["m.m.m.m.m.m.m.m.", "m.m.m.m.m.mmm.m."], parts={"osti": osti[:64]}),
        "a": dict(chords=tc, drums=clicks, parts={"osti": osti, "box": dmel(tune, "D4", M, 0.6), "cello": creak}),
        "b": dict(chords=tc, drums=clicks, parts={"osti": osti, "horn": dmel(tune, T, M), "cello": creak, "choir": pad(tc, 3, 0.3)}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    return Track("boss_fenwick", 112, len(chords), [
        Channel(p["osti"], s32.pizz, 0.38, -0.2, 0.25),
        Channel(p["box"], s32.music_box, 0.24, 0.3, 0.45, echo=(0.27, 0.2)),
        Channel(p["horn"], s32.marcato, 0.46, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.40, -0.1, 0.30),
        Channel(p["choir"], s32.dark_choir, 0.30, 0.0, 0.55, chorus=True),
        Channel(hold_roots(["Dm"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
    ], drum_bars(drums), 0.45, rt60=2.0, wet=0.32, drum_send=0.15, drum_low=0.2)


def boss_gutrot_track():
    """Gutrot the Cart Baron, a fat noble on a wheeled throne: a pompous,
    lumbering mock-regal march in minor. F aeolian, 84 bpm. An oom-pah of
    low horn and plucks, the throne's wheels creaking, a drum roll for the
    charge."""
    T, M = "F3", "aeolian"
    fan = ["1:3 1:1 5:4 5:4 b6:4", "5:8 b3:8", "4:3 4:1 b3:4 2:4 b3:4", "1:16",
           "1:3 1:1 5:4 b6:4 b7:4", "1':8 5:8", "b6:4 5:4 4:4 2:4", "1:16"]
    fc = ["Fm", "Cm", "Bbm", "Fm", "Fm", "Ab", "Bbm", "Fm"]
    creak = [(b * STEPS + 10, 6, midi_freq(53 + b % 3), 0.4) for b in range(8)]
    march = ["d...m...d...m...", "d...m...d...m...", "d...m...d...m...", "d...m...dddddddd"]

    def oompah(ch):
        return pulse(ch, [0, 8], 1, 4, 0.8) + stabs(ch, [4, 12], 3, 2, 0.45)
    sections = {
        "in": dict(chords=["Fm", "Fm", "Cm", "Fm"], drums=march, parts={"oom": oompah(["Fm", "Fm", "Cm", "Fm"]), "metal": creak[:4]}),
        "a": dict(chords=fc, drums=march, parts={"oom": oompah(fc), "horn": dmel(fan, T, M), "metal": creak}),
        "b": dict(chords=fc, drums=march, parts={"oom": oompah(fc), "cello": dmel(fan, "F2", M), "horn": scale_events(dmel(fan, T, M), 0.5), "choir": pad(fc, 3, 0.35)}),
    }
    chords, p, drums = arrange("in a b in".split(), sections)
    return Track("boss_gutrot", 84, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.30),
        Channel(p["oom"], s32.pizz, 0.42, -0.1, 0.25),
        Channel(p["metal"], s32.bowed_metal, 0.26, 0.35, 0.60),
        Channel(p["choir"], s32.dark_choir, 0.30, 0.0, 0.55, chorus=True),
    ], drum_bars(drums), 0.5, rt60=2.0, wet=0.32, drum_send=0.2, drum_low=0.2)


def boss_mazka_track():
    """Mazka Flamecaller, a hexing shaman ringed by six ritual fires: a
    hypnotic 6/8 of hand drums and rattles, a drone, a snake-charmer's hex on
    a low whistle (E phrygian dominant), a chant, then a low horn. 132 bpm."""
    T, M = "E3", "phrygian_dom"
    with bar_of(12):
        hexm = ["1:3 b2:3 3:6", "4:3 3:3 b2:6", "1:2 b2:2 3:2 4:2 5:4", "b6:6 5:6",
                "4:3 3:3 b2:3 3:3", "1:12", "b2:6 3:6", "1:12"]
        chant = dmel(["1:3 -:3 1:3 b2:3"] * 8, "E3", M, 0.7)
        hc = ["E", "F", "E", "Am", "Dm", "E", "F", "E"]
        hand, rattle = ["d..t.td..t.t"], ["d.mt.td.mt.m", "d.mt.tdmmt.m"]
        sections = {
            "in": dict(chords=["E"] * 4, drums=hand, parts={}),
            "a": dict(chords=hc, drums=hand, parts={"whistle": dmel(hexm, "E4", M, 0.85)}),
            "b": dict(chords=hc, drums=rattle, parts={"chant": chant}),
            "c": dict(chords=hc, drums=rattle, parts={"whistle": dmel(hexm, "E4", M), "chant": chant}),
            "d": dict(chords=hc, drums=rattle, parts={"horn": dmel(hexm, T, M), "chant": chant, "choir": pad(hc, 3, 0.35)}),
        }
        chords, p, drums = arrange("in a b c d c in".split(), sections)
        dbars = drum_bars(drums)
        drone = hold_roots(["E"] * len(chords), 2, None, 1.0)
    return Track("boss_mazka", 132, len(chords), [
        Channel(p["whistle"], s32.low_whistle, 0.42, 0.15, 0.45, echo=(0.34, 0.25)),
        Channel(p["horn"], s32.marcato, 0.48, 0.05, 0.35),
        Channel(p["chant"], s32.dark_choir, 0.40, -0.1, 0.45),
        Channel(p["choir"], s32.dark_choir, 0.30, 0.0, 0.55, chorus=True),
        Channel(drone, s32.drone, 0.26, 0.0, 0.10),
    ], dbars, 0.55, rt60=2.2, wet=0.38, drum_send=0.2, drum_low=0.2, steps=12)


# =======================================================================
# The gods' music (2026-11-07, Ricardo: "God music should also be
# godlike"): longer, slower and bigger than a boss's: a full choir (low and
# high), horns doubled in octaves, an organ, great drums, a tolling bell, a
# long hall reverb.
# =======================================================================

def octaves(events, k=0.6):
    """The line doubled an octave below (the godlike weight)."""
    return [(e[0], e[1], e[2] / 2, e[3] * k) for e in events]


def boss_morwen_track():
    """Morwen, the Hollow Queen: a requiem for a queen who will not stay
    dead. F# aeolian, 56 bpm, 2:51. The choir sings her theme over an organ
    and a tolling clock bell; between her rebirths only a heartbeat; each
    rebirth adds a voice (strings, then children's voices in the Veil, then
    glass falling like rain), and at the last all of it at once, the clock
    bell doubled."""
    T, M = "F#3", "aeolian"
    q = ["1:8 b3:4 2:4", "1:4 b7,:4 1:8", "b3:6 4:2 5:8", "4:8 b3:8",
         "b6:8 5:4 4:4", "b3:6 2:2 1:8", "2:4 b3:4 b2:4 1:4", "1:16"]
    qc = ["F#m", "E", "A", "Bm", "D", "A", "G", "F#m"]
    heart = ["T..T............", "T..T........T..T"]
    rain = dmel(["-:2 5':1 -:5 1'':1 -:3 b3':1 -:3", "-:5 4':1 -:4 5':1 -:5"] * 4, "F#3", M, 0.4)
    choir = dmel(q, T, M)
    sections = {
        "hb": dict(chords=["F#m"] * 2, drums=heart, parts={}),
        "p1": dict(chords=qc, drums=heart, parts={"choir": choir, "organ": pad(qc, 3, 0.4)}),
        "p2": dict(chords=qc, drums=heart, parts={"choir": choir, "organ": pad(qc, 3, 0.4), "cello": dmel(q, "F#2", M, 0.8), "trem": pad(qc, 2, 0.35)}),
        "p3": dict(chords=qc, drums=heart, parts={"choir": choir, "organ": pad(qc, 3, 0.4), "cello": dmel(q, "F#2", M, 0.8),
                                                   "high": dmel(q, "F#4", M, 0.55)}),
        "p5": dict(chords=qc, drums=["d..T....d..T....", "d..T....d..T..dd"],
                   parts={"choir": choir, "organ": pad(qc, 3, 0.45), "cello": dmel(q, "F#2", M, 0.8), "high": dmel(q, "F#4", M, 0.6),
                          "horn": dmel(q, T, M, 0.8) + octaves(dmel(q, T, M, 0.8)), "rain": rain, "trem": pad(qc, 2, 0.35)}),
    }
    chords, p, drums = arrange("hb p1 hb p2 hb p3 hb p5".split(), sections)
    bell = []
    for b, c in enumerate(chords):
        if b >= 32:
            bell += [(b * STEPS, 8, midi_freq(42), 0.7), (b * STEPS + 8, 8, midi_freq(42), 0.6)]
        elif b % 10 >= 2:
            bell.append((b * STEPS, 16, midi_freq(42), 0.6))
    return Track("boss_morwen", 56, len(chords), [
        Channel(p["choir"], s32.dark_choir, 0.50, 0.0, 0.60),
        Channel(p["high"], s32.choir, 0.30, 0.15, 0.70, chorus=True),
        Channel(p["organ"], s32.organ, 0.30, -0.1, 0.60, chorus=True),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.40),
        Channel(p["trem"], s32.low_trem, 0.22, 0.25, 0.45),
        Channel(p["horn"], s32.marcato, 0.40, 0.05, 0.45),
        Channel(p["rain"], s32.music_box, 0.20, 0.4, 0.70, echo=(0.4, 0.3)),
        Channel(bell, s32.toll, 0.26, 0.3, 0.75),
        Channel(hold_roots(["F#m"] * len(chords), 2, 16, 1.0), s32.drone, 0.24, 0.0, 0.15),
    ], drum_bars(drums), 0.5, rt60=4.5, wet=0.55, drum_send=0.3, drum_low=0.2)


def ember_zulvahar_track():
    """Zul'Vahar, the Ember Crown: the reading of the terms. Ancient,
    patient, inevitable, a king who never raises his voice. Bb phrygian, 72
    bpm, 2:30. One slow theme in a low choir and a detuned organ, rebuilt
    for each clause: I a stiff square march, II a ticking clock under rising
    strings, III a thin, starved texture with no warmth, IV pulsing drones
    (the pylons), V every layer at once. Between the clauses a held chord,
    no beat."""
    T, M = "Bb2", "phrygian"
    th = ["1:8 b2:8", "1:4 b7,:4 b6,:8", "b6,:4 b7,:4 1:4 b3:4", "b2:12 1:4"] * 2
    tc = ["Bbm", "Gb", "Ab", "B"] * 2
    rise = dmel(["1:4 2:4 b3:4 4:4", "5:4 b6:4 b7:4 1':4"] * 4, "Bb2", M, 0.6)
    pylons = []
    for tone, vel in (("Bb1", 0.7), ("F2", 0.55), ("Bb2", 0.5), ("B2", 0.4)):
        f = note(tone)
        pylons += [(b * STEPS + h, 1, f, vel) for b in range(8) for h in range(0, 16, 2)]
    choir = dmel(th, T, M)
    sections = {
        "rest": dict(chords=["Bbm"], parts={"hold": pad(["Bbm"], 3, 0.45)}),
        "I": dict(chords=tc, drums=["K...s...K...s...", "K...s...K...s.s."], parts={"choir": choir, "organ": pad(tc, 3, 0.35), "horn": dmel(th, "Bb2", M, 0.7)}),
        "II": dict(chords=tc, drums=["m.m.m.m.m.m.m.m."], parts={"choir": choir, "organ": pad(tc, 3, 0.35), "cello": rise, "trem": pad(tc, 3, 0.3)}),
        "III": dict(chords=tc, parts={"thin": dmel(th, "Bb3", M, 0.6), "metal": pulse(tc, [0], 4, 16, 0.3)}),
        "IV": dict(chords=tc, drums=["d.......d......."], parts={"choir": choir, "pylons": pylons}),
        "V": dict(chords=tc, drums=["K.m.s.m.K.m.s.m.", "K.m.s.m.K.m.sdmd"],
                  parts={"choir": choir, "high": dmel(th, "Bb3", M, 0.5), "organ": pad(tc, 3, 0.4), "horn": dmel(th, "Bb2", M) + octaves(dmel(th, "Bb2", M)),
                         "pylons": scale_events(pylons, 0.7), "cello": rise}),
    }
    chords, p, drums = arrange("I rest II rest III rest IV rest V rest".split(), sections)
    tolls = [e for e in hold_roots(chords, 1, 16, 0.6) if (e[0] // STEPS) in (36, 40)]
    return Track("ember_zulvahar", 72, len(chords), [
        Channel(p["choir"], s32.dark_choir, 0.50, 0.0, 0.55),
        Channel(p["high"], s32.choir, 0.28, 0.15, 0.65, chorus=True),
        Channel(p["organ"], s32.organ, 0.30, -0.1, 0.55, chorus=True),
        Channel(p["hold"], s32.dark_choir, 0.40, 0.0, 0.70, chorus=True),
        Channel(p["horn"], s32.marcato, 0.42, 0.05, 0.40),
        Channel(p["cello"], s32.cello, 0.40, -0.25, 0.35),
        Channel(p["trem"], s32.low_trem, 0.22, 0.25, 0.40),
        Channel(p["thin"], s32.organ, 0.26, 0.0, 0.30),
        Channel(p["metal"], s32.bowed_metal, 0.20, 0.35, 0.70),
        Channel(p["pylons"], s32.low_trem, 0.30, 0.0, 0.25),
        Channel(tolls, s32.toll, 0.26, 0.3, 0.75),
    ], drum_bars(drums), 0.55, rt60=4.0, wet=0.50, drum_send=0.25, drum_low=0.2)


## Gor'Thak's Maw: the theme every movement is built on (E phrygian).
MAW = ["1:6 1:2 b2:4 1:4", "b3:8 b2:4 1:4", "b7,:6 1:2 b2:4 b3:4", "1:16"]
MAW_CHORDS = ["Em", "F", "Dm", "Em"]


def gorthak_1_track():
    """Gor'Thak, the Red Maw, I: the shield wall. A war god's ritual: every
    beat stamped by the wall, a deep horn in octaves, the choir under it.
    E phrygian, 84 bpm."""
    T, M = "E3", "phrygian"
    stamp = ["K...K...K...K...", "K...K...K...K.d.", "K...K...K...K...", "K.d.K.d.KdKdKKKK"]
    horn = dmel(MAW * 2, T, M)
    sections = {
        "in": dict(chords=["Em"] * 4, drums=stamp, parts={}),
        "a": dict(chords=MAW_CHORDS * 2, drums=stamp, parts={"horn": horn + octaves(horn), "choir": pad(MAW_CHORDS * 2, 3, 0.4)}),
        "b": dict(chords=MAW_CHORDS * 2, drums=stamp, parts={"horn": horn + octaves(horn), "choir": pad(MAW_CHORDS * 2, 3, 0.5), "high": pad(MAW_CHORDS * 2, 4, 0.3)}),
    }
    chords, p, drums = arrange("in a b".split(), sections)
    return Track("gorthak_1", 84, len(chords), _god_channels(p, chords, "Em"), drum_bars(drums), 0.65, rt60=3.2, wet=0.45, drum_send=0.25, drum_low=0.2)


def gorthak_2_track():
    """II: the pikes, a staccato march: snare rolls, the Maw theme in short
    strokes on the strings, horn calls. E phrygian, 120 bpm."""
    T, M = "E3", "phrygian"
    stac = dmel(["1:2 1:2 1:2 1:2 b2:2 b2:2 1:4", "b3:2 b3:2 b3:2 b2:2 1:8", "b7,:2 b7,:2 1:2 1:2 b2:2 b2:2 b3:4", "1:2 1:2 1:2 1:2 1:8"] * 2, "E3", M, 0.8)
    calls = dmel(["-:16", "-:8 5:4 b6:4", "-:16", "5:4 b6:4 1':8"] * 2, T, M)
    march = ["k.g.k.s.k.ggk.s.", "k.g.k.s.k.ggksgs", "k.g.k.s.k.ggk.s.", "kgggkgggKdKdsgsg"]
    sections = {
        "in": dict(chords=["Em"] * 4, drums=march, parts={"osti": stac[:32]}),
        "a": dict(chords=MAW_CHORDS * 2, drums=march, parts={"osti": stac, "horn": calls + octaves(calls)}),
        "b": dict(chords=MAW_CHORDS * 2, drums=march, parts={"osti": stac, "horn": dmel(MAW * 2, T, M) + octaves(dmel(MAW * 2, T, M)), "choir": pad(MAW_CHORDS * 2, 3, 0.45)}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    ch = _god_channels(p, chords, "Em")
    ch.append(Channel(p["osti"], s32.pizz, 0.42, -0.25, 0.25))
    return Track("gorthak_2", 120, len(chords), ch, drum_bars(drums), 0.45, rt60=2.6, wet=0.40, drum_send=0.22, drum_low=0.2)


def gorthak_3_track():
    """III: the siege: great thuds far apart, a groaning choir sliding
    between the Maw's chords, the theme slow on cellos and horns. E phrygian,
    60 bpm."""
    T, M = "E3", "phrygian"
    thud = ["K.......T.......", "K...........T.T.", "K.......T.......", "K.......K..TT.TT"]
    slow = dmel(["1:16", "b2:16", "b3:8 b2:8", "1:16"] * 2, "E2", M)
    sections = {
        "in": dict(chords=["Em", "F"] * 2, drums=thud, parts={"choir": pad(["Em", "F"] * 2, 3, 0.45)}),
        "a": dict(chords=MAW_CHORDS * 2, drums=thud, parts={"choir": pad(MAW_CHORDS * 2, 3, 0.5), "cello": dmel(MAW * 2, "E2", M), "horn": slow + octaves(slow, 0.5)}),
        "b": dict(chords=MAW_CHORDS, drums=thud, parts={"choir": pad(MAW_CHORDS, 3, 0.55), "high": pad(MAW_CHORDS, 4, 0.3), "horn": dmel(MAW, T, M) + octaves(dmel(MAW, T, M))}),
    }
    chords, p, drums = arrange("in a b".split(), sections)
    return Track("gorthak_3", 60, len(chords), _god_channels(p, chords, "Em"), drum_bars(drums), 0.7, rt60=4.0, wet=0.5, drum_send=0.3, drum_low=0.2)


def gorthak_4_track():
    """IV: the wolves: a stampede of drums in sixteenths, racing tremolo, the
    Maw theme on horns over it. E phrygian, 150 bpm."""
    T, M = "E3", "phrygian"
    run = dmel(["1:1 b2:1 1:1 b3:1 1:1 b2:1 1:1 4:1 1:1 b2:1 1:1 b3:1 b2:1 1:1 b7,:1 1:1"] * 8, "E3", M, 0.5)
    pack = ["dddKdddKdddKddKK", "dddKdddKdddKddKK", "dddKdddKdddKddKK", "dTdTdTdTKKKKTTTT"]
    horn = dmel(MAW * 2, T, M)
    sections = {
        "in": dict(chords=["Em"] * 8, drums=pack, parts={"run": run}),
        "a": dict(chords=MAW_CHORDS * 2, drums=pack, parts={"run": run, "horn": horn + octaves(horn)}),
        "b": dict(chords=MAW_CHORDS * 2, drums=pack, parts={"run": run, "horn": horn + octaves(horn), "choir": pad(MAW_CHORDS * 2, 3, 0.5), "high": pad(MAW_CHORDS * 2, 4, 0.3)}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    ch = _god_channels(p, chords, "Em")
    ch.append(Channel(p["run"], s32.low_trem, 0.32, 0.25, 0.25))
    return Track("gorthak_4", 150, len(chords), ch, drum_bars(drums), 0.6, rt60=2.4, wet=0.38, drum_send=0.2, drum_low=0.2)


def gorthak_5_track():
    """V: the Maw opens. The march stops in a roar; one orc voice chants
    the Maw theme alone over a throat-sung drone; then the whole host, the
    held chord of the window wide open. E phrygian, 64 bpm."""
    T, M = "E3", "phrygian"
    voice = dmel(MAW * 2, T, M)
    sections = {
        "roar": dict(chords=["Em"], drums=["C...C...C...CCCC"], parts={}),
        "hush": dict(chords=["Em"], parts={}),
        "one": dict(chords=MAW_CHORDS * 2, parts={"choir": voice, "throat": hold_roots(["Em"] * 8, 2, 16, 1.0)}),
        "all": dict(chords=MAW_CHORDS * 2, drums=["d.......d.......", "d.......d...d.d."],
                    parts={"choir": voice, "throat": hold_roots(["Em"] * 8, 2, 16, 1.0), "high": pad(MAW_CHORDS * 2, 4, 0.35),
                           "horn": voice + octaves(voice), "hold": pad(MAW_CHORDS * 2, 3, 0.5)}),
    }
    chords, p, drums = arrange("roar hush one all".split(), sections)
    ch = _god_channels(p, chords, "Em")
    ch.append(Channel(p["throat"], s32.throat_sing, 0.32, 0.0, 0.25))
    ch.append(Channel(p["hold"], s32.dark_choir, 0.36, -0.1, 0.65, chorus=True))
    return Track("gorthak_5", 64, len(chords), ch, drum_bars(drums), 0.65, rt60=4.0, wet=0.5, drum_send=0.3, drum_low=0.2)


def _god_channels(p, chords, root, choir=0.44, high=0.26, drone=0.22):
    """The parts every god movement may use (missing parts are silent). A movement whose dark choir
    stood over its tune (sound_audit mix, BEDLOUD, 2026-11-11) passes its own `choir`, `high`, `drone`."""
    return [
        Channel(p.get("horn", []), s32.marcato, 0.48, 0.05, 0.40),
        Channel(p.get("cello", []), s32.cello, 0.42, -0.25, 0.35),
        Channel(p.get("choir", []), s32.dark_choir, choir, 0.0, 0.55, chorus=True),
        Channel(p.get("high", []), s32.choir, high, 0.15, 0.65, chorus=True),
        Channel(hold_roots([root] * len(chords), 2, 16, 1.0), s32.drone, drone, 0.0, 0.12),
    ]


# --- The Deepmoss: four troll field bosses and Ulgrim, the Mountain (2026-11-07) ---

def boss_mossback_track():
    """Mossback, an old brute who heals himself where he stands: slow, damp,
    patient. A minor, 58 bpm. Bowed cellos and a bog-wet drone, a breathing
    sub; wooden clacks on the beat of the club; sweet, sick minor thirds in the
    horn. The patches grow: a choir pad swells in the second half."""
    T, M = "A2", "aeolian"
    th = ["1:6 b3:2 1:4 b3:4", "b3:8 4:4 b3:4", "1:6 b3:2 5:4 b3:4", "b3:8 2:8",
          "b3:6 4:2 5:4 b6:4", "5:8 4:4 b3:4", "b3:4 2:4 b3:4 1:4", "1:16"]
    tc = ["Am", "Dm", "Am", "Em", "F", "Dm", "Em", "Am"]
    clack = ["m...m...m...m...", "m...m...m.m.m..."]
    sections = {
        "in": dict(chords=["Am"] * 2, drums=["m...............", "m.......m......."], parts={"sub": hold_roots(["Am"] * 2, 1, 8, 0.9)}),
        "a": dict(chords=tc, drums=clack, parts={"cello": dmel(th, "A2", M), "horn": scale_events(dmel(th, "A3", M), 0.7),
                                                 "sub": hold_roots(tc, 1, 8, 0.9)}),
        "b": dict(chords=tc, drums=clack + ["m...m...m...m.mm"],
                  parts={"cello": dmel(th, "A2", M), "horn": scale_events(dmel(th, "A3", M), 0.8), "sub": hold_roots(tc, 1, 8, 0.9),
                         "choir": pad(tc, 3, 0.45), "high": pad(tc, 4, 0.28)}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    return Track("boss_mossback", 58, len(chords), [
        Channel(p["cello"], s32.cello, 0.46, -0.25, 0.40),
        Channel(p["horn"], s32.marcato, 0.38, 0.1, 0.40),
        Channel(p["sub"], s32.drone, 0.26, 0.0, 0.12),
        Channel(p["choir"], s32.dark_choir, 0.38, 0.0, 0.55, chorus=True),
        Channel(p["high"], s32.choir, 0.20, 0.15, 0.65, chorus=True),
        Channel(hold_roots(["Am"] * len(chords), 2, 16, 1.0), s32.drone, 0.20, 0.0, 0.12),
    ], drum_bars(drums), 0.5, rt60=3.0, wet=0.42, drum_send=0.2, drum_low=0.2)


def boss_boulderchin_track():
    """Boulderchin, a proud thrower: a lumbering 6/8 stomp. D dorian-dark
    (phrygian), 96 bpm. Deep toms like rolling stone, a sparse bass, a sling
    whistle that climbs before every volley; when the stock runs out the beat
    drops away and only the drone is left."""
    T, M = "D3", "phrygian"
    with bar_of(12):
        th = ["1:6 b2:3 1:3", "b3:6 b2:3 1:3", "4:6 b3:3 b2:3", "1:12",
              "5:6 b6:3 5:3", "4:6 b3:3 b2:3", "b2:3 b3:3 4:3 b3:3", "1:12"]
        tc = ["Dm", "Eb", "Gm", "Dm", "Am", "Gm", "Eb", "Dm"]
        stomp = ["K.....T.....", "K.....T.u.t.", "K.....T.....", "K..t..T.u.t."]
        whistle = [(8 * 12 + 9, 1, midi_freq(62), 0.5), (8 * 12 + 10, 1, midi_freq(65), 0.55), (8 * 12 + 11, 1, midi_freq(69), 0.6)]
        whistle += [(b * 12 + 9 + k, 1, midi_freq(62 + 3 * k), 0.5 + 0.05 * k) for b in (3, 7, 11) for k in range(3)]
        sections = {
            "in": dict(chords=["Dm"] * 2, drums=["K.....T.....", "K.....T.u.t."], parts={}),
            "a": dict(chords=tc, drums=stomp, parts={"cello": dmel(th, "D2", M), "horn": scale_events(dmel(th, T, M), 0.8)}),
            "b": dict(chords=tc, drums=stomp, parts={"cello": dmel(th, "D2", M), "horn": scale_events(dmel(th, T, M), 0.9), "choir": pad(tc, 3, 0.4),
                                                     "whistle": whistle}),
            "empty": dict(chords=["Dm"] * 4, drums=["............"], parts={"choir": pad(["Dm"] * 4, 3, 0.35)}),
        }
        chords, p, drums = arrange("in a b empty a b".split(), sections)
        dbars = drum_bars(drums)
    return Track("boss_boulderchin", 96, len(chords), [
        Channel(p["cello"], s32.cello, 0.46, -0.25, 0.35),
        Channel(p["horn"], s32.marcato, 0.40, 0.1, 0.40),
        Channel(p["choir"], s32.dark_choir, 0.36, 0.0, 0.50, chorus=True),
        Channel(p["whistle"], s32.low_whistle, 0.32, 0.25, 0.55, echo=(0.4, 0.3)),
        Channel(hold_roots(["Dm"] * len(chords), 1, 12, 1.0), s32.drone, 0.24, 0.0, 0.10),
    ], dbars, 0.7, rt60=2.6, wet=0.38, drum_send=0.2, drum_low=0.2, steps=12)


def boss_greasetooth_track():
    """Greasetooth, a grotesque cook, greedy and wheezing: a queasy swing in
    6/8. Bb phrygian, 84 bpm. Two bowed saws a hair apart (off-key on
    purpose), bubbling bass pulses, hats for the sizzle and a ladle on iron.
    As the cloud grows a choking throat drone climbs a note a section."""
    T, M = "Bb2", "phrygian"
    with bar_of(12):
        th = ["1:3 b2:3 1:3 b3:3", "b3:6 b2:3 1:3", "4:3 b3:3 b2:3 1:3", "b2:12",
              "1:3 1:3 b2:3 b3:3", "4:6 5:3 b6:3", "5:3 4:3 b3:3 b2:3", "1:12"]
        tc = ["Bbm", "Bbm", "Cm", "Bbm", "Bbm", "Gb", "Cm", "Bbm"] if False else ["Am", "Am", "Bm", "Am", "Am", "F", "Bm", "Am"]
        bubble = pulse(["Am"] * 8, [0, 3, 6, 8, 9], 2, 1, 0.7)
        swing = ["K.a.e.K.a.e.", "K.a.eeK.a.eh", "K.a.e.K.a.e.", "K.a.eeKaaeeh"]
        sections = {
            "in": dict(chords=["Am"] * 2, drums=["K.a.e.K.a.e."] * 2, parts={"bub": bubble[:10]}),
            "a": dict(chords=tc, drums=swing, parts={"saw": dmel(th, "A3", "phrygian", 0.8), "saw2": dmel(th, "A3", "phrygian", 0.6), "bub": pulse(tc, [0, 3, 6, 8, 9], 2, 1, 0.7)}),
            "b": dict(chords=tc, drums=swing, parts={"saw": dmel(th, "A3", "phrygian", 0.8), "saw2": dmel(th, "A3", "phrygian", 0.6), "bub": pulse(tc, [0, 3, 6, 8, 9], 2, 1, 0.7),
                                                     "throat": hold_roots(tc, 2, 12, 0.9)}),
            "c": dict(chords=tc, drums=swing, parts={"saw": dmel(th, "A3", "phrygian", 0.9), "saw2": dmel(th, "A3", "phrygian", 0.7), "bub": pulse(tc, [0, 3, 6, 8, 9], 2, 1, 0.8),
                                                     "throat": hold_roots(tc, 3, 12, 1.0), "choir": pad(tc, 3, 0.4)}),
        }
        chords, p, drums = arrange("in a b a c".split(), sections)
        dbars = drum_bars(drums)
    detune = [(e[0], e[1], e[2] * 1.035, e[3]) for e in p["saw2"]]
    return Track("boss_greasetooth", 84, len(chords), [
        Channel(p["saw"], s32.bowed_metal, 0.36, -0.1, 0.40),
        Channel(detune, s32.bowed_metal, 0.30, 0.15, 0.40),
        Channel(p["bub"], s32.pluck_dark, 0.44, 0.0, 0.15),
        Channel(p["throat"], s32.throat_sing, 0.32, 0.0, 0.25),
        Channel(p["choir"], s32.dark_choir, 0.30, 0.0, 0.50, chorus=True),
        Channel(hold_roots(["Am"] * len(chords), 1, 12, 1.0), s32.drone, 0.20, 0.0, 0.10),
    ], dbars, 0.5, rt60=1.8, wet=0.28, drum_send=0.15, drum_low=0.2, steps=12)


def boss_stalagmaw_track():
    """Stalagmaw, a cave beast, hungry and cornered: nervous, irregular
    pulses in a cave that rings. E phrygian, 80 bpm. Scraped metal and stone
    knocks, a low growl in the brass; the pulses follow the cave-in patterns.
    The last section is the enrage: a grinding guitar under a faster knock."""
    T, M = "E2", "phrygian"
    growl = ["1:3 -:1 1:2 b2:2 -:2 1:3 -:3", "b2:2 -:2 1:4 -:1 b3:3 b2:3 -:1", "1:2 1:1 -:1 b2:4 1:2 -:2 b7,:2 -:2", "1:6 -:2 b2:4 1:4"]
    scrape = ["-:4 5:6 -:6", "-:8 b6:6 -:2", "-:2 5:4 -:10", "-:12 4:4"] * 2
    knock = ["k.m...m..k.m....", "k..m.m...k...mm.", "k.m...m.k..m..m.", "k...mm..k.m.m.m."]
    sections = {
        "in": dict(chords=["Em"] * 4, drums=knock, parts={"scrape": dmel(scrape, "E4", M, 0.5)[:6]}),
        "a": dict(chords=["Em", "F", "Em", "Dm"] * 2, drums=knock, parts={"growl": dmel(growl * 2, "E3", M), "scrape": dmel(scrape, "E4", M, 0.5), "cello": dmel(growl * 2, "E2", M, 0.7)}),
        "b": dict(chords=["Em", "F", "Em", "Dm"] * 2, drums=knock, parts={"growl": dmel(growl * 2, "E3", M), "scrape": dmel(scrape, "E4", M, 0.6), "cello": dmel(growl * 2, "E2", M, 0.8),
                                                                           "choir": pad(["Em", "F", "Em", "Dm"] * 2, 3, 0.35)}),
        "enrage": dict(chords=["Em", "F"] * 4, drums=["kkmkkmkkmkkmkmkm", "kkmkkmkkmkkmKKKK"],
                       parts={"growl": dmel(growl * 2, "E3", M), "pow": pulse(["Em", "F"] * 4, [0, 2, 4, 6, 8, 10, 12, 14], 2, 1, 0.8), "cello": dmel(growl * 2, "E2", M, 0.9)}),
    }
    chords, p, drums = arrange("in a b a enrage".split(), sections)
    return Track("boss_stalagmaw", 80, len(chords), [
        Channel(p["growl"], s32.marcato, 0.48, 0.05, 0.50),
        Channel(p["cello"], s32.cello, 0.40, -0.25, 0.40),
        Channel(p["scrape"], s32.bowed_metal, 0.30, 0.3, 0.60, echo=(0.37, 0.35)),
        Channel(p["choir"], s32.dark_choir, 0.30, 0.0, 0.55, chorus=True),
        Channel(p["pow"], lambda f, d, v: s32.guitar_dist(f, d, v, mute=d < 0.15), 0.22, -0.1, 0.20),
        Channel(hold_roots(["Em"] * len(chords), 1, 16, 1.0), s32.drone, 0.22, 0.0, 0.12),
    ], drum_bars(drums), 0.6, rt60=4.6, wet=0.52, drum_send=0.3, drum_low=0.2)


# Ulgrim, the Mountain: five movements in D aeolian (stone, slow, indifferent). Bells (toll) mark his strikes.
ULG_CH = ["Dm", "Bb", "Gm", "Dm", "Am", "Bb", "Gm", "Dm"]
ULG = ["1:8 b3:4 2:4", "b3:6 4:2 5:8", "b6:8 5:4 4:4", "b3:4 2:4 1:8"] * 2


def _ulg_channels(p, chords, bells=(), choir=0.44):
    ch = _god_channels(p, chords, "Dm", choir=choir)
    ch.append(Channel(list(bells), s32.toll, 0.46, 0.0, 0.60))
    ch.append(Channel(p.get("grind", []), s32.riser, 0.26, 0.0, 0.5))
    ch.append(Channel(p.get("quake", []), s32.low_trem, 0.28, 0.2, 0.30))
    return ch


def _bells(chords, every, note=38, vel=0.7, offset=0):
    return [(b * STEPS, 16, midi_freq(note), vel) for b in range(len(chords)) if b % every == offset]


def ulgrim_1_track():
    """Ulgrim I, the Heave: a heartbeat under a stone that has not moved in
    ten thousand years; a cathedral drone, a stone choir, a bell every four
    bars. D aeolian, 50 bpm."""
    T, M = "D3", "aeolian"
    heart = ["T..T............", "T..T........T..T"]
    sections = {
        "in": dict(chords=["Dm"] * 4, drums=heart, parts={}),
        "a": dict(chords=ULG_CH, drums=heart, parts={"choir": pad(ULG_CH, 3, 0.4), "cello": dmel(ULG, "D2", M, 0.8)}),
        "b": dict(chords=ULG_CH, drums=heart, parts={"choir": dmel(ULG, T, M), "cello": dmel(ULG, "D2", M, 0.8), "horn": octaves(dmel(ULG, T, M), 0.5), "high": pad(ULG_CH, 4, 0.25)}),
    }
    chords, p, drums = arrange("in a b".split(), sections)
    return Track("ulgrim_1", 50, len(chords), _ulg_channels(p, chords, _bells(chords, 4), choir=0.31), drum_bars(drums), 0.6, rt60=4.4, wet=0.5, drum_send=0.3, drum_low=0.2)


def ulgrim_2_track():
    """II, the Walls Close: the heartbeat quickens; a grinding that climbs a
    little every bar; the stone choir leans in. D aeolian, 60 bpm."""
    T, M = "D3", "aeolian"
    beat = ["T..T..T.T.......", "T..T..T.T..T..T."]
    sections = {
        "in": dict(chords=["Dm"] * 4, drums=beat, parts={}),
        "a": dict(chords=ULG_CH, drums=beat, parts={"choir": pad(ULG_CH, 3, 0.45), "cello": dmel(ULG, "D2", M, 0.8)}),
        "b": dict(chords=ULG_CH, drums=beat, parts={"choir": dmel(ULG, T, M), "horn": octaves(dmel(ULG, T, M), 0.5), "cello": dmel(ULG, "D2", M, 0.9), "high": pad(ULG_CH, 4, 0.3)}),
    }
    chords, p, drums = arrange("in a b".split(), sections)
    p["grind"] = [(b * STEPS, STEPS, midi_freq(26 + b * 0.5) , 0.5) for b in range(len(chords))]
    return Track("ulgrim_2", 60, len(chords), _ulg_channels(p, chords, _bells(chords, 2), choir=0.31), drum_bars(drums), 0.65, rt60=4.0, wet=0.48, drum_send=0.28, drum_low=0.2)


def ulgrim_3_track():
    """III, the Slope: a tilted, falling figure on cello and horn, each bar a
    step lower than the last, over a choir that slides. D aeolian, 66 bpm."""
    T, M = "D3", "aeolian"
    fall = ["5:2 4:2 b3:2 2:2 1:2 b7,:2 b6,:2 5,:2", "4:2 b3:2 2:2 1:2 b7,:2 b6,:2 5,:2 4,:2"] * 4
    slide = ["Dm", "Dm", "Cm", "Cm", "Bb", "Bb", "Gm", "Gm"]
    sections = {
        "in": dict(chords=["Dm", "Cm"] * 2, drums=["K...............", "K.......T......."], parts={"quake": hold_roots(["Dm", "Cm"] * 2, 2, 16, 0.6)}),
        "a": dict(chords=slide, drums=["K.......T.......", "K.......T...T..."], parts={"cello": dmel(fall, "D3", M), "horn": octaves(dmel(fall, "D3", M), 0.7), "choir": pad(slide, 3, 0.4)}),
        "b": dict(chords=slide, drums=["K.......T.......", "K..T....T..T...."], parts={"cello": dmel(fall, "D3", M), "horn": octaves(dmel(fall, "D3", M), 0.7), "choir": pad(slide, 3, 0.45), "high": pad(slide, 4, 0.3)}),
    }
    chords, p, drums = arrange("in a b".split(), sections)
    return Track("ulgrim_3", 66, len(chords), _ulg_channels(p, chords, _bells(chords, 4, 36)), drum_bars(drums), 0.6, rt60=3.8, wet=0.48, drum_send=0.28, drum_low=0.2)


def ulgrim_4_track():
    """IV, the Four Quarters: four voices, each holding one note of the chord;
    every four bars the notes pass to the next voice, like the quarters
    flipping. D aeolian, 70 bpm."""
    T, M = "D3", "aeolian"
    def voice(degs, octave):
        return dmel(["%s:16" % d for d in degs], octave, M)
    rot = [["1", "b3", "5", "b7"], ["b3", "5", "b7", "1"], ["5", "b7", "1", "b3"], ["b7", "1", "b3", "5"]]
    seq = []
    for k in range(4):
        seq += [rot[k]] * 2
    def part(i, octave):
        return voice([seq[b][i] for b in range(8)], octave)
    qc = ["Dm", "Dm", "Gm", "Gm", "Bb", "Bb", "Am", "Am"]
    beat = ["T..T....T..T....", "T..T..T.T..T.T.."]
    sections = {
        "in": dict(chords=["Dm"] * 4, drums=beat, parts={}),
        "a": dict(chords=qc, drums=beat, parts={"choir": part(0, "D3"), "high": part(1, "D4"), "horn": part(2, "D3"), "cello": part(3, "D2")}),
        "b": dict(chords=qc, drums=beat, parts={"choir": part(1, "D3"), "high": part(2, "D4"), "horn": part(3, "D3"), "cello": part(0, "D2")}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    return Track("ulgrim_4", 70, len(chords), _ulg_channels(p, chords, _bells(chords, 4, 38, 0.6, 2)), drum_bars(drums), 0.6, rt60=3.8, wet=0.46, drum_send=0.26, drum_low=0.2)


def ulgrim_5_track():
    """V, the Mountain Stands: the whole stone choir, a heartbeat drum and a
    bell on every strike; the Heart opens in a held chord, then the walls
    come in again. D aeolian, 64 bpm."""
    T, M = "D3", "aeolian"
    beat = ["T..T..T.T..T..T.", "d..d..d.T..T.dTT"]
    sections = {
        "roar": dict(chords=["Dm"], drums=["C...C...C...CCCC"], parts={}),
        "a": dict(chords=ULG_CH, drums=beat, parts={"choir": dmel(ULG, T, M), "horn": dmel(ULG, T, M) + octaves(dmel(ULG, T, M)), "cello": dmel(ULG, "D2", M, 0.9),
                                                    "high": pad(ULG_CH, 4, 0.3)}),
        "heart": dict(chords=["Dm", "Bb", "Gm", "Dm"], parts={"choir": pad(["Dm", "Bb", "Gm", "Dm"], 3, 0.6), "high": pad(["Dm", "Bb", "Gm", "Dm"], 4, 0.4),
                                                               "horn": pad(["Dm", "Bb", "Gm", "Dm"], 2, 0.5)}),
        "b": dict(chords=ULG_CH, drums=beat, parts={"choir": dmel(ULG, T, M), "horn": dmel(ULG, T, M) + octaves(dmel(ULG, T, M)), "cello": dmel(ULG, "D2", M, 0.9),
                                                    "high": pad(ULG_CH, 4, 0.35), "quake": hold_roots(ULG_CH, 2, 16, 0.7)}),
    }
    chords, p, drums = arrange("roar a heart b".split(), sections)
    return Track("ulgrim_5", 64, len(chords), _ulg_channels(p, chords, [(b * STEPS + k, 8, midi_freq(38), 0.7) for b in range(len(chords)) for k in (0, 8) if b >= 1]), drum_bars(drums), 0.65, rt60=4.2, wet=0.5, drum_send=0.3, drum_low=0.2)



def boss_skrabba_track():
    """Skrabba, the goblin god of the hoard: greed made huge. D phrygian, 76
    bpm, 2:31. A grotesque pomp: a great organ, horns in octaves, a belly
    drum, coins clinking (anvil), the choir; the Scrapmoor's goblin whistle
    comes back as her court's mockery."""
    T, M = "D3", "phrygian"
    th = ["1:4 b2:4 1:4 5,:4", "b6,:8 5,:8", "1:3 b2:1 b3:4 4:4 b3:4", "b2:16",
          "1:4 b2:4 b3:4 5:4", "b6:8 5:8", "4:3 b3:1 b2:4 1:4 b7,:4", "1:16"]
    tc = ["Dm", "Bb", "Dm", "Eb", "Dm", "Bb", "Gm", "Dm"]
    whistle = ["5:3 b6:1 5:4 b2':4 1':4", "b7:2 b6:2 5:8 -:4", "4:3 5:1 b6:4 5:2 4:2 b3:4", "b2:4 1:8 -:4"] * 2
    belly = ["d.....a.d.a.....", "d.....a.d.a...aa"]
    horn = dmel(th, T, M)
    sections = {
        "in": dict(chords=["Dm"] * 4, drums=belly, parts={"organ": pad(["Dm"] * 4, 3, 0.4)}),
        "a": dict(chords=tc, drums=belly, parts={"horn": horn + octaves(horn), "organ": pad(tc, 3, 0.4)}),
        "b": dict(chords=tc, drums=belly, parts={"choir": dmel(th, T, M), "whistle": dmel(whistle, "D4", M, 0.8), "organ": pad(tc, 3, 0.35)}),
        "br": dict(chords=["Dm", "Eb"] * 4, drums=["a.....a.....a.a.", "........a......."], parts={"hold": pad(["Dm", "Eb"] * 4, 3, 0.45)}),
        "c": dict(chords=tc, drums=["d.a.K.a.d.a.K.aa", "d.a.K.a.d.a.KdKd"],
                  parts={"horn": horn + octaves(horn), "choir": dmel(th, T, M), "high": pad(tc, 4, 0.3), "organ": pad(tc, 3, 0.45), "cello": dmel(th, "D2", M, 0.7)}),
        "out": dict(chords=["Dm"] * 4, drums=belly, parts={"organ": pad(["Dm"] * 4, 3, 0.4)}),
    }
    chords, p, drums = arrange("in a b br c a out".split(), sections)
    ch = _god_channels(p, chords, "Dm")
    ch += [Channel(p["organ"], s32.organ, 0.30, -0.1, 0.55, chorus=True),
           Channel(p["whistle"], s32.low_whistle, 0.36, 0.3, 0.50, echo=(0.39, 0.25)),
           Channel(p["hold"], s32.dark_choir, 0.38, 0.0, 0.65, chorus=True)]
    return Track("boss_skrabba", 76, len(chords), ch, drum_bars(drums), 0.6, rt60=3.6, wet=0.48, drum_send=0.25, drum_low=0.2)


# --- The dungeon bosses (2026-11-07): a theme each, by the boss's nature.
# The track is boss_<unit id>; dungeon.gd and survivors.gd play it when the
# boss wakes (SoundPlayer.boss_track), the shared boss track otherwise.

def color(events, voice, gain, pan=0.0, send=0.35, sections=("a", "b"), chorus=False, echo=None):
    """A boss theme's own color: events of one 8-bar section, laid in the
    sections named."""
    return dict(events=events, voice=voice, gain=gain, pan=pan, send=send, sections=sections, chorus=chorus, echo=echo)


def theme(name, bpm, key, mode, mel, chords, lead, drums, colors=(), plan=("in", "a", "b", "a"),
          drone=True, rt60=2.6, wet=0.4, drum_gain=0.55):
    """A boss theme from its melody (8 bars in degrees of `mode` on `key`), a
    lead (voice, gain), drum bars per section and its colors: 'in' (4 bars,
    the colors alone), 'a' (the lead sings), 'b' (cellos take the melody an
    octave down, the lead echoes it, the choir comes in)."""
    voice, gain = lead
    low = key[:-1] + str(int(key[-1]) - 1)
    sections = {}
    for sec in ("in", "a", "b"):
        n = 4 if sec == "in" else 8
        ch = [chords[0]] * 4 if sec == "in" else chords
        parts = {}
        if sec == "a":
            parts["lead"] = dmel(mel, key, mode)
        if sec == "b":
            parts["lead"] = scale_events(dmel(mel, key, mode), 0.5)
            parts["cello"] = dmel(mel, low, mode, 0.9)
            parts["choir"] = pad(chords, 3, 0.4)
        for i, c in enumerate(colors):
            if sec in c["sections"]:
                parts["c%d" % i] = only(c["events"], 0, n)
        sections[sec] = dict(chords=ch, drums=drums.get(sec, drums.get("a", ["." * STEPS])), parts=parts)
    allc, p, dr = arrange(list(plan), sections)
    channels = [
        Channel(p.get("lead", []), voice, gain, 0.05, 0.40),
        Channel(p.get("cello", []), s32.cello, 0.42, -0.25, 0.32),
        Channel(p.get("choir", []), s32.dark_choir, 0.34, 0.0, 0.55, chorus=True),
    ]
    for i, c in enumerate(colors):
        channels.append(Channel(p.get("c%d" % i, []), c["voice"], c["gain"], c["pan"], c["send"], chorus=c["chorus"], echo=c["echo"]))
    if drone:
        channels.append(Channel(hold_roots([chords[0]] * len(allc), 2, None, 1.0), s32.drone, 0.22, 0.0, 0.10))
    return Track(name, bpm, len(allc), channels, drum_bars(dr), drum_gain, rt60=rt60, wet=wet, drum_send=0.2, drum_low=0.2, steps=STEPS)


def _dungeon_bosses():
    t = {}
    # Gruk Crown-of-Nails, the goblin Warlord: a brute who rules by the drum.
    ch = ["Cm", "Db", "Cm", "Ab", "Fm", "Db", "G", "Cm"]
    t["boss_goblin_warlord"] = theme("boss_goblin_warlord", 104, "C3", "phrygian",
        ["1:4 1:4 b2:4 1:4", "b3:6 b2:2 1:8", "4:4 b3:4 b2:4 b3:4", "1:16", "5:4 4:4 b3:4 4:4", "b6:8 5:8", "4:4 b3:4 b2:4 7,:4", "1:16"],
        ch, (s32.marcato, 0.50), {"in": ["K..d....K..d...."], "a": ["K..dK.d.K..dK.dd", "K..dK.d.K..dKdTT"]},
        [color(dmel(["1:2 -:2 1:2 -:2 1:4 -:4"] * 8, "C3", "phrygian", 0.7), s32.dark_choir, 0.36, 0.15, 0.45, ("b",))])
    # Zhog the Hexmaster: a hovering hex-caster with acolytes.
    ch = ["B", "C", "B", "Em", "Am", "B", "C", "B"]
    t["boss_goblin_hexmaster"] = theme("boss_goblin_hexmaster", 96, "B3", "phrygian_dom",
        ["1:3 b2:1 3:4 b2:4 1:4", "4:4 3:4 b2:8", "5:3 b6:1 5:4 4:2 3:2 b2:4", "1:16", "3:4 4:4 5:4 b6:4", "5:6 4:2 3:8", "b2:4 3:4 b2:4 1:4", "1:16"],
        ch, (s32.low_whistle, 0.42), {"a": ["d..t.td.d..t.t.m"]},
        [color(pulse(["B"] * 8, [0], 3, 16, 0.4), s32.bowed_metal, 0.24, 0.35, 0.7, ("in", "a", "b")),
         color(dmel(["1:3 -:3 1:3 b2:3 -:4"] * 8, "B2", "phrygian_dom", 0.6), s32.dark_choir, 0.34, -0.15, 0.45)])
    # Boom the Bomb King: lit fuses and the bang after.
    ch = ["Gm", "Gm", "D", "Gm", "Cm", "Gm", "D", "Gm"]
    t["boss_goblin_bomb_king"] = theme("boss_goblin_bomb_king", 120, "G2", "harmonic",
        ["1:2 1:2 5,:4 1:2 1:2 b3:4", "2:4 1:4 7,:8", "1:2 2:2 b3:4 4:2 b3:2 2:4", "1:8 -:8", "5:4 b6:4 5:4 4:4", "b3:8 2:8", "4:2 b3:2 2:4 1:4 7,:4", "1:16"],
        ch, (s32.marcato, 0.50), {"in": ["m.m.m.m.m.m.m.m."], "a": ["k.m.mmm.k.m.mmm.", "k.m.mmm.k.m.C..."]},
        [color(pulse(ch, [0, 8], 1, 4, 0.8) + stabs(ch, [4, 12], 3, 2, 0.4), s32.pizz, 0.40, -0.1, 0.25, ("in", "a", "b"))],
        plan=("in", "a", "b", "a", "b"))
    # The Bone King: a dead king's dirge; he rises twice.
    ch = ["Em", "C", "Am", "B", "Em", "Am", "C", "Em"]
    t["boss_skeleton_bone_king"] = theme("boss_skeleton_bone_king", 66, "E3", "aeolian",
        ["1:8 b3:4 5:4", "b6:8 5:4 4:4", "b3:4 4:4 5:4 4:4", "2:16", "1:8 5,:4 1:4", "4:6 b3:2 2:8", "b3:4 2:4 1:4 7,:4", "1:16"],
        ch, (s32.marcato, 0.48), {"a": ["T.......T.......", "T.......T...t.t."]},
        [color(pad(ch, 3, 0.35), s32.organ, 0.28, -0.1, 0.55, ("in", "a", "b"), chorus=True),
         color(every_bars(dmel(["1:1 b2:1 1:1 -:13"] * 8, "E3", "aeolian", 0.5), 2), s32.pizz, 0.30, 0.35, 0.3),
         color([e for e in hold_roots(ch, 2, 16, 0.7)], s32.toll, 0.20, 0.3, 0.75, ("in", "a", "b"))],
        plan=("in", "a", "b"), rt60=3.4, wet=0.48)
    # The Lich: cold sorcery, souls in orbit.
    ch = ["C#dim", "D", "Bm", "C#dim", "A", "D", "G", "C#dim"]
    t["boss_skeleton_lich"] = theme("boss_skeleton_lich", 62, "C#3", "locrian",
        ["1:8 2:8", "3:12 2:4", "4:8 5:8", "3:16", "6:8 5:8", "4:4 3:4 2:8", "3:4 2:4 1:4 7,:4", "1:16"],
        ch, (s32.dark_choir, 0.32), {"a": ["................", "........m......."]},
        [color(beat_arps(["C#dim", "D", "Bm", "G"] * 8, 4, 0.4), s32.music_box, 0.22, 0.35, 0.6, ("in", "a", "b"), echo=(0.48, 0.3)),
         color(pulse(ch, [0], 3, 16, 0.35), s32.bowed_metal, 0.22, -0.35, 0.75, ("in", "a", "b"))],
        plan=("in", "a", "b"), rt60=4.0, wet=0.52)
    # The Grave Knight: a dead knight's honour behind a shield wall.
    ch = ["Dm", "Bb", "C", "Dm", "Gm", "Dm", "A", "Dm"]
    t["boss_skeleton_grave_knight"] = theme("boss_skeleton_grave_knight", 84, "D3", "aeolian",
        ["1:6 1:2 5:8", "b6:4 5:4 4:4 b3:4", "2:6 b3:2 4:8", "5:16", "1':6 b7:2 b6:4 5:4", "4:6 5:2 b3:8", "2:4 b3:4 2:4 1:4", "1:16"],
        ch, (s32.marcato, 0.50), {"in": ["s.g.s.g.s.g.sgss"], "a": ["k.g.s.g.k.g.s.g.", "k.g.s.g.k.gss.ss"]},
        [color(pad(ch, 2, 0.35), s32.low_trem, 0.24, 0.25, 0.35)], drum_gain=0.42)
    # Throk Bloodaxe, the orc Warchief.
    ch = ["Am", "Bb", "Am", "Dm", "Am", "Gm", "Bb", "Am"]
    t["boss_orc_warchief"] = theme("boss_orc_warchief", 112, "A2", "phrygian",
        ["1:2 1:2 b2:4 1:2 1:2 b3:4", "b2:8 1:8", "4:4 b3:4 b2:4 b3:4", "1:16", "5:2 5:2 4:4 b3:4 4:4", "5:8 b6:4 5:4", "4:4 b3:4 b2:4 7,:4", "1:16"],
        ch, (s32.marcato, 0.52), {"in": ["K...d...K.K.d..."], "a": ["K...d...K.K.d.d.", "K...d...K.K.dddd"]},
        [color(hold_roots(["Am"] * 8, 2, 16, 1.0), s32.throat_sing, 0.30, 0.0, 0.2, ("in", "a", "b"))],
        plan=("in", "a", "b", "a", "b"), drone=False)
    # Grasha the Bonecaller: a shaman who wails up ghosts.
    ch = ["F#m", "G", "F#m", "Em", "D", "G", "Em", "F#m"]
    t["boss_orc_bonecaller"] = theme("boss_orc_bonecaller", 72, "F#3", "phrygian",
        ["1:8 b2:4 1:4", "b3:6 b2:2 1:8", "4:4 5:4 b6:4 5:4", "4:16", "b3:4 4:4 5:8", "b6:6 5:2 4:8", "b3:4 b2:4 1:4 b7,:4", "1:16"],
        ch, (s32.marcato, 0.46), {"a": ["d..m..d.m...d.m.", "d..m..d.m...dmm."]},
        [color(dmel(["5:16", "b6:16", "5:8 4:8", "b3:16"] * 2, "F#4", "phrygian", 0.5), s32.choir, 0.26, 0.3, 0.75, ("in", "a", "b"), chorus=True),
         color(hold_roots(["F#m"] * 8, 2, 16, 1.0), s32.throat_sing, 0.28, 0.0, 0.2, ("a", "b"))],
        plan=("in", "a", "b", "a"), rt60=3.2, wet=0.48)
    # Dukar Ironjaw, the Siege Breaker: a ram and a battle horn.
    ch = ["Dm", "Eb", "Dm", "Cm", "Gm", "Eb", "Cm", "Dm"]
    t["boss_orc_siegebreaker"] = theme("boss_orc_siegebreaker", 96, "D3", "phrygian",
        ["1:8 -:4 1:4", "b2:8 1:8", "-:8 5:4 b6:4", "5:16", "1':8 b7:4 b6:4", "5:8 4:8", "b3:4 b2:4 1:4 b2:4", "1:16"],
        ch, (s32.marcato, 0.54), {"in": ["K.......K......."], "a": ["K...a...K.a.K...", "K...a...K.a.KKKK"]},
        [color(power_stabs(ch, [0, 6, 8], 2, 2), lambda f, d, v: s32.guitar_dist(f, d, v, mute=d < 0.15), 0.14, -0.1, 0.15, ("a", "b"))])
    # Mogrash the Mountain: a troll as big and slow as a mountainside.
    ch = ["Cm", "Ab", "Fm", "Cm", "Cm", "Db", "Bb", "Cm"]
    t["boss_troll_mountain"] = theme("boss_troll_mountain", 50, "C3", "aeolian",
        ["1:16", "b3:8 2:8", "4:8 b3:8", "1:16", "5:16", "b6:8 5:8", "4:8 b2:8", "1:16"],
        ch, (s32.marcato, 0.54), {"a": ["K...............", "K.......d......."]},
        [color(pad(ch, 3, 0.4), s32.organ, 0.30, -0.1, 0.55, ("in", "a", "b"), chorus=True)],
        plan=("in", "a", "b"), rt60=4.2, wet=0.52)
    # Murkgut the Bog Troll: poison, mud, things bubbling.
    ch = ["Bbm", "B", "Bbm", "Ebm", "Bbm", "Gb", "B", "Bbm"]
    t["boss_troll_bog"] = theme("boss_troll_bog", 70, "Bb3", "phrygian",
        ["1:4 b2:2 1:2 b7,:8", "1:4 b3:4 b2:8", "4:3 b3:1 b2:4 1:8", "b7,:16", "1:4 b2:4 b3:4 4:4", "5:6 4:2 b3:8", "b2:4 1:4 b7,:4 b2:4", "1:16"],
        ch, (s32.low_whistle, 0.42), {"a": ["d.....t...d..t..", "d.....t...d.tt.."]},
        [color(dmel(["-:3 1:1 -:5 5,:1 -:6", "-:7 b2:1 -:5 1:1 -:2"] * 4, "Bb2", "phrygian", 0.6), s32.pizz, 0.34, -0.3, 0.4, ("in", "a", "b")),
         color(pulse(ch, [0, 8], 2, 7, 0.6), s32.low_trem, 0.28, 0.2, 0.3)])
    # Frostgrim the Ice Troll: a cold slab of a troll.
    ch = ["F#m", "D", "Bm", "C#", "F#m", "G", "D", "F#m"]
    t["boss_troll_frost"] = theme("boss_troll_frost", 64, "F#3", "aeolian",
        ["1:8 5,:8", "b3:12 2:4", "1:4 2:4 b3:4 4:4", "5:16", "b6:8 5:8", "4:8 b3:8", "2:4 1:4 7,:8", "1:16"],
        ch, (s32.marcato, 0.48), {"a": ["T...............", "T.......T.T....."]},
        [color(beat_arps(["F#m", "D", "Bm", "C#"] * 8, 4, 0.35), s32.music_box, 0.20, 0.35, 0.65, ("in", "a", "b"), echo=(0.47, 0.3)),
         color(pulse(ch, [0], 4, 16, 0.3), s32.bowed_metal, 0.22, -0.35, 0.75, ("in", "a", "b"))],
        plan=("in", "a", "b"), rt60=4.0, wet=0.5)
    # Azrakul the Forgelord: the demons' smith-king.
    ch = ["E", "F", "E", "Am", "Dm", "E", "F", "E"]
    t["boss_demon_forgelord"] = theme("boss_demon_forgelord", 112, "E3", "phrygian_dom",
        ["1:4 b2:4 3:4 1:4", "4:8 3:4 b2:4", "1:4 3:4 5:4 b6:4", "5:16", "b6:4 5:4 4:4 3:4", "4:6 3:2 b2:8", "3:4 b2:4 1:4 b7,:4", "1:16"],
        ch, (s32.marcato, 0.50), {"in": ["a.......a.......", "a.......a...a.a."], "a": ["K...a.d.K..ad.a.", "K...a.d.K..adaaa"]},
        [color(pad(ch, 3, 0.3), s32.organ, 0.24, -0.1, 0.5, ("in", "a", "b"))],
        plan=("in", "a", "b", "a", "b"))
    # Vexara the Ashen Witch: a scythe and violet fire, a dance of death.
    with bar_of(12):
        ch = ["Cm", "Ab", "G", "Cm", "Fm", "Cm", "G", "Cm"]
        t["boss_demon_ashwitch"] = theme("boss_demon_ashwitch", 126, "C3", "harmonic",
            ["5:6 b6:2 5:4", "b3:4 2:4 1:4", "7,:6 1:2 2:4", "1:12", "1':4 7:4 b6:4", "5:6 4:2 b3:4", "2:4 1:4 7,:4", "1:12"],
            ch, (s32.pluck_dark, 0.44), {"a": ["m.......m.m.", "m...m...m..."]},
            [color(pulse(ch, [0], 2, 4, 0.8) + stabs(ch, [4, 8], 3, 2, 0.45), s32.pizz, 0.40, -0.15, 0.3, ("in", "a", "b")),
             color(dmel(["-:12", "-:6 5':2 4':2 5':2", "-:12", "-:12"] * 2, "C3", "harmonic", 0.5), s32.low_whistle, 0.30, 0.4, 0.55, echo=(0.29, 0.25))],
            plan=("in", "a", "b", "a", "b", "a"), drone=False)
    # Malphas the Pit Warden: a burning chain and a warden's whistle.
    ch = ["Gm", "Ab", "Gm", "Db", "Gm", "Ab", "Bbm", "Gm"]
    t["boss_demon_pitwarden"] = theme("boss_demon_pitwarden", 100, "G3", "locrian",
        ["1:4 2:4 1:4 7,:4", "1:8 3:8", "2:4 3:4 4:4 3:4", "2:16", "5:4 4:4 3:4 2:4", "3:8 2:8", "1:4 2:4 7,:4 2:4", "1:16"],
        ch, (s32.marcato, 0.50), {"in": ["..ohh.oh..ohh.oh"], "a": ["K.oha.ohK.oha.oh", "K.oha.ohK.ohaaoh"]},
        [color(dmel(["-:12 1':2 1':2", "-:16", "-:16", "-:16"] * 2, "G3", "locrian", 0.6), s32.low_whistle, 0.34, 0.4, 0.5, ("in", "a", "b"))],
        plan=("in", "a", "b", "a", "b"))
    # The Elder Wyrm: the oldest thing in the Roost.
    ch = ["Bm", "G", "Em", "F#", "Bm", "D", "G", "F#"]
    t["boss_dragonkin_wyrm"] = theme("boss_dragonkin_wyrm", 72, "B2", "harmonic",
        ["1:8 5,:4 1:4", "b3:8 2:4 1:4", "b6,:8 7,:8", "1:16", "1:4 b3:4 5:8", "b6:6 5:2 4:8", "b3:4 2:4 1:4 7,:4", "1:16"],
        ch, (s32.marcato, 0.52), {"in": ["d...............", "d.......d.d....."], "a": ["d.......d...d...", "d.......d.dddddd"]},
        [color(octaves(dmel(["1:8 5,:4 1:4", "b3:8 2:4 1:4", "b6,:8 7,:8", "1:16", "1:4 b3:4 5:8", "b6:6 5:2 4:8", "b3:4 2:4 1:4 7,:4", "1:16"], "B2", "harmonic")), s32.marcato, 0.32, -0.1, 0.4),
         color(pad(ch, 4, 0.3), s32.choir, 0.24, 0.15, 0.65, ("b",), chorus=True),
         color([e for e in hold_roots(ch, 2, 16, 0.6) if (e[0] // STEPS) % 4 == 0], s32.toll, 0.22, 0.3, 0.75, ("in", "a", "b"))],
        plan=("in", "a", "b"), rt60=4.0, wet=0.5)
    # Skarn the Ember Drake: fast, hot, on the wing.
    ch = ["Dm", "Eb", "Dm", "Gm", "Cm", "Dm", "Eb", "Dm"]
    t["boss_dragonkin_ember"] = theme("boss_dragonkin_ember", 140, "D3", "phrygian",
        ["1:2 b2:2 3:4 1:2 b2:2 3:4", "4:8 3:8", "5:2 4:2 3:4 b2:4 3:4", "1:16", "5:4 b6:4 5:4 4:4", "3:4 4:4 5:8", "b6:4 5:4 3:4 b2:4", "1:16"],
        ch, (s32.marcato, 0.50), {"in": ["d.ddd.ddd.ddd.dd"], "a": ["d.ddd.ddd.ddd.dd", "d.ddd.ddK.d.TTTT"]},
        [color(dmel(["1:1 b2:1 3:1 b2:1 1:1 b2:1 3:1 4:1 5:1 4:1 3:1 b2:1 1:1 b2:1 3:1 b2:1"] * 8, "D3", "phrygian", 0.5), s32.low_trem, 0.30, 0.25, 0.25, ("in", "a", "b"))],
        plan=("in", "a", "b", "a", "b"))
    # Nyssara the Frost Wyrm: winter breathing.
    ch = ["Am", "F", "Dm", "E", "Am", "C", "Dm", "Am"]
    t["boss_dragonkin_frost"] = theme("boss_dragonkin_frost", 60, "A2", "aeolian",
        ["1:8 b3:8", "5:12 4:4", "b3:8 2:8", "7,:16", "1:4 2:4 b3:8", "4:8 5:8", "b6:4 5:4 4:4 2:4", "1:16"],
        ch, (s32.dark_choir, 0.36), {"a": ["................", "d..............."]},
        [color(pad(ch, 4, 0.3), s32.choir, 0.24, 0.2, 0.7, ("in", "a", "b"), chorus=True),
         color(beat_arps(["Am", "F", "Dm", "E"] * 8, 4, 0.32), s32.music_box, 0.18, -0.35, 0.65, ("a", "b"), echo=(0.5, 0.3)),
         color(pulse(ch, [8], 3, 16, 0.3), s32.bowed_metal, 0.20, 0.35, 0.75, ("in", "a", "b"))],
        plan=("in", "a", "b"), rt60=4.4, wet=0.55)
    return t


# --- The fight layer (Ricardo, 2026-11-07: "a bit more bass, more
# adrenaline: you got to the end of the dungeon and now it's time to fight
# this creature"; the gods "all sounding a bit flat"). Every boss and god
# theme keeps its melody and colors and gets, on top: double time when it
# was slow (the melody keeps its pace, the pulse runs twice as fast), a
# driven bass ostinato on each bar's lowest note with spiccato strings an
# octave up, a war-drum backbone, tom rolls and a riser into each section,
# and a build (the quiet bars stay quiet, the full bars hit).

## Bass ostinato bars: R accented root, r root, o octave, f fifth, . rest.
OSTINATO = {
    "drive": ["R.rrR.rrR.rrR.ro", "R.rrR.rrR.rrRoro"],
    "gallop": ["R.rrR.rrR.rrR.rr", "R.rrR.rrR.rro.o."],
    "pound": ["R.r.R.r.R.r.R.ro", "R.r.R.r.R.r.o.o."],
    "stomp": ["R..rR..rR..rR.ro", "R..rR..rR.r.o.r."],
    "six": ["R.rR.rR.rR.r", "R.rR.rR.ro.o"],
}
## The drum backbone under the theme's own drums (cycled per bar).
BACKBONE = {
    16: ["K.....t.K.T...t.", "K.....t.K.T.t.t.", "K.....t.K.T...t.", "K.....t.K.TTttuu"],
    12: ["K..t..K..T..", "K..t..K..T..", "K..t..K..T..", "K..t..TTtTuu"],
}
## Instruments that never set a bar's root (constant drones, bells, tines).
_NOT_ROOTS = ("drone", "toll", "music_box", "bowed_metal", "riser")


def _bar_roots(track):
    """Each bar's bass note: the lowest pitch sounding on its downbeat (or
    the lowest starting in it), folded into C2..C3."""
    S = track.steps
    notes = []
    for ch in track.channels:
        if getattr(ch.inst, "__name__", "") in _NOT_ROOTS or ch.extra:
            continue
        notes += [e for e in ch.events if isinstance(e[2], (int, float)) and e[2] > 20]
    roots, last = [], None
    for b in range(track.bars):
        lo, hi = b * S, (b + 1) * S
        on = [e[2] for e in notes if e[0] <= lo < e[0] + e[1]]
        if not on:
            on = [e[2] for e in notes if lo <= e[0] < hi]
        if on:
            f = min(on)
            while f >= 130.0:
                f /= 2.0
            while f < 65.0:
                f *= 2.0
            last = f
        roots.append(last)
    first = next((r for r in roots if r), 65.0)
    return [r or first for r in roots]


def _bar_energy(track):
    """How busy each bar is (pitched note starts), as a share of the
    busiest quarter of the bars."""
    S = track.steps
    count = [0] * track.bars
    for ch in track.channels:
        if ch.extra:
            continue
        for e in ch.events:
            b = int(e[0]) // S
            if 0 <= b < track.bars:
                count[b] += 1
    ref = sorted(count)[max(0, (3 * track.bars) // 4 - 1)] or 1
    return [c / ref for c in count]


def fight(track, style="drive", double=None, bass=0.32):
    """The fight layer above, laid on `track` (changed in place)."""
    t = track
    if double is None:
        double = t.steps == 16 and t.bpm < 90
    if double:
        for ch in t.channels:
            ch.events = [(e[0] * 2, e[1] * 2) + tuple(e[2:]) for e in ch.events]
        t.drums = [(e[0] * 2,) + tuple(e[1:]) for e in t.drums]
        t.bpm *= 2
        t.bars *= 2
    S = t.steps
    if S == 12:
        style = "six"
    elif t.bpm >= 140 and style in ("drive", "gallop"):
        style = "pound"
    roots = _bar_roots(t)
    energy = _bar_energy(t)
    low = [e < 0.3 for e in energy]
    pat = OSTINATO[style]
    back = BACKBONE[S]
    vel = {"R": 1.0, "r": 0.68, "o": 0.8, "f": 0.75}
    mult = {"R": 1.0, "r": 1.0, "o": 2.0, "f": 1.5}
    osti, drums, rise = [], [], []
    for b in range(t.bars):
        for i, c in enumerate(pat[b % 2]):
            if c == "R" or (c != "." and not low[b]):
                osti.append((b * S + i, 1, roots[b] * mult[c], vel[c] * (0.5 if low[b] else 1.0)))
        bar = back[b % 4]
        if low[b]:
            bar = "d" + "." * (S - 1)
        nxt_full = b + 1 < t.bars and not low[b + 1] and (low[b] or (b + 1) % 8 == 0)
        if nxt_full:
            bar = back[3]
            rise.append((b * S, S, roots[b] * 4, 0.7))
        if b % 8 == 0 and not low[b]:
            bar = "C" + bar[1:]
        for i, c in enumerate(bar):
            if c != ".":
                drums.append((b * S + i, 1, c, 0.85 if c in "tTu" else 1.0))
    flat = []
    for at, ln, k, v in drums:
        if k == "C":
            flat += [(at, 1, "c", 0.9), (at, 1, "K", 1.0)]
        else:
            flat.append((at, ln, k, v))
    t.drums = t.drums + flat
    t.channels += [
        Channel(osti, s32.war_bass, bass, 0.0, 0.08),
        Channel(octave_up(osti), s32.spiccato, bass * 0.42, -0.2, 0.25),
        Channel(rise, s32.riser, 0.30, 0.2, 0.5),
    ]
    t.low_cut = 0.45
    t.drum_gain = max(t.drum_gain, 0.55)
    return t


def boss_skaldrake_track():
    """Skaldrake, the storm hunter: patient, then all at once. G aeolian, 66
    bpm. A wide drone and thunder-drum rolls far off; a high bowed metal
    glide circles (the shadow); a held silence as the shadow locks; a heavy
    hit on the landing, low strings stabbing the crash."""
    T, M = "G3", "aeolian"
    circle = dmel(["-:16", "5:8 4:4 b3:4", "-:16", "b7:8 5:4 4:4", "-:8 4:4 5:4", "b7:16", "-:16", "5:16"], "G4", M, 0.8)
    crash = dmel(["1:4 1:4 b3:4 1:4", "b6,:8 5,:8", "1:4 1:4 b3:4 4:4", "b7,:4 5,:4 1:8"], T, M)
    roll = ["t.t.t.tuT.......", "........tutuTTTT"]
    sections = {
        "in": dict(chords=["Gm"] * 4, drums=["T...............", "................", "........t.t.tuTT", "................"], parts={}),
        "a": dict(chords=["Gm", "Eb", "Gm", "F"] * 2, drums=roll, parts={"metal": circle, "choir": pad(["Gm", "Eb", "Gm", "F"] * 2, 3, 0.3)}),
        "lock": dict(chords=["Gm"], parts={}),
        "b": dict(chords=["Gm", "Eb", "Cm", "D"] * 2, drums=["K...T...K..tT...", "K...T...KuKuTTTT"], parts={"horn": crash * 2, "choir": pad(["Gm", "Eb", "Cm", "D"] * 2, 3, 0.45), "metal": scale_events(circle, 0.6)}),
    }
    chords, p, drums = arrange("in a lock b lock a b".split(), sections)
    return Track("boss_skaldrake", 66, len(chords), [
        Channel(p["horn"], s32.marcato, 0.50, 0.05, 0.40),
        Channel(p["metal"], s32.bowed_metal, 0.30, 0.35, 0.75),
        Channel(p["choir"], s32.dark_choir, 0.36, -0.1, 0.55, chorus=True),
        Channel([e for e in hold_roots(["Gm"] * len(chords), 2, 16, 1.0) if (e[0] // STEPS) not in (12, 21)], s32.drone, 0.24, 0.0, 0.10),
    ], drum_bars(drums), 0.5, rt60=3.4, wet=0.48, drum_send=0.25, drum_low=0.2)


def boss_emberquill_track():
    """Emberquill, the hearth-mother who burns everything she loves: slow and
    smouldering. C aeolian, 58 bpm. Breathing bass, a warm choir whose chord
    sours (Cm to Db), embers popping on dark plucks; a second, higher choir
    joins the second time round."""
    T, M = "C3", "aeolian"
    warm = dmel(["1:8 b3:8", "5:8 b6:8", "b6:8 5:4 b3:4", "1:16"], T, M, 0.9)
    sour = dmel(["b2:8 1:8", "b6,:8 b2:8", "b2:4 1:4 b7,:8", "1:16"], T, M, 0.8)
    breath = [(b * STEPS + h, 10, midi_freq(36), 0.5 + 0.2 * (h == 0)) for b in range(24) for h in (0, 8)]
    ch = ["Cm", "Ab", "Fm", "Cm"]
    sour_ch = ["Db", "Ab", "Db", "Cm"]
    embers = stabs(ch * 2, [3, 7, 10, 14], 4, 1, 0.35)
    sections = {
        "in": dict(chords=["Cm"] * 4, drums=["d...............", "................"], parts={}),
        "a": dict(chords=ch * 2, drums=["d.......d.......", "d.......d...m.m."], parts={"choir": warm * 2, "ember": embers}),
        "sour": dict(chords=sour_ch * 2, drums=["d.......d.....d.", "d...d...d.d.d.d."], parts={"choir": sour * 2, "ember": embers, "high": pad(sour_ch * 2, 4, 0.35)}),
        "b": dict(chords=ch * 2, drums=["d...d...d...d...", "d...d...d.m.d.m."], parts={"choir": warm * 2, "ember": embers, "high": pad(ch * 2, 4, 0.4), "horn": octaves(warm * 2)}),
    }
    chords, p, drums = arrange("in a sour a sour b".split(), sections)
    return Track("boss_emberquill", 58, len(chords), [
        Channel(p["choir"], s32.dark_choir, 0.21, -0.1, 0.55, chorus=True),
        Channel(p["high"], s32.choir, 0.26, 0.15, 0.65, chorus=True),
        Channel(p["horn"], s32.cello, 0.46, -0.2, 0.40),
        Channel(p["ember"], s32.pluck_dark, 0.34, 0.25, 0.40),
        Channel(breath[:len(chords) * 2], s32.low_trem, 0.30, 0.0, 0.30),
        Channel(hold_roots(["Cm"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
    ], drum_bars(drums), 0.45, rt60=3.2, wet=0.46, drum_send=0.22, drum_low=0.2)


def boss_ossuun_track():
    """Wyrm-Priest Ossuun, an old priest tending a clutch: soft, ritual,
    wrong. E phrygian, 72 bpm. A low chant, bone rattles and egg-shell
    clicks, a slow pipe; the drum heartbeat quickens each section, as the
    eggs near hatching."""
    T, M = "E3", "phrygian"
    chant = dmel(["1:8 b2:4 1:4", "1:4 1:4 b3:4 b2:4", "4:8 b3:4 b2:4", "1:16"], "E2", M, 0.9)
    pipe = dmel(["-:8 5:4 b6:4", "5:8 4:4 b3:4", "-:8 b3:4 4:4", "b2:16"], "E4", M, 0.7)
    cl = ["Em", "F", "Em", "Dm"]
    beat1 = ["k.......k.......", "k.......k.m....."]
    beat2 = ["k...k...k...k...", "k...k...k...kmm."]
    beat3 = ["k.k.k.k.k.k.k.k.", "k.k.kmk.k.k.kmkm"]
    sections = {
        "in": dict(chords=["Em"] * 4, drums=["m.......m.......", "................"], parts={}),
        "a": dict(chords=cl * 2, drums=beat1, parts={"chant": chant * 2, "pipe": pipe * 2}),
        "b": dict(chords=cl * 2, drums=beat2, parts={"chant": chant * 2, "pipe": pipe * 2, "choir": pad(cl * 2, 3, 0.35)}),
        "c": dict(chords=cl * 2, drums=beat3, parts={"chant": chant * 2, "pipe": scale_events(pipe * 2, 1.0), "choir": pad(cl * 2, 3, 0.45), "horn": octaves(chant * 2)}),
    }
    chords, p, drums = arrange("in a b c".split(), sections)
    return Track("boss_ossuun", 72, len(chords), [
        Channel(p["chant"], s32.throat_sing, 0.40, 0.0, 0.40),
        Channel(p["pipe"], s32.low_whistle, 0.30, 0.2, 0.50),
        Channel(p["choir"], s32.dark_choir, 0.36, -0.1, 0.55, chorus=True),
        Channel(p["horn"], s32.cello, 0.38, -0.25, 0.35),
        Channel(hold_roots(["Em"] * len(chords), 2, 16, 1.0), s32.drone, 0.22, 0.0, 0.10),
    ], drum_bars(drums), 0.4, rt60=3.0, wet=0.42, drum_send=0.22, drum_low=0.2)


def boss_vael_track():
    """Glacial Vael, a drake frozen into a mountain: vast, slow, cold,
    listening. F# aeolian, 44 bpm. Glass harmonics, a very low swell, a held
    choir note, almost no melody; a crack of percussion where the ice breaks."""
    T, M = "F#3", "aeolian"
    glass = dmel(["-:16", "5:16", "-:16", "b3:8 2:8", "-:16", "b7:16", "-:16", "1:16"], "F#5", M, 0.5)
    held = ["F#m", "F#m", "D", "F#m", "A", "F#m", "E", "F#m"]
    sections = {
        "in": dict(chords=["F#m"] * 4, drums=["................", "................", "................", "........a......."], parts={}),
        "a": dict(chords=held, drums=["................", "................", "................", "................", "........a.......", "................", "................", "............a..."], parts={"glass": glass, "choir": pad(held, 3, 0.35)}),
        "b": dict(chords=held, drums=["................", "......a.........", "................", "........a.a.....", "................", "..a.............", "................", "....a.....a.d..."], parts={"glass": glass, "choir": pad(held, 3, 0.45), "high": pad(held, 4, 0.25), "cello": dmel(["1:16", "5,:16", "b6,:16", "1:16"] * 2, "F#2", M, 0.7)}),
    }
    chords, p, drums = arrange("in a b a".split(), sections)
    return Track("boss_vael", 44, len(chords), [
        Channel(p["glass"], s32.music_box, 0.30, 0.3, 0.75),
        Channel(p["choir"], s32.dark_choir, 0.36, -0.1, 0.60, chorus=True),
        Channel(p["high"], s32.choir, 0.22, 0.15, 0.70, chorus=True),
        Channel(p["cello"], s32.cello, 0.43, -0.25, 0.40),
        Channel(hold_roots(["F#m"] * len(chords), 1, 16, 1.0), s32.drone, 0.26, 0.0, 0.10),
        Channel(hold_roots(["F#m"] * len(chords), 2, 32, 0.8), s32.low_trem, 0.22, 0.0, 0.30),
    ], drum_bars(drums), 0.4, rt60=4.4, wet=0.55, drum_send=0.30, drum_low=0.2)


SKY = ["1:6 5:2 4:4 b3:4", "2:8 1:4 b7,:4", "1:6 b7,:2 5,:4 1:4", "5,:16"]
SKY_CHORDS = ["Am", "G", "Am", "Em"]


def _sky_channels(p, chords, **gains):
    """Aurelion's parts: the god channels and the one bright color, a golden bell."""
    ch = _god_channels(p, chords, "Am", **gains)
    ch.append(Channel(p.get("bell", []), s32.handpan, 0.30, 0.2, 0.60))
    ch.append(Channel(p.get("organ", []), s32.organ, 0.28, -0.1, 0.55))
    ch.append(Channel(p.get("ostinato", []), s32.pizz, 0.40, -0.2, 0.25))
    return ch


def _sky_bells(chords, vel=0.6):
    return stabs(chords, [0], 3, 8, vel)


def boss_aurelion_1_track():
    """Aurelion I, the dive: wide and airy, the choir far off, a golden bell
    far above. A dorian, 58 bpm."""
    T, M = "A3", "dorian"
    mel = dmel(SKY * 2, T, M, 0.8)
    sections = {
        "in": dict(chords=["Am"] * 4, drums=["d...............", "................"], parts={"bell": _sky_bells(["Am"] * 4)}),
        "a": dict(chords=SKY_CHORDS * 2, drums=["d.......d.......", "d.......d.....d."], parts={"horn": mel, "choir": pad(SKY_CHORDS * 2, 3, 0.35), "bell": _sky_bells(SKY_CHORDS * 2), "high": pad(SKY_CHORDS * 2, 4, 0.3)}),
        "b": dict(chords=SKY_CHORDS * 2, drums=["d...d...d...d...", "d...d...d...d.dd"], parts={"horn": mel + octaves(mel), "choir": pad(SKY_CHORDS * 2, 3, 0.45), "bell": _sky_bells(SKY_CHORDS * 2), "high": pad(SKY_CHORDS * 2, 4, 0.35)}),
    }
    chords, p, drums = arrange("in a b a".split(), sections)
    return Track("boss_aurelion_1", 58, len(chords), _sky_channels(p, chords), drum_bars(drums), 0.6, rt60=4.0, wet=0.50, drum_send=0.28, drum_low=0.2)


def boss_aurelion_2_track():
    """Aurelion II, the storm: thunder percussion, rods ringing as metal. A
    dorian, 96 bpm."""
    T, M = "A3", "dorian"
    mel = dmel(SKY * 2, T, M)
    thunder = ["T...t.t.K...tuTT", "K.t.T...t.tuTTTT", "T...t.t.K...tuTT", "K.TtT.t.KuKuTTTT"]
    rods = stabs(SKY_CHORDS * 2, [2, 6, 10, 14], 5, 1, 0.4)
    sections = {
        "in": dict(chords=["Am"] * 4, drums=thunder, parts={}),
        "a": dict(chords=SKY_CHORDS * 2, drums=thunder, parts={"horn": mel + octaves(mel), "choir": pad(SKY_CHORDS * 2, 3, 0.4), "bell": rods}),
        "b": dict(chords=SKY_CHORDS * 2, drums=thunder, parts={"horn": mel + octaves(mel), "choir": pad(SKY_CHORDS * 2, 3, 0.5), "high": pad(SKY_CHORDS * 2, 4, 0.3), "bell": rods, "organ": pad(SKY_CHORDS * 2, 2, 0.4)}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    return Track("boss_aurelion_2", 96, len(chords), _sky_channels(p, chords), drum_bars(drums), 0.65, rt60=3.0, wet=0.42, drum_send=0.25, drum_low=0.2)


def boss_aurelion_3_track():
    """Aurelion III, the wing: a rushing wind bed under a driving ostinato.
    A dorian, 120 bpm."""
    T, M = "A3", "dorian"
    mel = dmel(SKY * 2, T, M)
    osti = pulse(SKY_CHORDS * 2, [0, 2, 4, 6, 8, 10, 12, 14], 3, 1, 0.6)
    drive = ["K.s.K.s.K.s.K.s.", "K.s.K.s.K.sgKsss", "K.s.K.s.K.s.K.s.", "KsKsKsKsKdKdKKKK"]
    sections = {
        "in": dict(chords=["Am"] * 4, drums=drive, parts={"ostinato": osti[:len(osti) // 2]}),
        "a": dict(chords=SKY_CHORDS * 2, drums=drive, parts={"ostinato": osti, "horn": mel, "choir": pad(SKY_CHORDS * 2, 3, 0.35)}),
        "b": dict(chords=SKY_CHORDS * 2, drums=drive, parts={"ostinato": osti, "horn": mel + octaves(mel), "choir": pad(SKY_CHORDS * 2, 3, 0.45), "high": pad(SKY_CHORDS * 2, 4, 0.3), "bell": _sky_bells(SKY_CHORDS * 2)}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    return Track("boss_aurelion_3", 120, len(chords), _sky_channels(p, chords), drum_bars(drums), 0.6, rt60=2.6, wet=0.38, drum_send=0.22, drum_low=0.2)


def boss_aurelion_4_track():
    """Aurelion IV, brood and beam: a rising, pulsing sunbeam line over
    snapping rhythms. A dorian, 100 bpm."""
    T, M = "A3", "dorian"
    mel = dmel(SKY * 2, T, M)
    beam = beat_arps(SKY_CHORDS * 2, 4, 0.45, 4)
    snap = ["k.s.k.s.k.s.k.sg", "k.s.k.sgk.s.ksgs", "k.s.k.s.k.s.k.sg", "ksgsksgsKdKdKsKs"]
    sections = {
        "in": dict(chords=["Am"] * 4, drums=snap, parts={}),
        "a": dict(chords=SKY_CHORDS * 2, drums=snap, parts={"cello": dmel(SKY * 2, "A2", M, 0.8), "choir": pad(SKY_CHORDS * 2, 3, 0.35)}),
        "b": dict(chords=SKY_CHORDS * 2, drums=snap, parts={"cello": dmel(SKY * 2, "A2", M, 0.8), "horn": mel + octaves(mel), "ostinato": beam, "choir": pad(SKY_CHORDS * 2, 3, 0.45), "bell": _sky_bells(SKY_CHORDS * 2)}),
    }
    chords, p, drums = arrange("in a b a b".split(), sections)
    return Track("boss_aurelion_4", 100, len(chords), _sky_channels(p, chords), drum_bars(drums), 0.6, rt60=2.8, wet=0.40, drum_send=0.22, drum_low=0.2)


def boss_aurelion_5_track():
    """Aurelion V, the last sky: everything, then it strips to choir and
    bell when he lands, and returns when he rises. A dorian, 72 bpm."""
    T, M = "A3", "dorian"
    mel = dmel(SKY * 2, T, M)
    full = dict(chords=SKY_CHORDS * 2, drums=["C...K...K...K...", "K...K...K.d.KdKK", "K...K...K...K...", "KdKdKKKKCcCcCCCC"],
                parts={"horn": mel + octaves(mel), "choir": pad(SKY_CHORDS * 2, 3, 0.5), "high": pad(SKY_CHORDS * 2, 4, 0.35), "bell": _sky_bells(SKY_CHORDS * 2, 0.7), "organ": pad(SKY_CHORDS * 2, 2, 0.45), "cello": dmel(SKY * 2, "A2", M, 0.8)})
    sections = {
        "in": dict(chords=["Am"] * 4, drums=["C...............", "................"], parts={"organ": pad(["Am"] * 4, 2, 0.4)}),
        "all": full,
        "land": dict(chords=SKY_CHORDS, parts={"choir": dmel(SKY, T, M, 0.9), "bell": _sky_bells(SKY_CHORDS, 0.8)}),
    }
    chords, p, drums = arrange("in all land all land all".split(), sections)
    return Track("boss_aurelion_5", 72, len(chords), _sky_channels(p, chords), drum_bars(drums), 0.65, rt60=4.0, wet=0.5, drum_send=0.3, drum_low=0.2)


def boss_aurelion_track():
    """The Sky Roost before the fight: the god asleep in the sun. A dorian, 52
    bpm: a drone, a far choir, one bell."""
    T, M = "A3", "dorian"
    sections = {
        "a": dict(chords=SKY_CHORDS * 2, drums=["d...............", "........d......."], parts={"choir": dmel(SKY * 2, T, M, 0.7), "bell": _sky_bells(SKY_CHORDS * 2, 0.5), "high": pad(SKY_CHORDS * 2, 4, 0.25)}),
        "b": dict(chords=SKY_CHORDS * 2, drums=["d.......d.......", "d...............", "d.......d.......", "........d......."], parts={"choir": pad(SKY_CHORDS * 2, 3, 0.4), "bell": _sky_bells(SKY_CHORDS * 2, 0.5), "organ": pad(SKY_CHORDS * 2, 2, 0.3)}),
    }
    chords, p, drums = arrange("a b a b".split(), sections)
    return Track("boss_aurelion", 52, len(chords), _sky_channels(p, chords, choir=0.27, high=0.32, drone=0.20), drum_bars(drums), 0.5, rt60=4.4, wet=0.55, drum_send=0.3, drum_low=0.2)


## Each boss's and god's ostinato style (drive by default).
FIGHT_STYLE = {
    "boss_knell": "stomp", "boss_brakka": "stomp", "boss_gutrot": "stomp", "boss_troll_mountain": "stomp",
    "boss_skeleton_bone_king": "stomp", "ember_magistrate": "stomp", "gorthak_1": "stomp", "gorthak_3": "stomp",
    "boss_snaggle": "gallop", "boss_dragonkin_ember": "gallop", "gorthak_4": "gallop", "boss_orc_warchief": "gallop",
    "boss_hakka": "gallop", "boss_skeleton_grave_knight": "gallop", "boss_morwen": "pound", "ember_zulvahar": "pound",
    "boss_skrabba": "pound", "gorthak_5": "pound", "boss_dragonkin_wyrm": "pound",
    "boss_mossback": "stomp", "boss_boulderchin": "stomp", "boss_greasetooth": "gallop", "boss_stalagmaw": "gallop",
    "ulgrim_1": "stomp", "ulgrim_2": "stomp", "ulgrim_3": "stomp", "ulgrim_4": "drive", "ulgrim_5": "pound",
    "boss_skaldrake": "pound", "boss_emberquill": "stomp", "boss_ossuun": "gallop", "boss_vael": "stomp",
    "boss_aurelion_2": "pound", "boss_aurelion_3": "gallop", "boss_aurelion_4": "drive", "boss_aurelion_5": "pound",
}


## The gods' movements: their bass sits higher in the mix.
GODS = ("boss_morwen", "ember_zulvahar", "boss_skrabba", "gorthak_1", "gorthak_2", "gorthak_3", "gorthak_4", "gorthak_5",
        "ulgrim_1", "ulgrim_2", "ulgrim_3", "ulgrim_4", "ulgrim_5",
        "boss_aurelion", "boss_aurelion_1", "boss_aurelion_2", "boss_aurelion_3", "boss_aurelion_4", "boss_aurelion_5")


def _fights(tracks):
    for name, t in tracks.items():
        if name == "boss" or name.startswith(("boss_", "ember_", "gorthak_", "ulgrim_")) and name != "ember_forge":
            god = name in GODS
            fight(t, FIGHT_STYLE.get(name, "drive"), bass=0.42 if god else 0.32)
    return tracks


def _build():
    s.SR = MUSIC_SR
    return {
        "title": title_track(), "courtyard": courtyard_track(), "hall": hall_track(), "battle": battle_track(), "siege": siege_track(),
        "training": training_track(), "arena": arena_track(), "boss": boss_track(),
        "crypt": crypt_track(), "graveyard": graveyard_track(), "warcamp": warcamp_track(),
        "scrapmoor": scrapmoor_track(), "troll_caverns": troll_track(), "ember_forge": ember_track(), "dragons_roost": dragons_track(),
        "boss_choir": boss_choir_track(), "boss_knell": boss_knell_track(), "boss_marrow": boss_marrow_track(),
        "boss_cartographer": boss_cartographer_track(), "ember_cinderwick": ember_cinderwick_track(),
        "ember_brimstone": ember_brimstone_track(), "ember_magistrate": ember_magistrate_track(), "ember_axel": ember_axel_track(),
        "boss_brakka": boss_brakka_track(), "boss_urzha": boss_urzha_track(), "boss_gorrek": boss_gorrek_track(),
        "boss_hakka": boss_hakka_track(), "boss_snaggle": boss_snaggle_track(), "boss_fenwick": boss_fenwick_track(),
        "boss_gutrot": boss_gutrot_track(), "boss_mazka": boss_mazka_track(),
        "boss_morwen": boss_morwen_track(), "ember_zulvahar": ember_zulvahar_track(), "boss_skrabba": boss_skrabba_track(),
        "gorthak_1": gorthak_1_track(), "gorthak_2": gorthak_2_track(), "gorthak_3": gorthak_3_track(),
        "gorthak_4": gorthak_4_track(), "gorthak_5": gorthak_5_track(),
        "boss_mossback": boss_mossback_track(), "boss_boulderchin": boss_boulderchin_track(), "boss_greasetooth": boss_greasetooth_track(),
        "boss_stalagmaw": boss_stalagmaw_track(), "ulgrim_1": ulgrim_1_track(), "ulgrim_2": ulgrim_2_track(), "ulgrim_3": ulgrim_3_track(),
        "ulgrim_4": ulgrim_4_track(), "ulgrim_5": ulgrim_5_track(),
        "boss_skaldrake": boss_skaldrake_track(), "boss_emberquill": boss_emberquill_track(), "boss_ossuun": boss_ossuun_track(),
        "boss_vael": boss_vael_track(), "boss_aurelion": boss_aurelion_track(), "boss_aurelion_1": boss_aurelion_1_track(),
        "boss_aurelion_2": boss_aurelion_2_track(), "boss_aurelion_3": boss_aurelion_3_track(), "boss_aurelion_4": boss_aurelion_4_track(),
        "boss_aurelion_5": boss_aurelion_5_track(),
        **_dungeon_bosses(),
    }


# --- A signature instrument and an air for every land (2026-11-10) -----------
# The pipeline review found 53 of the 74 tracks led by the same marcato
# strings. Now the marcato and the cello are the Kingdom's voice, and each of
# the six lands has an instrument nobody else plays (voices in synth32): in a
# land's area track, its dungeon's and every one of its bosses' and its god's,
# the part the marcato played is the land's instrument (a track with no
# marcato gives it the cello's part; a track with neither keeps its own
# colors). A land also has its own air: where its hall's echo rolls off
# (HALLS), so a cave is dark and close and a mountain thin and far. The web
# build cannot add reverb at run time, so this is baked into the tracks.

SIGNATURE = {
    "goblin": s32.gurdy,          # a wheel fiddle of scrap: rasping, nasal, snarling
    "skeleton": s32.grave_glass,  # a glass harmonica: a cold tone swelling out of nothing, beating
    "orc": s32.horse_fiddle,      # a horse-head fiddle: coarse, sliding, wide vibrato
    "troll": s32.stone_voice,     # one huge closed-mouth bass with a growl under it
    "demon": s32.ash_reed,        # a hollow double reed bent up from below
    "dragonkin": s32.wyrm_zither,  # a long zither whose notes bend after the pluck
}
## Reverb damping per land (Hz): the lower, the darker and closer the echo.
HALLS = {"goblin": 3600, "skeleton": 5200, "orc": 4200, "troll": 2400, "demon": 3200, "dragonkin": 6500}
## Which land a track belongs to, by the start of its name (the first match wins).
LAND_TRACKS = (
    ("goblin", ("scrapmoor", "crypt", "boss_snaggle", "boss_fenwick", "boss_gutrot", "boss_mazka", "boss_skrabba", "boss_goblin_")),
    ("skeleton", ("graveyard", "boss_choir", "boss_knell", "boss_marrow", "boss_cartographer", "boss_morwen", "boss_skeleton_")),
    ("orc", ("warcamp", "boss_brakka", "boss_urzha", "boss_gorrek", "boss_hakka", "gorthak_", "boss_orc_")),
    ("troll", ("troll_caverns", "boss_mossback", "boss_boulderchin", "boss_greasetooth", "boss_stalagmaw", "ulgrim_", "boss_troll_")),
    ("demon", ("ember_", "boss_demon_")),
    ("dragonkin", ("dragons_roost", "boss_skaldrake", "boss_emberquill", "boss_ossuun", "boss_vael", "boss_aurelion", "boss_dragonkin_")),
)


def land_of(name):
    """The land a track belongs to ('' for the Kingdom's own: title, courtyard, battle, training, arena, boss)."""
    for land, starts in LAND_TRACKS:
        if any(name == s_ or (s_.endswith("_") and name.startswith(s_)) or name.startswith(s_ + "_") for s_ in starts):
            return land
    return ""


def sign(track):
    """Gives a land's track its signature instrument and its air (see above)."""
    land = land_of(track.name)
    if not land:
        return track
    voice = SIGNATURE[land]
    for old in (s32.marcato, s32.cello):
        mine = [ch for ch in track.channels if ch.inst is old and ch.events]
        if any(ch.inst is voice and ch.events for ch in track.channels):
            break
        if mine:
            for ch in mine:
                ch.inst = voice
            break
    track.damp = HALLS[land]
    return track


def _signed(tracks):
    return {name: sign(t) for name, t in tracks.items()}


# --- One family theme, the gods' themes in pieces, the stings (2026-11-11) -----
# Ricardo: "How could I make this fire. Like super memorable." Six ideas, all
# hung on one tune. The family's theme is the cradle song Ricardo picked on
# 2026-11-11 (the second of the second batch; the title's own tune and two
# others were rejected first): a CALL that rocks up the chord in three and
# three and two and comes to rest on the third, and an ANSWER that climbs to
# the octave and walks home to the
# tonic. It is written in plain scale degrees, so every land's own mode bends
# it (the goblins' and orcs' phrygian flattens nothing here but colors the
# answer's second; the demons' phrygian dominant makes the third major; the
# dragonkin's dorian raises the sixth), every land plays it in its own rhythm
# (BEND) on its own instrument, and **no land ever plays the answer**: the
# whole tune is heard only at home (the courtyard, the Helper's lullaby; not yet the title)
# and when a god falls (fall_god_<land>: the land's voice asks, the Kingdom's
# strings answer).
## How each land bends the call (its rhythm and reach; the notes are the call's).
BEND = {
    "goblin": ["1:2 -:1 3:3 5:2 6:2 -:1 5:3 3:2", "4:3 3:2 -:1 2:2 3:6 -:2"],   # limping, snatched
    "skeleton": ["1:6 3:6 5:4", "6:6 5:6 3:4", "4:6 3:6 2:4", "3:16"],           # half speed, every note left to ring
    "orc": ["1:2 1:1 3:3 5:2 6:3 5:3 3:2", "4:3 3:3 2:2 3:2 3:6"],               # a war call: struck twice
    "troll": ["1:8 3:4 5:4", "6:8 5:4 3:4", "4:6 3:6 2:4", "3:16"],              # half speed, leaning on the long notes
    "demon": ["1:2 2:1 3:3 5:2 6:2 7:1 5:3 3:2", "4:2 5:1 3:3 2:2 3:8"],         # turned round each note
    "dragonkin": ["1:3 3:3 5:2 6':3 5':3 3':2", "4':3 3':3 2':2 3':8"],          # it leaps the octave and stays up
}
## The octave each land's voice sings it in.
LAND_OCTAVE = {"goblin": 3, "skeleton": 4, "orc": 3, "troll": 2, "demon": 3, "dragonkin": 3}
## A land's area track (its key is the land's key for the stings and the camp tune).
LAND_AREA = {"goblin": "scrapmoor", "skeleton": "graveyard", "orc": "warcamp", "troll": "troll_caverns",
             "demon": "ember_forge", "dragonkin": "dragons_roost"}
## Each god's theme in four pieces (its mode, four bars): the first phrase of its own music. A land's
## four field bosses each carry one piece under their own theme, in the order of the outpost's braziers
## (FIELD_BOSSES); a boss's fall plays the pieces won so far (omen_<land>_<k>), so the fourth brazier
## plays the god's whole theme before the gate opens.
GOD_THEME = {
    "goblin": ("phrygian", ["1:4 b2:4 1:4 5,:4", "b6,:8 5,:8", "1:3 b2:1 b3:4 4:4 b3:4", "b2:8 1:8"]),
    "skeleton": ("aeolian", ["1:8 b3:4 2:4", "1:4 b7,:4 1:8", "b3:6 4:2 5:8", "4:8 b3:8"]),
    "orc": ("phrygian", ["1:6 1:2 b2:4 1:4", "b3:8 b2:4 1:4", "b7,:6 1:2 b2:4 b3:4", "1:16"]),
    "troll": ("aeolian", ["1:8 b3:4 2:4", "b3:6 4:2 5:8", "b6:8 5:4 4:4", "b3:4 2:4 1:8"]),
    "demon": ("phrygian", ["1:8 b2:8", "1:4 b7,:4 b6,:8", "b6,:4 b7,:4 1:4 b3:4", "b2:12 1:4"]),
    "dragonkin": ("dorian", ["1:6 5:2 4:4 b3:4", "2:8 1:4 b7,:4", "1:6 b7,:2 5,:4 1:4", "5,:16"]),
}
FIELD_BOSSES = {
    "goblin": ("boss_snaggle", "boss_fenwick", "boss_gutrot", "boss_mazka"),
    "skeleton": ("boss_choir", "boss_knell", "boss_marrow", "boss_cartographer"),
    "orc": ("boss_brakka", "boss_urzha", "boss_gorrek", "boss_hakka"),
    "troll": ("boss_mossback", "boss_boulderchin", "boss_greasetooth", "boss_stalagmaw"),
    "demon": ("ember_cinderwick", "ember_brimstone", "ember_magistrate", "ember_axel"),
    "dragonkin": ("boss_skaldrake", "boss_emberquill", "boss_ossuun", "boss_vael"),
}


def _keys():
    """Every track's key, read from the table at the top of this file: name -> (tonic letter, mode)."""
    import re
    out = {}
    for line in __doc__.splitlines():
        m = re.match(r"^\s{2}(\w+)\s+([A-G][b#]?) (\w+)[,.]", line)
        if m and m.group(3) in MODES:
            out[m.group(1)] = (m.group(2), m.group(3))
    return out


KEYS = _keys()


def _scaled(events, steps):
    """Events written in bars of 16 steps, for a track whose bar has `steps` (a waltz, a 6/8)."""
    if steps == STEPS:
        return events
    k = steps / float(STEPS)
    return [(e[0] * k, e[1] * k, e[2], e[3]) for e in events]


def family_call(land, tonic=None, mode=None, vel=0.9):
    """The call as `land` bends it, in that land's key unless another is given."""
    key = KEYS[LAND_AREA[land]]
    return dmel(BEND[land], "%s%d" % (tonic or key[0], LAND_OCTAVE[land]), mode or key[1], vel)


def _tonic_bars(track, length, quiet=None):
    """Bars where a phrase of `length` bars can start: the bass stands on the track's tonic there, and
    (with `quiet`) the bars are at most that busy (_bar_energy)."""
    tonic = midi_freq(_midi(KEYS[track.name][0] + "2"))
    roots, energy = _bar_roots(track), _bar_energy(track)
    out = []
    for b in range(track.bars - length + 1):
        on_tonic = abs(np.log2(roots[b] / tonic) % 1.0) < 0.02 or abs(np.log2(roots[b] / tonic) % 1.0) > 0.98
        if on_tonic and (quiet is None or max(energy[b:b + length]) <= quiet):
            out.append(b)
    return out


## Where the call sounds in each area track (bars it starts on; found with _tonic_bars, then picked by
## hand so it falls in the track's breaths and never under its own melody).
WEAVE_BARS = {
    "scrapmoor": [26, 30, 50], "crypt": [26, 30, 42], "graveyard": [4, 24], "warcamp": [4, 34, 38, 58],
    "troll_caverns": [0, 20], "ember_forge": [4, 38, 66], "dragons_roost": [28, 62, 66],
}
## The call's level in a land's track, and a god's piece's under its boss.
WEAVE_GAIN, PIECE_GAIN = 0.46, 0.30
## A god's piece comes round about this often in a field boss's theme (bars).
PIECE_EVERY = 8


def weave(track):
    """The family's call into a land's area track; a god's piece into each of its field bosses' themes."""
    land = land_of(track.name)
    if not land or track.name not in KEYS:
        return track
    tonic, mode = KEYS[track.name]
    if track.name in WEAVE_BARS:
        call = _scaled(dmel(BEND[land], "%s%d" % (tonic, LAND_OCTAVE[land]), mode, 0.9), track.steps)
        events = []
        for bar in WEAVE_BARS[track.name]:
            events += _shift(call, bar * track.steps)
        track.channels.append(Channel(events, SIGNATURE[land], WEAVE_GAIN, 0.1, 0.5, extra=True))
    if track.name in FIELD_BOSSES[land]:
        k = FIELD_BOSSES[land].index(track.name)
        god_mode, bars = GOD_THEME[land]
        piece = _scaled(dmel([bars[k]], tonic + "3", god_mode, 0.9), track.steps)
        # About every eighth bar, on the nearest bar whose bass stands on the tonic (a theme that never
        # does, the Hollow Choir's wandering keys, hears it once, at its start).
        starts = _tonic_bars(track, 1)
        picked = []
        for target in range(starts[0] if starts else 0, track.bars, PIECE_EVERY):
            near = [b for b in starts if target <= b < target + PIECE_EVERY // 2]
            if near:
                picked.append(near[0])
        picked = picked or [0]
        events = []
        for bar in picked:
            events += _shift(piece, bar * track.steps)
        track.channels.append(Channel(events, s32.dark_choir, PIECE_GAIN, -0.15, 0.6, chorus=True, extra=True))
    return track


def _woven(tracks):
    return {name: weave(t) for name, t in tracks.items()}


## Hand percussion under every track (2026-11-11, Ricardo: "there is not enough drums and percussion
## elements"): a frame drum and a seed shaker in every bar, half as loud in the bars where the track's
## own drums rest so its quiet sections stay quiet. PERC_GAIN is their level against a track's own hits.
## They play **only on the track's own pulse** (Ricardo, the same day: "some drums feel a bit off
## beat"; the first pattern was one syncopated figure laid over 74 different grooves, and it read a bar
## of 12 as a 6/8 where some are waltzes): the frame drum on the beats, the first one strongest, and the
## shaker straight between them. A bar of 12 is counted the way the track's own notes fall (beat_steps()).
PERC_GAIN = 0.55
PERC_BEAT, PERC_FIRST, PERC_SHAKER = 0.6, 1.0, 0.7


def beat_steps(track):
    """The steps a beat is long: 4 in a bar of 16; in a bar of 12, 4 (a waltz, three beats) or 6 (a
    6/8, two), by where the track's own notes and drums start more often."""
    if track.steps != 12:
        return 4
    starts = [e[0] % 12 for ch in track.channels for e in ch.events] + [e[0] % 12 for e in track.drums]
    waltz = sum(1 for s_ in starts if s_ in (4, 8))
    compound = sum(1 for s_ in starts if s_ in (3, 6, 9))
    return 4 if waltz > compound else 6


def percuss(track):
    beat = beat_steps(track)
    busy = {st // track.steps for st, _, _, _ in track.drums}
    # With no drum of its own a track has no drum level: give it one.
    if not track.drums:
        track.drum_gain = track.drum_gain or 0.4
    out = []
    for bar in range(track.bars):
        level = PERC_GAIN * (1.0 if bar in busy else 0.5)
        for step in range(0, track.steps, beat):
            out.append((bar * track.steps + step, 1, "f", (PERC_FIRST if step == 0 else PERC_BEAT) * level))
            out.append((bar * track.steps + step + beat // 2, 1, "j", PERC_SHAKER * level))
    track.drums = list(track.drums) + out
    return track


def _percussed(tracks):
    for t in tracks.values():
        percuss(t)
    return tracks


TRACKS = _percussed(_fights(_woven(_signed(_build()))))


## Adaptive music (2026-11-10, pipeline review): an area's track plays calm, and its **fight stem**
## (`<track>_fight.ogg`: only the fight layer above, the ostinato bass, the spiccato, the war drums and
## the risers, written against that track's own bars) plays under it in step, silent until a fight
## breaks out (SoundPlayer.fighting). The stem is exactly as long as its track, so both loop together.
STEM_AREAS = ("crypt", "graveyard", "warcamp", "scrapmoor", "troll_caverns", "ember_forge", "dragons_roost", "siege")
STEM_STYLE = {"warcamp": "stomp", "troll_caverns": "stomp", "scrapmoor": "gallop", "dragons_roost": "pound", "siege": "stomp"}
STEM_SUFFIX = "_fight"
## A stem's loudness under its track (LUFS; the tracks sit at gen_audio's TARGET_LUFS).
STEM_LUFS = -17.5


def fight_stem(name):
    """The fight stem of the area track `name`: a Track holding only the fight layer."""
    import copy
    t = copy.deepcopy(TRACKS[name])
    channels, drums = len(t.channels), len(t.drums)
    fight(t, STEM_STYLE.get(name, "drive"))
    t.channels = t.channels[channels:]
    t.drums = t.drums[drums:]
    t.name = name + STEM_SUFFIX
    return t


def stems():
    return {name + STEM_SUFFIX: fight_stem(name) for name in STEM_AREAS}


# --- The stings and the tunes people play (2026-11-11) -----------------------
# One-shots, not loops (audio/theme/*.ogg, gen_audio.py --theme). A boss's fall is
# silence, one toll, then a tune (SoundPlayer.fall): the bar of silence and the
# toll are baked into the file, so the game only has to cut the music and play it.
#   fall_<land>       a dungeon or Survive boss: the land's voice plays the call, unanswered
#   omen_<land>_<k>   a field boss, k braziers lit: the god's theme as far as it is won
#   fall_god_<land>   a god: the land's voice asks, the Kingdom's strings answer (the whole tune)
# And two loops played in the world, not in the score (SoundPlayer.tune):
#   camp_<land>       a camp musician practising the call on the land's instrument
#   lullaby           the Helper humming the whole tune
STING_BPM = 80
## Empty bars after a sting's last note, so its hall dies away before the file ends.
STING_TAIL_BARS = 2


def _land_key(land):
    return KEYS[LAND_AREA[land]]


def _sting(name, land, bars, channels, drums=None):
    tonic, _ = _land_key(land)
    toll = [(5, 27, midi_freq(_midi(tonic + "2")), 0.9)]
    channels = [Channel(toll, s32.toll, 0.34, 0.0, 0.8)] + channels
    return Track(name, STING_BPM, bars + STING_TAIL_BARS, channels, drum_bars(drums) if drums else None, 0.55,
                 rt60=2.8, wet=0.42, drum_send=0.2, drum_low=0.2, damp=HALLS[land])


def _under(land, bars, start=1):
    """A bare fifth held by the dark choir under a sting's tune."""
    tonic, mode = _land_key(land)
    return at_bar(dmel(["1:16"] * bars, tonic + "2", mode, 0.5) + dmel(["5:16"] * bars, tonic + "2", mode, 0.4), start)


def fall_sting(land):
    call = family_call(land)
    n = len(BEND[land])
    return _sting("fall_" + land, land, 1 + n, [
        Channel(at_bar(call, 1), SIGNATURE[land], 0.50, 0.05, 0.5),
        Channel(_under(land, n), s32.dark_choir, 0.30, 0.0, 0.6, chorus=True),
    ])


def omen_sting(land, k):
    tonic, _ = _land_key(land)
    mode, bars = GOD_THEME[land]
    tune = dmel(bars[:k], "%s%d" % (tonic, LAND_OCTAVE[land]), mode, 0.9)
    channels = [
        Channel(at_bar(tune, 1), SIGNATURE[land], 0.50, 0.05, 0.5),
        Channel(_under(land, k), s32.dark_choir, 0.28, 0.0, 0.6, chorus=True),
    ]
    drums = None
    if k == len(bars):
        # The whole theme: the god is named. A low octave under it and one drum to a bar.
        channels.append(Channel(at_bar(dmel(bars, tonic + "2", mode, 0.8), 1), s32.cello, 0.36, -0.2, 0.4))
        drums = ["................"] + ["d..............."] * k + ["d.......d......."]
    return _sting("omen_%s_%d" % (land, k), land, 1 + k, channels, drums)


def god_fall_sting(land):
    tonic, mode = _land_key(land)
    call = family_call(land)
    n = len(BEND[land])
    answer = FAMILY_ANSWER + ["1:16"]
    kingdom = at_bar(dmel(answer, tonic + "3", mode), 1 + n)
    low = at_bar(dmel(answer, tonic + "2", mode, 0.85), 1 + n)
    drums = ["................"] * (1 + n) + ["d...............", "d.......d...T...", "d..............."]
    return _sting("fall_god_" + land, land, 1 + n + 3, [
        Channel(at_bar(call, 1), SIGNATURE[land], 0.50, 0.1, 0.5),
        Channel(kingdom, s32.marcato, 0.46, 0.05, 0.45),
        Channel(low, s32.cello, 0.44, -0.25, 0.35),
        Channel(_under(land, n + 3), s32.dark_choir, 0.34, 0.0, 0.6, chorus=True),
        Channel([((1 + n + 2) * STEPS, 16, midi_freq(_midi(tonic + "2")), 0.8)], s32.toll, 0.30, 0.2, 0.8),
    ], drums)


def stings():
    out = {}
    for land in SIGNATURE:
        out["fall_" + land] = fall_sting(land)
        out["fall_god_" + land] = god_fall_sting(land)
        for k in range(1, len(GOD_THEME[land][1]) + 1):
            out["omen_%s_%d" % (land, k)] = omen_sting(land, k)
    return out


## The camp musician's loop: the call, a breath, the call again with a stumble at its end, a longer breath.
CAMP_BPM = {"goblin": 96, "skeleton": 72, "orc": 92, "troll": 60, "demon": 80, "dragonkin": 84}


def camp_tune(land):
    tonic, mode = _land_key(land)
    key = "%s%d" % (tonic, LAND_OCTAVE[land])
    n = len(BEND[land])
    second = dmel(BEND[land][:-1], key, mode, 0.8) + at_bar(dmel(["6:8 5:8" if n == 2 else "5:16"], key, mode, 0.7), n - 1)
    events = dmel(BEND[land], key, mode, 0.9) + at_bar(second, n + 1)
    return Track("camp_" + land, CAMP_BPM[land], 2 * n + 3, [Channel(events, SIGNATURE[land], 0.6, 0.0, 0.3)],
                 rt60=1.2, wet=0.18, damp=HALLS[land])


## The Helper's lullaby: the whole tune hummed, in the courtyard's key so it sits in its music.
LULLABY_KEY = ("E3", "phrygian")
LULLABY_BPM = 54


def lullaby():
    key, mode = LULLABY_KEY
    events = dmel(FAMILY_CALL + FAMILY_ANSWER, key, mode, 0.85)
    return Track("lullaby", LULLABY_BPM, 7, [Channel(events, s32.hum, 0.7, 0.0, 0.25)], rt60=1.0, wet=0.12)


def tunes():
    out = {"camp_" + land: camp_tune(land) for land in SIGNATURE}
    out["lullaby"] = lullaby()
    return out


def render_once(track):
    """A sting: rendered like a track (its empty last bars keep the loop fold silent), then cut where it has died away."""
    out = render(track)
    level = np.max(np.abs(out), axis=1)
    loud = np.nonzero(level > 10 ** (-52 / 20.0) * np.max(level))[0]
    end = min(len(out), int(loud[-1]) + int(0.25 * s.SR)) if len(loud) else len(out)
    fade = int(0.2 * s.SR)
    out = out[:end].copy()
    out[-fade:] *= np.linspace(1.0, 0.0, fade)[:, None]
    return out


def score():
    """What the game needs to know of the score (data/audio/score.json): each track's land and key (tonic
    as a pitch class 0..11 from C, and its scale's semitones), for the tuned Perfect parry and the stings."""
    tracks = {}
    for name in TRACKS:
        tonic, mode = KEYS[name]
        tracks[name] = {"land": land_of(name), "tonic": _midi(tonic + "4") % 12, "scale": MODES[mode]}
    return {"tracks": tracks, "lands": {land: LAND_AREA[land] for land in SIGNATURE}}
