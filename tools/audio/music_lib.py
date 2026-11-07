"""The game's music: twelve original looping tracks in the style of the
32 and 64-bit consoles (PlayStation, Saturn, N64): stereo, band-limited and
detuned voices, strings, brass, a choir, nylon and distorted guitars, FM
pianos and bells, sampled-style drums, a chorus, a ping-pong echo and a room
reverb (voices and effects in synth32.py). The influences from the 8-bit days
stay (Castlevania, Streets of Rage, Golden Axe) and Doom (metal riffs) and
Killer Instinct (fast electronic rock) are added.

  title          D minor, 96 bpm. Brass fanfare over timpani, strings and choir.
  courtyard      E phrygian, 60 bpm. Low horn, cellos, a dark choir, a drone, a toll, distant taiko (Dread, 2026-11-07).
  battle         E minor, 150 bpm. Electronic rock and a breakbeat (Killer Instinct).
  training       A minor, 120 bpm. House: electric piano, slap bass (Streets of Rage).
  arena          E minor, 165 bpm. Metal riffs, double kick (Doom).
  boss           D minor, 140 bpm. Strings, brass hits, a riff, a choir, timpani.
  crypt          D minor, 84 bpm. Tolling bells, drone, heartbeat toms.
  graveyard      E minor, 72 bpm. Flute, bells, a ghostly choir.
  warcamp        A minor, 112 bpm. War drums, low horns, a stomping riff (Orcs).
  troll_caverns  C minor, 76 bpm. A deep drone, heartbeat toms, doom chords (Trolls).
  ember_forge    F# minor, 132 bpm. Industrial: anvil, saw arp, grinding bass (Demons).
  dragons_roost  B minor, 128 bpm. Epic: racing strings, brass, choir, gallop (Dragonkin).

  scrapmoor      D mixolydian, 104 bpm. Tin whistle, plucked strings, a limping drum (the goblin lands).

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
            out.append((c[0], at, 8))
            out.append((c[1], at + 8, 8))
        else:
            out.append((c, at, 16))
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
    C crash and kick together, r ride, d taiko, m rim, a anvil, '.' nothing."""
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

    def __init__(self, events, inst, gain=1.0, pan=0.0, send=0.2, chorus=False, echo=None):
        self.events = events
        self.inst = inst
        self.gain = gain
        self.pan = pan
        self.send = send
        self.chorus = chorus
        self.echo = echo


class Track:
    def __init__(self, name, bpm, bars, channels, drums=None, drum_gain=0.8, rt60=1.8, wet=0.35,
                 drum_send=0.12, rms=None):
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


DRUM_PAN = {"k": 0.0, "K": 0.0, "s": 0.02, "x": 0.05, "h": 0.35, "o": 0.4, "t": -0.35, "T": -0.1,
            "u": 0.35, "c": -0.25, "r": 0.3, "d": 0.0, "m": -0.2, "a": 0.1}
DRUM_SEND = {"s": 2.4, "x": 2.4, "t": 2.0, "T": 2.0, "u": 2.0, "c": 0.6, "d": 1.6, "a": 1.4, "m": 1.4}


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


def render(track):
    """The track as a seamlessly looping stereo float array, shape (n, 2)."""
    step_s = 60.0 / track.bpm / 4.0
    n = int(round(track.bars * STEPS * step_s * s.SR))
    tail = int(3.0 * s.SR)
    left = np.zeros(n)
    right = np.zeros(n)
    send = np.zeros(n)
    for ch in track.channels:
        mono = _lay(ch.events, ch.inst, n, tail, step_s)
        if ch.chorus:
            st = s32.chorus(mono)
            gl, gr = s32.pan_gains(ch.pan)
            left += st[0] * ch.gain * gl * 1.4
            right += st[1] * ch.gain * gr * 1.4
        else:
            gl, gr = s32.pan_gains(ch.pan)
            left += mono * ch.gain * gl * 1.414
            right += mono * ch.gain * gr * 1.414
        if ch.echo:
            e = s32.ping_pong(mono, ch.echo[0], ch.echo[1]) * ch.gain
            left += e[0]
            right += e[1]
            send += (e[0] + e[1]) * 0.3 * ch.send
        send += mono * ch.gain * ch.send
    if track.drums:
        by_kind = {}
        for start, length, kind, vel in track.drums:
            by_kind.setdefault(kind, []).append((start, length, 1.0, vel))
        for kind, events in by_kind.items():
            sample = s32.drum_sample(kind)
            mono = _lay(events, lambda f, d, v, smp=sample: smp * v, n, tail, step_s) * track.drum_gain
            gl, gr = s32.pan_gains(DRUM_PAN.get(kind, 0.0))
            left += mono * gl * 1.414
            right += mono * gr * 1.414
            send += mono * track.drum_send * DRUM_SEND.get(kind, 1.0)
    wet = s32.reverb(send, track.rt60) * track.wet
    left += wet[0]
    right += wet[1]
    out = np.stack([left, right], axis=1)
    out -= out.mean(axis=0)
    out = master_eq(out)
    rms = max(float(np.sqrt(np.mean(out ** 2))), 1e-9)
    out *= (track.rms or TARGET_RMS) / rms
    return s32.soft_limit(out, 1.5)


## The master tone: how much of everything under LOW_HZ is taken out (a
## low shelf) and how much of everything over HIGH_HZ is added (air). The
## sums of many bass voices and a reverb run dark and heavy without it.
LOW_HZ, LOW_CUT = 170, 0.55
# The air lift is off since the Dread direction (2026-11-07): it brightened
# every track. Tracks may still ask for it with Track(air=...).
HIGH_HZ, HIGH_LIFT = 4200, 0.0


def master_eq(out):
    """The tone above, filtering the loop as a circle (its end feeds its
    start) so the seam has no filter warm-up click."""
    pad = 4096
    shaped = np.empty_like(out)
    for c in range(2):
        x = out[:, c]
        ext = np.concatenate([x[-pad:], x, x[:pad]])
        y = ext - LOW_CUT * s32.lp(ext, LOW_HZ, 2) + HIGH_LIFT * s32.hp(ext, HIGH_HZ)
        shaped[:, c] = y[pad:-pad]
    return shaped


def _shift(events, steps):
    return [(e[0] + steps,) + tuple(e[1:]) for e in events]


def _rep(pattern, times):
    return list(pattern) * times


# Instruments with their usual settings.
def guitar(f, d, v):
    return s32.guitar_dist(f, d, v, mute=d < 0.15)


def guitar_ring(f, d, v):
    return s32.guitar_dist(f, d, v, mute=False)


def violin_run(f, d, v):
    return s32.strings_stac(f, d, v)


# =======================================================================
# title: D minor, 96 bpm. A brass fanfare over timpani, a marching theme,
# a string and choir answer, then the full band with a rock guitar.
# =======================================================================

def title_track():
    chords = (["Dm", "Dm", "Bb", "A"]
              + ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "A", "Dm"]
              + ["Bb", "C", "Dm", "A", "Bb", "C", ("Gm", "A"), "A"]
              + ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "A", "Dm"])
    intro = [
        "D5:2 -:2 D5:2 -:2 F5:2 -:2 A5:4",
        "D6:8 C6:2 Bb5:2 A5:4",
        "Bb5:2 -:2 Bb5:2 -:2 D6:2 -:2 F6:4",
        "E6:8 C#6:4 E6:4",
    ]
    a = [
        "D5:3 D5:1 F5:4 A5:4 G5:2 F5:2",
        "E5:4 D5:4 C5:2 D5:2 E5:4",
        "F5:3 F5:1 A5:4 Bb5:4 A5:2 G5:2",
        "G5:4 E5:4 C5:4 E5:2 G5:2",
        "D5:3 D5:1 F5:4 A5:4 D6:4",
        "Bb5:4 A5:4 G5:4 F5:2 G5:2",
        "E5:4 A5:4 C#6:4 A5:2 E5:2",
        "D6:12 -:4",
    ]
    b = [
        "Bb5:4 A5:2 G5:2 F5:4 G5:2 A5:2",
        "G5:4 F5:2 E5:2 C5:4 E5:2 G5:2",
        "A5:4 G5:2 F5:2 D5:4 F5:2 A5:2",
        "C#6:4 B5:2 A5:2 E5:4 A5:4",
        "D6:4 C6:2 Bb5:2 A5:4 Bb5:2 C6:2",
        "E6:4 D6:2 C6:2 G5:4 C6:4",
        "D6:4 Bb5:4 A5:4 G5:2 F5:2",
        "E5:2 A5:2 C#6:2 E6:2 A6:8",
    ]
    a2 = [
        "D5:3 D5:1 F5:4 A5:4 G5:2 F5:2",
        "E5:4 D5:4 C5:2 D5:2 E5:4",
        "F5:3 F5:1 A5:4 Bb5:4 A5:2 G5:2",
        "G5:4 E5:4 C5:4 E5:2 G5:2",
        "D5:3 D5:1 F5:4 A5:4 D6:4",
        "Bb5:4 A5:4 G5:4 F5:2 G5:2",
        "E5:4 A5:4 C#6:4 A5:2 E5:2",
        "D6:8 A5:4 E5:4",
    ]
    harmony = [
        "D4:2 -:2 D4:2 -:2 F4:2 -:2 A4:4", "D5:8 C5:2 Bb4:2 A4:4",
        "Bb4:2 -:2 Bb4:2 -:2 D5:2 -:2 F5:4", "E5:8 C#5:4 E5:4",
    ]
    lead_events = melody(intro + a + b + a2)
    intro_len = len(intro) * STEPS
    harm_events = melody(harmony)
    harm_events += _shift(harmonize(melody(a), chords[4:12]), intro_len)
    harm_events += _shift(harmonize(melody(b, 1.0), chords[12:20], (12, 12)), intro_len + 8 * STEPS)
    harm_events += _shift(harmonize(melody(a2), chords[20:28]), intro_len + 16 * STEPS)
    arps = [e for e in arpeggio(chords, 3, (0, 1, 2, 1), 2, 0.7) if e[0] >= intro_len]
    bass = bass_line(chords[:4], "r:6 -:2 r:4 -:4", 2)
    bass += [e for e in bass_line(chords, "r:2 o:2 r:2 o:2 r:2 o:2 r:2 o:2", 2) if e[0] >= intro_len]
    timp = bass_line(chords, "r:4 -:12", 2)
    march = ["k...s...k.k.s...", "k...s...k.k.s...", "k...s...k.k.s...", "k...s...k.s.ssss"]
    lift = ["kdh.s.h.k.k.s.h.", "kdh.s.h.k.k.s.h.", "kdh.s.h.k.k.s.h.", "kdh.s.h.k.s.ssss"]
    full = ["C...s.hrk.k.s.hr", "k..ds.hrk.k.s.hr", "k...s.hrk.k.s.hr", "k..ds.hrk.s.ssst"]
    drums = (["d...............", "d.......d.......", "d...d...d...d...", "d.d.d.d.kdkdsdsd"]
             + march * 2 + lift * 2 + full * 2)
    return Track("title", 96, len(chords), [
        Channel(only(lead_events, 0, 12), s32.brass, 0.50, -0.1, 0.30),
        Channel(only(lead_events, 12, 20), s32.strings, 0.55, 0.0, 0.40, chorus=True),
        Channel(only(lead_events, 12, 20), s32.flute, 0.30, 0.25, 0.45, echo=(0.31, 0.3)),
        Channel(only(lead_events, 20, 28), s32.brass, 0.46, -0.1, 0.30),
        Channel(only(lead_events, 20, 28), s32.guitar_lead, 0.30, 0.15, 0.30),
        Channel(only(harm_events, 0, 12), s32.horn, 0.34, 0.3, 0.30),
        Channel(only(harm_events, 12, 28), s32.strings, 0.30, -0.3, 0.40, chorus=True),
        Channel(arps, s32.nylon, 0.40, 0.4, 0.35),
        Channel(pad(chords, 3, 0.5), s32.pad, 0.22, 0.0, 0.50, chorus=True),
        Channel(only(pad(chords, 4, 0.5), 12, 28), s32.choir, 0.40, 0.0, 0.65),
        Channel(bass, s32.sub_bass, 0.62, 0.0, 0.05),
        Channel(only(bass, 12, 28), s32.finger_bass, 0.30, 0.0, 0.10),
        Channel(timp, s32.timpani, 0.45, 0.0, 0.55),
    ], drum_bars(drums), 0.72, rt60=2.4, wet=0.38)


# =======================================================================
# courtyard: E phrygian, 60 bpm. The castle in a dangerous world: low
# horn, cellos, a dark choir, a drone, a tolling bell, distant taiko.
# =======================================================================

def courtyard_track():
    """The castle in a dangerous world (2026-11-07, "Dread"): E phrygian, 60
    bpm, 40 bars (2:40). A held drone and a dark "oh" choir; a low horn
    leans on the flat second (F over E); cellos answer; tremolo strings and
    distant taiko come and go. A home that is not safe.
      A  1-8   choir, drone, the horn's question
      B  9-16  the horn's answer, low tremolo strings, taiko far off
      C 17-24  cellos alone over a tolling bell (the quiet middle)
      A' 25-32 horn and cellos together, the drums closer
      D 33-40  thinning back to the drone, so the loop comes round softly"""
    T, M = "E3", "phrygian"
    chords = (["Em", "F", "Em", "Em", "Dm", "F", "Em", "Em"]
              + ["Am", "F", "Em", "F", "Dm", "C", "F", "Em"]
              + ["Em", "Em", "F", "F", "Am", "Am", "F", "Em"]
              + ["Em", "F", "Em", "Em", "Dm", "F", "Em", "Em"]
              + ["Am", "F", "Em", "F", "Em", "F", "Em", "Em"])
    q = ["1:8 -:8", "b2:6 1:2 -:8", "b3:4 b2:4 1:8", "-:16",
         "b7,:8 b2:4 1:4", "b2:8 b3:4 4:4", "b3:4 b2:4 1:8", "-:16"]
    a = ["4:8 b6:4 5:4", "b6:6 5:2 4:8", "5:4 b6:4 5:4 b3:4", "b2:8 1:8",
         "b2:4 4:4 b7:8", "b6:4 5:4 b3:8", "b2:8 b3:4 b2:4", "1:16"]
    cello_mid = ["1,:8 b2,:8", "b3,:12 b2,:4", "b2,:8 1,:8", "1,:16",
                 "4,:8 b3,:4 b2,:4", "4,:8 5,:8", "b2,:8 b3,:4 b2,:4", "1,:16"]
    horn = dmel(q + a, T, M) + at_bar(dmel(q, T, M, 0.9), 24) + at_bar(dmel(a[:4] + ["b2:16", "1:16", "-:16", "-:16"], T, M, 0.8), 32)
    cellos = (at_bar(dmel(cello_mid, "E3", M), 16) + at_bar(scale_events(dmel(a, "E2", M), 0.8), 24))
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
        Channel(horn, s32.low_horn, 0.50, 0.05, 0.45),
        Channel(cellos, s32.cello, 0.45, -0.25, 0.35),
        Channel(choir, s32.dark_choir, 0.40, 0.0, 0.55, chorus=True),
        Channel(trem, s32.low_trem, 0.22, -0.2, 0.40),
        Channel(hold_roots(["Em"] * 40, 2, 16, 1.0), s32.drone, 0.32, 0.0, 0.10),
        Channel(tolls, s32.toll, 0.20, 0.25, 0.75),
    ], drum_bars(drums), 0.55, rt60=3.2, wet=0.45, drum_send=0.2)


# =======================================================================
# battle: E minor, 150 bpm. Fast electronic rock: a synth theme over a
# pumping bass, offbeat guitar punches and a breakbeat (the Killer Instinct
# feel; the theme is the old Castlevania-style one).
# =======================================================================

def battle_track():
    pass_chords = (["Em", "Em", "C", "D", "Em", "Am", "B7", "Em"]
                   + ["C", "D", "Em", "B7", "C", "D", ("Am", "B7"), "Em"])
    chords = pass_chords * 2
    a = [
        "E5:2 G5:2 B5:4 A5:2 G5:2 F#5:2 E5:2",
        "G5:2 F#5:2 E5:4 B4:4 E5:2 G5:2",
        "C6:4 B5:2 A5:2 G5:4 E5:2 G5:2",
        "A5:2 F#5:2 D5:4 F#5:2 A5:2 D6:4",
        "E6:4 D6:2 B5:2 G5:4 B5:2 E6:2",
        "C6:2 B5:2 A5:4 E5:4 A5:2 C6:2",
        "D#6:4 B5:2 F#5:2 B5:4 A5:2 F#5:2",
        "E5:8 B4:2 D#5:2 E5:4",
    ]
    b = [
        "G5:4 E5:4 C6:4 G5:4",
        "F#5:4 A5:4 D6:4 A5:4",
        "G5:4 B5:4 E6:4 B5:4",
        "F#5:4 B5:4 D#6:4 F#6:4",
        "E6:2 D6:2 C6:2 B5:2 A5:2 G5:2 E5:2 G5:2",
        "F#5:2 A5:2 D6:2 F#6:2 E6:2 D6:2 A5:2 F#5:2",
        "C6:4 A5:4 D#6:4 F#6:4",
        "E6:6 B5:2 G5:2 B5:2 E6:4",
    ]
    theme = melody(a + b)
    lead_events = theme + _shift(theme, 16 * STEPS)
    harm_events = _shift(harmonize(theme, pass_chords), 16 * STEPS)
    bass = bass_line(chords, "r:2 r:2 o:2 r:2 r:2 o:2 r:2 o:2", 2)
    run = [e for e in arpeggio(chords, 4, (0, 1, 2, 1, 2, 1, 0, 1), 1, 0.6) if e[0] >= 8 * STEPS]
    punches = [e for e in power_stabs(chords, (3, 10, 13), 3, 1) if e[0] >= 8 * STEPS]
    A = "k.hhs.hgk.hks.hh"
    fill = "k.hhs.hgkkkgsgsk"
    A2 = "kkhhs.hgk.hks.hh"
    fill2 = "k.hhs.hgsgsgttTC"
    B = "khrhs.rgk.rks.rh"
    B2 = "kkrhs.rgk.rks.rh"
    fillB = "khrhs.rgkkkgsgsk"
    drums = ([A] * 3 + [fill]) * 2 + ([A2] * 3 + [fill2]) * 2 + ([B] * 3 + [fillB]) * 2 + ([B2] * 3 + [fill2]) * 2
    return Track("battle", 150, len(chords), [
        Channel(only(lead_events, 0, 16), s32.supersaw, 0.46, -0.05, 0.25, echo=(0.2, 0.3)),
        Channel(only(lead_events, 16, 32), s32.supersaw, 0.40, -0.05, 0.25, echo=(0.2, 0.3)),
        Channel(only(lead_events, 16, 32), s32.guitar_lead, 0.26, 0.2, 0.25),
        Channel(harm_events, s32.supersaw, 0.22, 0.3, 0.25),
        Channel(run, s32.arp_pluck, 0.20, 0.4, 0.25, echo=(0.2, 0.3)),
        Channel(punches, guitar, 0.30, -0.35, 0.15),
        Channel(only(pad(chords, 3, 0.5), 16, 32), s32.pad, 0.16, 0.0, 0.4, chorus=True),
        Channel(bass, s32.synth_bass, 0.72, 0.0, 0.03),
    ], drum_bars(drums), 0.78, rt60=1.2, wet=0.25)


# =======================================================================
# training: A minor, 120 bpm. A house groove: electric piano stabs, a
# slap bass, a synth hook with a ping-pong echo (the Streets of Rage feel).
# =======================================================================

def training_track():
    chords = (["Am", "Am", "F", "G", "Am", "F", "G", "E"]
              + ["Dm", "Dm", "Am", "Am", "F", "G", "Am", "E"]
              + ["Am", "F", "G", "E", "Am", "F", "G", "E"])
    hook_a = [
        "A5:2 -:1 C6:1 E6:2 -:2 D6:1 C6:1 A5:2 -:2 E5:2",
        "C6:2 -:1 A5:1 F5:2 -:2 A5:1 C6:1 F6:4 -:2",
        "D6:2 -:1 B5:1 G5:2 -:2 B5:1 D6:1 G6:4 -:2",
        "E6:2 -:1 G#5:1 B5:2 -:2 G#5:1 B5:1 E6:2 D6:1 B5:1 G#5:2",
    ]
    hook_b = [
        "F5:4 A5:4 D6:4 C6:2 A5:2",
        "F5:2 G5:2 A5:4 F5:4 D5:4",
        "E5:4 A5:4 C6:4 B5:2 A5:2",
        "E6:8 C6:4 A5:4",
        "C6:4 A5:2 F5:2 A5:4 C6:4",
        "D6:4 B5:2 G5:2 B5:4 D6:4",
        "C6:4 E6:4 A6:8",
        "G#5:2 B5:2 E6:4 D6:2 B5:2 G#5:4",
    ]
    lead_bars = ["-:16"] * 4 + hook_a + hook_b + hook_a + hook_a
    rhythm = "r:2 r:1 -:1 o:2 r:2 -:1 r:1 3:2 5:2 7:1 o:1"
    bass = bass_line(chords, rhythm, 2)
    drums = []
    for b in range(len(chords)):
        pattern = list("k...k...k...k...")
        for i in (2, 6, 10, 14):
            pattern[i] = "o"
        pattern[4] = "x"
        pattern[12] = "x"
        for i in (1, 3, 5, 7, 9, 11, 13, 15):
            if pattern[i] == "." and b >= 2:
                pattern[i] = "e"
        if b >= 16:
            for i in (0, 8):
                pattern[i] = "k"
            pattern[1] = "r"
        if b % 8 == 7:
            pattern[13:16] = list("sst")
        drums.append("".join(pattern))
    return Track("training", 120, len(chords), [
        Channel(melody(lead_bars), s32.supersaw, 0.36, 0.05, 0.30, echo=(0.375, 0.4)),
        Channel(stabs(chords, (2, 6, 10, 14), 4), s32.ep, 0.22, -0.3, 0.35, echo=(0.25, 0.3)),
        Channel(only(arpeggio(chords, 4, (0, 1, 2, 1, 2, 1, 0, 2), 1, 0.6), 8, 24), s32.arp_pluck, 0.15, 0.4, 0.30),
        Channel(pad(chords, 3, 0.5), s32.pad, 0.18, 0.0, 0.40, chorus=True),
        Channel(bass, s32.fm_bass, 0.64, 0.0, 0.03),
    ], drum_bars(drums), 0.72, rt60=1.1, wet=0.22)


# =======================================================================
# crypt: D minor, 84 bpm. A slow dungeon crawl: tolling bells, a low drone,
# a harp-like arpeggio, a distant choir, heartbeat toms.
# =======================================================================

def crypt_track():
    chords = ["Dm", "Dm", "Bb", "A7", "Dm", "Gm", "A7", "Dm",
              "Dm", "F", "Bb", "A7", "Gm", "Dm", "A7", "Dm"]
    a = [
        "D5:6 -:2 F5:4 E5:4",
        "D5:4 C5:4 D5:8",
        "F5:6 -:2 D5:4 Bb4:4",
        "A4:8 C#5:4 E5:4",
        "D5:4 F5:4 A5:6 -:2",
        "G5:4 Bb5:4 A5:4 G5:4",
        "E5:4 G5:4 C#5:4 E5:4",
        "D5:12 -:4",
    ]
    b = [
        "A5:4 G5:2 F5:2 D5:8",
        "C6:4 A5:4 F5:8",
        "D6:6 -:2 C6:4 Bb5:4",
        "C#6:4 E6:4 A5:8",
        "Bb5:4 G5:4 D5:8",
        "A5:4 F5:4 D5:4 A4:4",
        "E5:4 G5:4 A5:4 C#6:4",
        "D5:12 -:4",
    ]
    mel = melody(a + b)
    bass = bass_line(chords, "r:6 -:2 -:4 5:4", 2)
    timp = [e for e in bass_line(chords, "r:4 -:12", 2) if e[0] >= 4 * STEPS]
    drums = []
    for i in range(len(chords)):
        drums.append("T.......T......." if i >= 4 else "................")
        if i % 4 == 3:
            drums[-1] = "T.......T.t.u.u."
    return Track("crypt", 84, len(chords), [
        Channel(only(mel, 0, 8), s32.bell, 0.40, 0.1, 0.80, echo=(0.5, 0.4)),
        Channel(only(mel, 8, 16), s32.choir, 0.40, 0.0, 0.70),
        Channel(only(mel, 8, 16), s32.bell, 0.22, 0.15, 0.80, echo=(0.5, 0.4)),
        Channel(only(arpeggio(chords, 3, (0, 2, 1, 2), 2, 0.6), 4, 16), s32.nylon, 0.30, -0.3, 0.45),
        Channel(pad(chords, 3, 0.6), s32.pad, 0.30, 0.0, 0.50, chorus=True),
        Channel(hold_roots(chords, 2, 16, 0.6), s32.strings, 0.26, 0.0, 0.50),
        Channel(bass, s32.sub_bass, 0.70, 0.0, 0.05),
        Channel(timp, s32.timpani, 0.40, 0.0, 0.60),
    ], drum_bars(drums), 0.55, rt60=3.6, wet=0.50)


# =======================================================================
# graveyard: E minor, 72 bpm. Thin and eerie: a high flute, bell plucks,
# a ghostly choir, a string drone, sparse toms.
# =======================================================================

def graveyard_track():
    chords = ["Em", "Em", "C", "B7", "Em", "Am", "B7", "Em",
              "Em", "G", "C", "B7", "Am", "Em", "B7", "Em"]
    a = [
        "B5:8 G5:4 F#5:4",
        "E5:6 -:2 G5:4 B5:4",
        "G5:8 E5:4 C5:4",
        "F#5:4 A5:4 D#5:8",
        "G5:4 B5:4 E6:8",
        "C6:4 A5:4 E5:8",
        "D#5:4 F#5:4 B5:4 A5:4",
        "E5:12 -:4",
    ]
    b = [
        "E6:6 -:2 D6:4 B5:4",
        "B5:4 D6:4 G5:8",
        "E6:4 C6:4 G5:8",
        "D#6:4 F#6:4 B5:8",
        "C6:6 -:2 A5:4 E5:4",
        "G5:4 B5:4 E5:8",
        "F#5:4 A5:4 D#6:4 F#6:4",
        "E5:12 -:4",
    ]
    bass = bass_line(chords, "r:4 -:4 r:4 -:4", 2)
    drums = (["................"] * 4 + ["T...........t..."] * 4 + ["T.......T...t.t."] * 4
             + ["T.......T...t..."] * 3 + ["T.t.t.T.T.t.tuTc"])[:len(chords)]
    return Track("graveyard", 72, len(chords), [
        Channel(melody(a + b), s32.flute, 0.48, 0.1, 0.85, echo=(0.55, 0.45)),
        Channel(arpeggio(chords, 5, (0, 1, 2, 1), 4, 0.5), s32.bell, 0.15, -0.35, 0.85),
        Channel(pad(chords, 3, 0.55), s32.choir, 0.34, 0.0, 0.70, chorus=True),
        Channel(hold_roots(chords, 2, 16, 0.7), s32.strings, 0.26, 0.0, 0.50),
        Channel(bass, s32.sub_bass, 0.70, 0.0, 0.05),
    ], drum_bars(drums), 0.55, rt60=4.0, wet=0.50)


# =======================================================================
# arena: E minor, 165 bpm. Fast metal riffs: palm-muted gallops on a low E,
# double kick, a screaming synth lead (the Doom feel).
# =======================================================================

R_GALLOP = "0:1 0:1 12:1 0:1 0:1 10:1 0:1 0:1 8:1 0:1 0:1 7:1 0:1 0:1 0:2"
R_CHUG = "0:1 0:1 0:2 0:1 0:1 0:2 3:1 3:1 3:2 5:1 5:1 -:2"
R_CLIMB = "0:2 0:2 3:2 5:2 6:2 5:2 3:2 0:2"
R_STAB = "0:1 0:1 0:2 0:1 0:1 0:2 0:4 0:2 -:2"


def arena_track():
    phrase = ["Em"] * 6 + ["C", "D"]
    chords = phrase + phrase + ["C", "D", "Em", "Em", "C", "D", "Bb", "B7"]
    rhythms = [R_GALLOP, R_GALLOP, R_CHUG, R_GALLOP, R_GALLOP, R_CLIMB, R_STAB, R_STAB] * 2 \
        + [R_STAB, R_STAB, R_GALLOP, R_CHUG, R_STAB, R_STAB, R_CLIMB, R_CLIMB]
    mel1 = [
        "E5:2 F5:2 E5:2 G5:2 E5:4 B4:4",
        "E5:2 F5:2 E5:2 A5:2 G5:4 F5:4",
        "G5:4 F5:2 E5:2 B5:4 G5:4",
        "F5:2 E5:2 F5:2 G5:2 E5:8",
        "B5:4 A5:2 G5:2 F5:4 E5:4",
        "E6:6 D6:2 B5:4 G5:4",
        "C6:4 B5:4 G5:4 E5:4",
        "D6:4 A5:4 F#5:8",
    ]
    mel2 = [
        "E6:4 G5:4 C6:8",
        "F#6:4 A5:4 D6:8",
        "E6:2 F6:2 E6:2 G6:2 B6:8",
        "A6:2 G6:2 F6:2 E6:2 E6:8",
        "C6:2 E6:2 G6:4 E6:4 C6:4",
        "D6:2 F#6:2 A6:4 F#6:4 D6:4",
        "Bb5:4 D6:4 F6:8",
        "B5:2 D#6:2 F#6:2 B6:2 B6:8",
    ]
    lead_events = _shift(melody(mel1 + mel2), 8 * STEPS)
    rg = per_bar(chords, rhythms, 2)
    rb = per_bar(chords, rhythms, 1)
    A = "K.KKs.K.K.KKs.KK"
    Ac = "C.KKs.K.K.KKs.KK"
    fill = "KKssKKssKKssuuTC"
    B = "KhKKshKhKhKKshKK"
    Bc = "ChKKshKhKhKKshKK"
    Z = "KsKsKsKsKsKsKsKs"
    Zc = "CsKsKsKsKsKsKsKs"
    drums = [Ac, A, A, A, A, A, A, fill] + [Bc, B, B, B, B, B, B, fill] + [Zc, Z, Bc, B, Zc, Z, Z, fill]
    return Track("arena", 165, len(chords), [
        Channel(power(rg), guitar, 0.58, -0.55, 0.12),
        Channel(power(rg), lambda f, d, v: guitar(f * 1.0023, d, v), 0.58, 0.55, 0.12),
        Channel(rb, s32.metal_bass, 0.60, 0.0, 0.02),
        Channel(only(lead_events, 8, 16), s32.supersaw, 0.40, 0.0, 0.30, echo=(0.18, 0.3)),
        Channel(only(lead_events, 16, 24), s32.supersaw, 0.34, 0.0, 0.30, echo=(0.18, 0.3)),
        Channel(only(lead_events, 16, 24), s32.guitar_lead, 0.34, 0.2, 0.30),
        Channel(only(pad(chords, 3, 0.6), 16, 24), s32.choir, 0.36, 0.0, 0.60),
        Channel(only(power_stabs(chords, (0,), 3, 4), 8, 24), s32.brass, 0.22, 0.0, 0.30),
    ], drum_bars(drums), 0.82, rt60=1.4, wet=0.25)


# =======================================================================
# boss: D minor, 140 bpm. Racing string ostinato, brass hits, a galloping
# riff, a choir and timpani under a heavy kit.
# =======================================================================

def boss_track():
    chords = ["Dm", "Dm", "Bb", "A", "Dm", "Dm", "Gm", "A"] * 3
    mel = [
        "A5:6 G5:2 F5:4 D5:4",
        "E5:4 F5:4 A5:8",
        "Bb5:6 A5:2 G5:4 F5:4",
        "E5:4 C#5:4 E5:8",
        "D6:4 C6:4 A5:4 F5:4",
        "A5:2 Bb5:2 A5:2 G5:2 F5:8",
        "G5:4 Bb5:4 D6:8",
        "C#6:2 E6:2 A5:4 E5:8",
    ]
    lead = _shift(melody(mel), 8 * STEPS) + _shift(melody(mel), 16 * STEPS)
    rg = per_bar(chords, [R_CHUG] * 8, 2)
    osc = arpeggio(chords, 3, (0, 2, 1, 2), 1, 0.7)
    hits = stabs(chords, (0, 3, 6, 10), 3, 2)
    timp = riff(chords, "0:3 0:3 0:2 0:3 0:3 0:2", 2)
    M = "K.K.s.d.K.K.s.dd"
    Mc = "C.K.s.d.K.K.s.dd"
    fill = "KKssKKssddddTTTC"
    intro = ["d...d...d...d...", "d.d.d.d.d.d.d.d.", "dddddddddddddddd", "d.d.d.d.ddddTTTC"]
    drums = intro + [Mc, M, M, fill] + [Mc, M, M, M, M, M, M, fill] + [Mc, M, M, M, M, M, M, fill]
    return Track("boss", 140, len(chords), [
        Channel(osc, s32.strings_stac, 0.30, -0.3, 0.30),
        Channel(only(arpeggio(chords, 4, (2, 1, 0, 1), 1, 0.6), 8, 24), s32.strings_stac, 0.20, 0.3, 0.30),
        Channel(only(hits, 4, 24), s32.brass, 0.34, 0.0, 0.30),
        Channel(only(power(rg), 4, 24), guitar, 0.50, -0.5, 0.12),
        Channel(only(power(rg), 4, 24), lambda f, d, v: guitar(f * 1.0023, d, v), 0.50, 0.5, 0.12),
        Channel(only(per_bar(chords, [R_CHUG] * 8, 1), 4, 24), s32.metal_bass, 0.55, 0.0, 0.02),
        Channel(only(lead, 8, 16), s32.brass, 0.46, 0.0, 0.30),
        Channel(only(lead, 16, 24), s32.brass, 0.40, 0.0, 0.30),
        Channel(only(lead, 16, 24), s32.guitar_lead, 0.30, 0.2, 0.30),
        Channel(only(pad(chords, 4, 0.6), 16, 24), s32.choir, 0.40, 0.0, 0.60),
        Channel(pad(chords, 3, 0.5), s32.strings, 0.24, 0.0, 0.40, chorus=True),
        Channel(timp, s32.timpani, 0.40, 0.0, 0.50),
    ], drum_bars(drums), 0.80, rt60=2.2, wet=0.32)


# =======================================================================
# warcamp: A minor, 112 bpm. The Orcs' camp: war drums and floor toms, low
# horns calling, a stomping riff.
# =======================================================================

def warcamp_track():
    cycle = ["Am", "Am", "G", "Am", "F", "F", "E", "E"]
    chords = cycle * 3
    horns = [
        "A3:6 -:2 A3:2 C4:2 E4:4",
        "E4:4 D4:2 C4:2 A3:8",
        "G3:6 -:2 G3:2 B3:2 D4:4",
        "C4:4 B3:2 A3:2 E4:8",
        "F3:6 -:2 F3:2 A3:2 C4:4",
        "C4:4 A3:4 F3:8",
        "E3:4 G#3:4 B3:4 E4:4",
        "E4:8 G#4:4 B3:4",
    ]
    mel = melody(horns * 3)
    rhythm = "0:3 -:1 0:3 -:1 3:2 -:2 5:2 -:2"
    rg = per_bar(chords, [rhythm] * 8, 2)
    D1 = "K..d..K.d..K..d."
    D2 = "dTdd.Td.dTdd.TdT"
    Dc = "C..d..K.d..K..d."
    drums = ["d...d...d...d...", "d..d..d.d..d..d.", "d..d..d.d..d..d.", D2] + [Dc, D1, D1, D2] * 5
    drums = drums[:24]
    return Track("warcamp", 112, len(chords), [
        Channel(mel, s32.horn, 0.52, -0.1, 0.40),
        Channel(only(harmonize(mel, chords, shift=1), 8, 24), s32.brass, 0.22, 0.3, 0.35),
        Channel(only(power(rg), 4, 24), guitar, 0.42, -0.45, 0.15),
        Channel(only(power(rg), 4, 24), lambda f, d, v: guitar(f * 1.0023, d, v), 0.42, 0.45, 0.15),
        Channel(only(per_bar(chords, [rhythm] * 8, 1), 4, 24), s32.metal_bass, 0.55, 0.0, 0.02),
        Channel(only(pad(chords, 3, 0.6), 16, 24), s32.choir, 0.34, 0.0, 0.60),
        Channel(pad(chords, 2, 0.5), s32.strings, 0.22, 0.0, 0.40),
    ], drum_bars(drums), 0.88, rt60=2.4, wet=0.30)


# =======================================================================
# troll_caverns: C minor, 76 bpm. Huge and slow: a deep drone, heartbeat
# toms, low horns, bells dripping in the dark, doom chords late.
# =======================================================================

def troll_track():
    chords = ["Cm", "Cm", "Ab", "Bb", "Cm", "Fm", "Ab", "G"] * 2
    horn = [
        "C3:12 Eb3:4",
        "G3:8 F3:4 Eb3:4",
        "Ab3:12 C4:4",
        "Bb3:8 D4:4 F3:4",
        "C4:8 Bb3:4 G3:4",
        "F3:8 Ab3:4 C4:4",
        "Eb4:8 C4:4 Ab3:4",
        "D4:6 B3:2 G3:8",
    ]
    mel = _shift(melody(horn), 4 * STEPS) + _shift(melody(horn[:4]), 12 * STEPS)
    mel = [e for e in mel if e[0] < 16 * STEPS]
    drums = []
    for i in range(len(chords)):
        drums.append("T.....T.T......." if i >= 2 else "T...............")
        if i % 4 == 3:
            drums[-1] = "T.....T.T.T.u.uc"
    return Track("troll_caverns", 76, len(chords), [
        Channel(mel, s32.horn, 0.50, -0.1, 0.55),
        Channel(hold_roots(chords, 2, 16, 0.8), s32.strings, 0.36, 0.0, 0.50),
        Channel(hold_roots(chords, 2, 16, 1.0), s32.sub_bass, 0.60, 0.0, 0.03),
        Channel(arpeggio(chords, 4, (2, 0), 8, 0.5), s32.bell, 0.15, 0.3, 0.85),
        Channel(only(power(hold_roots(chords, 2, 8, 0.8)), 8, 16), guitar_ring, 0.34, 0.0, 0.30),
        Channel(only(pad(chords, 3, 0.6), 8, 16), s32.choir, 0.30, 0.0, 0.70),
        Channel(bass_line(chords, "r:4 -:12", 2), s32.timpani, 0.40, 0.0, 0.55),
    ], drum_bars(drums), 0.80, rt60=4.4, wet=0.50)


# =======================================================================
# ember_forge: F# minor, 132 bpm. Industrial: four on the floor, anvil
# hits, a sequenced saw arp, a grinding bass riff and a shouting lead.
# =======================================================================

def ember_track():
    cycle = ["F#m", "F#m", "D", "E", "F#m", "F#m", "A", "E"]
    chords = cycle * 3
    mel = [
        "F#5:2 A5:2 C#6:4 B5:2 A5:2 F#5:4",
        "E5:2 F#5:2 A5:4 C#6:8",
        "D6:4 C#6:2 B5:2 A5:4 F#5:4",
        "G#5:4 B5:4 E6:8",
        "C#6:4 A5:2 F#5:2 A5:4 C#6:4",
        "F#6:6 E6:2 C#6:8",
        "E6:4 C#6:4 A5:4 C#6:4",
        "B5:2 G#5:2 B5:2 E6:2 E6:8",
    ]
    lead = _shift(melody(mel), 8 * STEPS) + _shift(melody(mel), 16 * STEPS)
    grind = "0:1 0:1 -:1 0:1 0:1 -:1 1:1 0:1 0:1 -:1 0:1 0:1 -:1 3:1 1:1 0:1"
    chug = "0:2 0:2 0:2 -:2 3:2 3:2 5:2 -:2"
    E = "K.h.x.hoK.h.x.ha"
    Ec = "C.h.x.hoK.h.x.ha"
    F = "K.h.x.hoK.hax.ha"
    fill = "K.h.x.hoKKxxKxCa"
    drums = [Ec, E, E, E, E, E, E, F] + [Ec, E, E, F, Ec, E, E, fill] + [Ec, E, F, E, Ec, F, E, fill]
    return Track("ember_forge", 132, len(chords), [
        Channel(arpeggio(chords, 3, (0, 1, 2, 1, 2, 1, 0, 2), 1, 0.7), s32.arp_pluck, 0.30, 0.3, 0.25, echo=(0.34, 0.35)),
        Channel(per_bar(chords, [grind], 2), s32.synth_bass, 0.60, 0.0, 0.02),
        Channel(only(power(per_bar(chords, [chug], 2)), 8, 24), guitar, 0.42, -0.45, 0.12),
        Channel(only(power(per_bar(chords, [chug], 2)), 8, 24), lambda f, d, v: guitar(f * 1.0023, d, v), 0.42, 0.45, 0.12),
        Channel(only(lead, 8, 16), s32.supersaw, 0.40, 0.0, 0.30, echo=(0.34, 0.3)),
        Channel(only(lead, 16, 24), s32.supersaw, 0.34, 0.0, 0.30, echo=(0.34, 0.3)),
        Channel(only(lead, 16, 24), s32.guitar_lead, 0.30, 0.2, 0.30),
        Channel(only(pad(chords, 3, 0.5), 8, 24), s32.pad, 0.20, 0.0, 0.40, chorus=True),
        Channel(only(pad(chords, 4, 0.5), 16, 24), s32.choir, 0.28, 0.0, 0.60),
    ], drum_bars(drums), 0.82, rt60=1.6, wet=0.28)


# =======================================================================
# dragons_roost: B minor, 128 bpm. Epic: racing strings, heroic brass, a
# choir, galloping guitars and timpani under a double kick.
# =======================================================================

def dragons_track():
    cycle = ["Bm", "G", "D", "A", "Bm", "G", "Em", "F#7"]
    chords = cycle * 3
    mel = [
        "B5:6 -:2 D6:4 F#6:4",
        "E6:4 D6:4 B5:8",
        "A5:4 D6:4 F#6:4 A6:4",
        "G#6:4 E6:4 C#6:8",
        "B5:2 D6:2 F#6:4 B6:4 A6:4",
        "G6:4 F#6:4 D6:4 B5:4",
        "E6:6 D6:2 B5:4 G5:4",
        "F#6:8 A#5:4 C#6:4",
    ]
    lead = melody(mel * 3)
    gallop = "0:1 0:1 0:2 0:1 0:1 0:2 0:1 0:1 0:2 0:1 0:1 0:2"
    rg = per_bar(chords, [gallop], 2)
    M = "K.KKs.K.K.KKs.KK"
    Mc = "C.KKs.K.K.KKs.KK"
    fill = "KKssKKssddddTTTC"
    drums = ["d...d...d...d...", "d.d.d.d.d.d.d.d.", "dddddddddddddddd", "d.d.d.d.ddddTTTC"] \
        + [Mc, M, M, M] + [Mc, M, M, M, M, M, M, fill] + [Mc, M, M, M, M, M, M, fill]
    return Track("dragons_roost", 128, len(chords), [
        Channel(arpeggio(chords, 3, (0, 1, 2, 1), 1, 0.7), s32.strings_stac, 0.30, -0.3, 0.30),
        Channel(only(arpeggio(chords, 4, (2, 1, 0, 1), 1, 0.6), 8, 24), s32.strings_stac, 0.20, 0.3, 0.30),
        Channel(only(lead, 0, 8), s32.brass, 0.46, 0.0, 0.30),
        Channel(only(lead, 0, 8), s32.strings, 0.30, 0.0, 0.40, chorus=True),
        Channel(only(lead, 8, 16), s32.brass, 0.42, 0.0, 0.30),
        Channel(only(lead, 8, 16), s32.guitar_lead, 0.32, 0.2, 0.30),
        Channel(only(lead, 16, 24), s32.brass, 0.38, 0.0, 0.30),
        Channel(only(lead, 16, 24), s32.guitar_lead, 0.30, 0.2, 0.30),
        Channel(only(octave_up(lead, 1), 16, 24), s32.strings, 0.18, -0.2, 0.40),
        Channel(only(power(rg), 4, 24), guitar, 0.44, -0.5, 0.12),
        Channel(only(power(rg), 4, 24), lambda f, d, v: guitar(f * 1.0023, d, v), 0.44, 0.5, 0.12),
        Channel(only(per_bar(chords, [gallop], 1), 4, 24), s32.metal_bass, 0.52, 0.0, 0.02),
        Channel(only(pad(chords, 4, 0.6), 8, 24), s32.choir, 0.38, 0.0, 0.60),
        Channel(pad(chords, 3, 0.5), s32.pad, 0.20, 0.0, 0.40, chorus=True),
        Channel(riff(chords, "0:4 0:4 0:4 0:4", 2), s32.timpani, 0.40, 0.0, 0.50),
    ], drum_bars(drums), 0.80, rt60=2.4, wet=0.34)


# =======================================================================
# scrapmoor: D mixolydian, 104 bpm. The goblin lands (docs/design/goblin-lands.md):
# rambling plucked strings, a tin whistle, an oompah bass and a drum with a
# limp. Cheerful junk with something big underneath (a low drone).
# =======================================================================

def scrapmoor_track():
    chords = ["D", "C", "G", "D", "D", "C", "A", "D",
              "G", "D", "C", "G", "D", "C", "A", "D"]
    a = [
        "F#5:2 A5:2 D6:4 C6:2 A5:2 F#5:4",
        "E5:2 G5:2 C6:4 B5:2 G5:2 E5:4",
        "D5:2 G5:2 B5:4 A5:2 G5:2 B5:4",
        "A5:2 F#5:2 D5:4 F#5:4 A5:4",
        "F#5:2 A5:2 D6:4 E6:2 D6:2 A5:4",
        "G5:2 C6:2 E6:4 D6:2 C6:2 G5:4",
        "E5:2 A5:2 C#6:4 B5:2 A5:2 E5:4",
        "F#5:4 E5:4 D5:8",
    ]
    b = [
        "B5:2 G5:2 D5:4 G5:2 B5:2 D6:4",
        "A5:2 F#5:2 D5:4 A4:4 D5:4",
        "G5:2 E5:2 C5:4 E5:2 G5:2 C6:4",
        "B5:2 D6:2 G6:4 D6:2 B5:2 G5:4",
        "A5:2 F#5:2 D5:4 F#5:2 A5:2 D6:4",
        "C6:2 G5:2 E5:4 G5:2 C6:2 E6:4",
        "C#6:2 E6:2 A5:4 E6:2 C#6:2 A5:4",
        "D6:4 A5:4 F#5:2 A5:2 D6:2 -:2",
    ]
    mel = melody(a + b)
    drone = hold_roots(chords, 1, 16, 0.9)
    oompah = bass_line(chords, "r:4 5:4 r:4 5:4", 2)
    # A limp: the third beat comes late, and every fourth bar one beat is dropped.
    bars = []
    for bar in range(16):
        bars.append("k..t..k.t.s.t.k." if bar % 4 != 3 else "k..t..k.t.s...k.")
    return Track("scrapmoor", 104, len(chords), [
        Channel(only(mel, 0, 8), s32.flute, 0.50, 0.15, 0.40, echo=(0.29, 0.25)),
        Channel(only(mel, 8, 16), s32.flute, 0.42, 0.15, 0.40, echo=(0.29, 0.25)),
        Channel(only(mel, 8, 16), s32.steel, 0.28, -0.2, 0.30),
        Channel(arpeggio(chords, 3, (0, 2, 1, 2), 2, 0.9), s32.nylon, 0.50, -0.3, 0.30),
        Channel(stabs(chords, [4, 12], 3, 2, 0.7), s32.steel, 0.24, 0.3, 0.25),
        Channel(drone, s32.pad, 0.22, 0.0, 0.45, chorus=True),
        Channel(oompah, s32.finger_bass, 0.55, 0.0, 0.06),
    ], drum_bars(bars), 0.32, rt60=2.0, wet=0.35)


def _build():
    s.SR = MUSIC_SR
    return {
        "title": title_track(), "courtyard": courtyard_track(), "battle": battle_track(),
        "training": training_track(), "arena": arena_track(), "boss": boss_track(),
        "crypt": crypt_track(), "graveyard": graveyard_track(), "warcamp": warcamp_track(),
        "scrapmoor": scrapmoor_track(), "troll_caverns": troll_track(), "ember_forge": ember_track(), "dragons_roost": dragons_track(),
    }


TRACKS = _build()
