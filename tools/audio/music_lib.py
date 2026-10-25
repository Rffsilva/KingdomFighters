"""The game's music: six original looping chiptune tracks, written as note
patterns and rendered with the voices of synth.py (two pulse channels, a
triangle or FM bass, noise drums), the way the golden era's sound chips did.

  title     D minor, 96 bpm. Brass-like fanfare over a marching bass: the
            heroic title of a Mega Drive brawler (Golden Axe's mood).
  courtyard G major, 80 bpm. Lute arpeggios, a flute melody: a castle at dusk.
  battle    E minor, 150 bpm. Driving eighth-note bass and fast pulse runs
            over a harmonic minor dominant (the Castlevania feel).
  training  A minor, 120 bpm. A house groove: four on the floor, offbeat
            stabs and a slap bass (the Streets of Rage feel).

  crypt     D minor, 84 bpm. A slow dungeon crawl for the Crypt.
  graveyard E minor, 72 bpm. Thin and eerie, for the Graveyard.

Every melody here is composed for this game; none quotes another work.

Notation. A bar is 16 steps (sixteenth notes). A melody bar is a string of
tokens `NOTE:steps` ('-' is a rest, steps default to 1) that must add up to
16, or the render stops with an error. Chords are named (Am, F, B7, Em, D7,
Gm, Bb...) and the accompaniment is built from them by the helpers below.
"""
import numpy as np

import synth as s
from synth import note, semis, pulse, triangle, noise, fm, decay, adsr, glide, const

MUSIC_SR = s.SR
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
    """Drum bars: 16 characters each, k kick, s snare, h hat, o open hat,
    t tom, c crash, '.' nothing."""
    out = []
    for b, text in enumerate(bars):
        assert len(text) == STEPS, text
        for i, ch in enumerate(text):
            if ch != ".":
                out.append((b * STEPS + i, 1, ch, 1.0))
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


# --- Instruments -------------------------------------------------------

def lead(freq, dur, vel, duty=0.25, vib=True, bright=1.0):
    """A pulse lead: a quick attack, a settle, vibrato on held notes."""
    n_dur = dur + 0.04
    f = const(freq, n_dur)
    if vib and dur > 0.25:
        f = s.vibrato(f, 5.5, 0.22, 0.18)
    return pulse(f, duty) * adsr(n_dur, 0.004, 0.07, 0.72, 0.05) * vel


def pluck(freq, dur, vel, duty=0.125, tau=0.14):
    n_dur = max(dur, 0.1) + 0.05
    return pulse(const(freq, n_dur), duty) * decay(n_dur, tau) * vel


def stab(freq, dur, vel, duty=0.25):
    n_dur = dur + 0.05
    return pulse(const(freq, n_dur), duty) * decay(n_dur, 0.07) * vel


def tri_bass(freq, dur, vel):
    n_dur = dur + 0.02
    return triangle(const(freq, n_dur)) * adsr(n_dur, 0.003, 0.03, 0.9, 0.03) * vel


def slap_bass(freq, dur, vel):
    """A punchy FM bass: the modulation dies quickly, like a slapped string."""
    n_dur = dur + 0.03
    n = s.n_samples(n_dur)
    index = np.exp(-np.arange(n) / (0.06 * s.SR))
    tone = fm(const(freq, n_dur), ratio=1.0, index=3.2, index_decay=index)
    return tone * adsr(n_dur, 0.002, 0.05, 0.75, 0.04) * vel


def pad_tone(freq, dur, vel):
    n_dur = dur + 0.05
    return (pulse(const(freq, n_dur), 0.5) * 0.5 + pulse(const(freq * 1.006, n_dur), 0.25) * 0.5) * adsr(n_dur, 0.06, 0.1, 0.8, 0.12) * vel


def drum(kind, vel):
    if kind == "k":
        body = triangle(glide(150, 42, 0.13, 0.5)) * decay(0.14, 0.05)
        click = noise(const(9000, 0.012)) * decay(0.012, 0.004) * 0.5
        return s.mix(body * 1.2, click) * vel
    if kind == "s":
        return s.mix(noise(glide(9000, 3500, 0.15)) * decay(0.15, 0.05) * 0.9,
                     triangle(glide(240, 150, 0.08)) * decay(0.08, 0.03) * 0.6) * vel
    if kind == "h":
        return noise(const(16000, 0.03)) * decay(0.03, 0.01) * 0.45 * vel
    if kind == "o":
        return noise(const(15000, 0.14)) * decay(0.14, 0.05) * 0.4 * vel
    if kind == "t":
        return triangle(glide(210, 90, 0.18, 0.6)) * decay(0.18, 0.07) * vel
    if kind == "c":
        return noise(glide(14000, 9000, 0.7)) * decay(0.7, 0.25) * 0.5 * vel
    raise KeyError(kind)


# --- Rendering ---------------------------------------------------------

class Channel:
    def __init__(self, events, inst, gain=1.0, echo=None):
        self.events = events
        self.inst = inst
        self.gain = gain
        self.echo = echo   # (delay seconds, feedback) or None


class Track:
    def __init__(self, name, bpm, bars, channels, drums=None, drum_gain=0.8):
        self.name = name
        self.bpm = bpm
        self.bars = bars
        self.channels = channels
        self.drums = drums or []
        self.drum_gain = drum_gain


def render(track):
    """The track as one seamlessly looping mono float array."""
    step_s = 60.0 / track.bpm / 4.0
    n = int(round(track.bars * STEPS * step_s * s.SR))
    tail = int(2.0 * s.SR)
    mixed = np.zeros(n)
    for ch in track.channels:
        buf = np.zeros(n + tail)
        for start, steps, freq, vel in ch.events:
            at = int(round(start * step_s * s.SR))
            if at >= n:
                continue
            wave = np.asarray(ch.inst(freq, steps * step_s * 0.97, vel))
            end = min(len(buf), at + len(wave))
            buf[at:end] += wave[:end - at]
        looped = buf[:n].copy()
        looped[:tail] += buf[n:n + tail]
        if ch.echo:
            delay = int(ch.echo[0] * s.SR)
            wet = looped.copy()
            for k in range(1, 4):
                wet += np.roll(looped, delay * k) * ch.echo[1] ** k
            looped = wet
        mixed += looped * ch.gain
    if track.drums:
        buf = np.zeros(n + tail)
        for start, _, kind, vel in track.drums:
            at = int(round(start * step_s * s.SR))
            if at >= n:
                continue
            wave = drum(kind, vel)
            end = min(len(buf), at + len(wave))
            buf[at:end] += wave[:end - at]
        looped = buf[:n].copy()
        looped[:tail] += buf[n:n + tail]
        mixed += looped * track.drum_gain
    mixed -= mixed.mean()
    # Square waves are loud: bring the level down to what a mix sits at
    # (RMS 0.2) and round off the few peaks left.
    mixed *= TARGET_RMS / max(np.sqrt(np.mean(mixed ** 2)), 1e-6)
    return np.tanh(mixed * 1.5) / 1.5


def _shift(events, steps):
    return [(e[0] + steps,) + tuple(e[1:]) for e in events]


# =======================================================================
# title: D minor, 96 bpm. Fanfare, a marching theme, a rising answer.
# =======================================================================

def title_track():
    chords = (["Dm", "Dm", "Bb", "A"]                       # intro
              + ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "A", "Dm"]   # A
              + ["Bb", "C", "Dm", "A", "Bb", "C", ("Gm", "A"), "A"]  # B
              + ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "A", "Dm"])  # A again, fuller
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
    # Second pulse: the theme a third higher in the A sections (a brass
    # section), the fanfare doubled an octave down.
    harmony = [
        "D4:2 -:2 D4:2 -:2 F4:2 -:2 A4:4", "D5:8 C5:2 Bb4:2 A4:4",
        "Bb4:2 -:2 Bb4:2 -:2 D5:2 -:2 F5:4", "E5:8 C#5:4 E5:4",
    ]
    lead_events = melody(intro + a + b + a2)
    # Second pulse: the fanfare doubled an octave down, then the theme under
    # the melody in chord tones (a brass section), an octave down in B.
    intro_len = len(intro) * STEPS
    harm_events = melody(harmony)
    harm_events += _shift(harmonize(melody(a), chords[4:12]), intro_len)
    harm_events += _shift(harmonize(melody(b, 1.0), chords[12:20], (12, 12)), intro_len + 8 * STEPS)
    harm_events += _shift(harmonize(melody(a2), chords[20:28]), intro_len + 16 * STEPS)
    arps = [e for e in arpeggio(chords, 4, (0, 1, 2, 1), 2, 0.5) if e[0] >= intro_len]
    # The bass marches in eighths; the intro just holds the root.
    bass = bass_line(chords[:4], "r:6 -:2 r:4 -:4", 2)
    bass += [(e[0], e[1], e[2], e[3]) for e in bass_line(chords, "r:2 o:2 r:2 o:2 r:2 o:2 r:2 o:2", 2) if e[0] >= intro_len]
    marching = ["k...s...k.k.s...", "k...s...k.k.s...", "k...s...k.k.s...", "k...s...k.s.ssss"]
    drums_intro = ["....s.s.....s.s.", "....s.s.s.s.s.s.", "k...s...k...s...", "k.k.s.s.s.s.stst"]
    drums = drum_bars(drums_intro) + _shift(drum_bars(marching * 6), intro_len)
    return Track("title", 96, len(chords), [
        Channel(lead_events, lambda f, d, v: lead(f, d, v, 0.25), 0.50, echo=(0.31, 0.3)),
        Channel(harm_events, lambda f, d, v: lead(f, d, v, 0.5, False), 0.30),
        Channel(arps, lambda f, d, v: pluck(f, d, v, 0.125, 0.1), 0.22),
        Channel(bass, tri_bass, 0.62),
    ], drums, 0.75)


# =======================================================================
# courtyard: G major, 80 bpm. Lute and flute.
# =======================================================================

def courtyard_track():
    chords = ["G", "D", "Em", "C", "G", "Am7", "C", "D",
              "Em", "Bm", "C", "G", "Am7", "D7", "G", "D"]
    a = [
        "B4:4 D5:4 G5:4 F#5:2 E5:2",
        "D5:6 E5:2 F#5:4 A5:4",
        "G5:4 F#5:2 E5:2 B4:8",
        "E5:4 D5:4 C5:4 E5:4",
        "B4:4 D5:4 G5:4 A5:4",
        "A5:4 G5:4 E5:4 C5:4",
        "E5:2 G5:2 C6:4 B5:4 G5:4",
        "A5:6 F#5:2 D5:8",
    ]
    b = [
        "E5:4 G5:4 B5:4 A5:2 G5:2",
        "F#5:4 D5:4 B4:4 D5:2 F#5:2",
        "E5:4 G5:4 C6:4 B5:2 A5:2",
        "G5:4 B5:4 D6:4 B5:4",
        "C6:4 B5:2 A5:2 E5:4 G5:4",
        "F#5:4 A5:4 C6:4 A5:2 F#5:2",
        "B5:4 A5:2 G5:2 D5:4 G5:4",
        "A4:2 B4:2 D5:2 F#5:2 A5:8",
    ]
    tones = lambda f, d, v: lead(f, d, v, 0.5, True)
    bass = bass_line(chords, "r:6 -:2 5:6 -:2", 2)
    return Track("courtyard", 80, len(chords), [
        Channel(melody(a + b), tones, 0.34, echo=(0.375, 0.35)),
        Channel(arpeggio(chords, 3, (0, 1, 2, 3, 2, 1), 2, 0.8), lambda f, d, v: pluck(f, d, v, 0.125, 0.22), 0.30),
        Channel(pad(chords, 3, 0.4), pad_tone, 0.10),
        Channel(bass, tri_bass, 0.55),
    ])


# =======================================================================
# battle: E minor, 150 bpm. Eighth-note bass, fast runs, a B7 turn.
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
    # The second time round a second pulse doubles the theme under it.
    harm_events = _shift(harmonize(theme, pass_chords), 16 * STEPS)
    bass = bass_line(chords, "r:2 r:2 o:2 r:2 r:2 o:2 r:2 o:2", 2)
    run = [e for e in arpeggio(chords, 4, (0, 1, 2, 1, 2, 1, 0, 1), 1, 0.5) if e[0] >= 8 * STEPS]
    first = (["k.h.s.hhk.h.s.h."] * 3 + ["k.h.s.hhk.s.ssss"]) * 2 + (["kkh.s.hhk.h.s.h."] * 3 + ["k.h.s.s.s.t.t.c."]) * 2
    second = (["khhhshhhkhhhshhh"] * 3 + ["khhhshhhkhshssss"]) * 2 + (["kkhhshhhkhhhshhh"] * 3 + ["khhhssssstttttc."]) * 2
    return Track("battle", 150, len(chords), [
        Channel(lead_events, lambda f, d, v: lead(f, d, v, 0.25), 0.48),
        Channel(harm_events, lambda f, d, v: lead(f, d, v, 0.5, False), 0.26),
        Channel(run, lambda f, d, v: pluck(f, d, v, 0.5, 0.06), 0.18),
        Channel(bass, tri_bass, 0.66),
    ], drum_bars(first + second), 0.72)


# =======================================================================
# training: A minor, 120 bpm. House groove with a slap bass.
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
    rest_bar = "-:16"
    lead_bars = [rest_bar] * 4 + hook_a + hook_b + hook_a + hook_a
    # The bass: syncopated sixteenths over each chord.
    rhythm = "r:2 r:1 -:1 o:2 r:2 -:1 r:1 3:2 5:2 7:1 o:1"
    bass = bass_line(chords, rhythm, 2)
    drums = []
    for b in range(len(chords)):
        pattern = list("k...k...k...k...")
        for i in (2, 6, 10, 14):
            pattern[i] = "o"
        pattern[4] = "s"
        pattern[12] = "s"
        for i in (1, 3, 5, 7, 9, 11, 13, 15):
            if pattern[i] == ".":
                pattern[i] = "h" if b >= 2 else "."
        if b % 8 == 7:
            pattern[13:16] = list("sst")
        drums.append("".join(pattern))
    return Track("training", 120, len(chords), [
        Channel(melody(lead_bars), lambda f, d, v: lead(f, d, v, 0.5, False), 0.36, echo=(0.375, 0.4)),
        Channel(stabs(chords, (2, 6, 10, 14), 4), lambda f, d, v: stab(f, d, v, 0.25), 0.2),
        Channel(pad(chords, 3, 0.5), pad_tone, 0.12),
        Channel(bass, slap_bass, 0.68),
    ], drum_bars(drums), 0.70)


# =======================================================================
# crypt: D minor, 84 bpm. A slow dungeon crawl: a tolling bass, a sparse
# pulse melody with an echo, a low pad.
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
    bass = bass_line(chords, "r:6 -:2 -:4 5:4", 2)
    drums = []
    for i in range(len(chords)):
        drums.append("k.......k.......") if i >= 4 else drums.append("................")
        if i % 4 == 3:
            drums[-1] = "k.......k.s.t.t."
    return Track("crypt", 84, len(chords), [
        Channel(melody(a + b), lambda f, d, v: lead(f, d, v, 0.25, True), 0.34, echo=(0.5, 0.4)),
        Channel(arpeggio(chords, 3, (0, 2, 1, 2), 2, 0.5), lambda f, d, v: pluck(f, d, v, 0.5, 0.2), 0.2),
        Channel(pad(chords, 3, 0.5), pad_tone, 0.14),
        Channel(bass, tri_bass, 0.62),
    ], drum_bars(drums), 0.5)


# =======================================================================
# graveyard: E minor, 72 bpm. Thin and eerie: a high wandering flute, a
# pulsing low bass, bell-like plucks, sparse toms.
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
    drums = ["................"] * 4 + ["t......."+"....t..."] * 4 + ["t.......t...t.t."] * 4 + ["t......."+"....t..."] * 3 + ["t.t.t.t.t.t.tttc"]
    drums = drums[:len(chords)]
    return Track("graveyard", 72, len(chords), [
        Channel(melody(a + b), lambda f, d, v: lead(f, d, v, 0.125, True, 1.2), 0.3, echo=(0.5, 0.45)),
        Channel(arpeggio(chords, 4, (0, 1, 2, 1), 4, 0.4), lambda f, d, v: pluck(f, d, v, 0.125, 0.3), 0.16),
        Channel(pad(chords, 3, 0.45), pad_tone, 0.14),
        Channel(bass, tri_bass, 0.58),
    ], drum_bars(drums), 0.5)


TRACKS = {
    "title": title_track(),
    "courtyard": courtyard_track(),
    "battle": battle_track(),
    "training": training_track(),
    "crypt": crypt_track(),
    "graveyard": graveyard_track(),
}
