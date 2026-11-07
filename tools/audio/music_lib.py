"""The game's music: thirteen original looping tracks, synthesized from
code. Since 2026-11-07 they are all in the "Dread" style Ricardo picked:
dark modes (aeolian, phrygian, harmonic minor), low leads (a low horn,
cellos, a low whistle), a dark choir, drones, tolling bells and distant
taiko, 2:20 to 2:40 loops, the weight in the band phones play (voices in
synth32.py; the rules in .claude/skills/sound-bible).

  title          D aeolian, 60 bpm. The Kingdom's theme on a low horn, cellos, dark choir, drone, taiko (Dread).
  courtyard      E phrygian, 60 bpm. Low horn, cellos, a dark choir, a drone, a toll, distant taiko (Dread, 2026-11-07).
  battle         E phrygian_dom, 132 bpm. Low string ostinato, taiko, low horn, choir (Dread).
  training       A aeolian, 92 bpm. Pizzicato walk, rim clicks, cellos, low horn (Dread).
  arena          D phrygian, 140 bpm. Survive: tremolo strings, taiko and kicks, horn, choir (Dread).
  boss           C harmonic, 120 bpm. Taiko, a circling horn, a chanting choir, a toll (Dread).
  crypt          C# aeolian, 72 bpm. Drips, a heartbeat, a cello, a goblin whistle far off (Dread).
  graveyard      F# phrygian, 66 bpm. Rattling pizzicato, a cello lament, a cracked music box (Dread).
  warcamp        A phrygian, 104 bpm. Throat-sung drone, war drums, a horn's call, a chant (Orcs, Dread).
  troll_caverns  C aeolian, 60 bpm. A drone, a cave organ, a low horn, dripping metal (Trolls, Dread).
  ember_forge    F# phrygian_dom, 120 bpm. Anvils, an organ, a horn, a chanting choir (Demons, Dread).
  dragons_roost  B harmonic, 112 bpm. A galloping taiko, racing tremolo, horn, full choir (Dragonkin, Dread).

  scrapmoor      D phrygian, 88 bpm. Low whistle, plucked pedal, limping drum, scraped metal (the goblin lands, Dread).

Boss themes (60 to 90 s loops, one per boss, from its personality):

  boss_choir         D phrygian, 54 bpm. The Hollow Choir: a drowned plainchant, a new voice and key each phrase.
  boss_knell         G aeolian, 56 bpm. Knell: a funeral march, tolling bell, muffled drum, shovel scrape.
  boss_marrow        A harmonic, 126 bpm. Sir Marrow-and-Wren: a cruel waltz, harpsichord, rapier taps, the wren.
  boss_cartographer  B locrian, 90 bpm. The Bone Cartographer: clock and quill, a music box changing every beat.
  ember_cinderwick   E aeolian, 108 bpm. Cinderwick: a clerk's slow waltz, a clock tick, a rising muted horn.
  ember_brimstone    C# phrygian, 50 bpm. Lady Brimstone: lava breathing, a high warning, a brass flood, the ebb.
  ember_magistrate   G phrygian, 64 bpm. The Ashen Magistrate: organ, gavel, a chant on one note, dead silence.
  ember_axel         D phrygian, 150 bpm. Forgeborn Axel: a heavy 6/8 of anvils and bellows, low power chords.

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
                 drum_send=0.12, rms=None, drum_low=1.0, steps=16):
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


DRUM_LOW_HZ = 90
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
    n = int(round(track.bars * track.steps * step_s * s.SR))
    tail = int(6.0 * s.SR)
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
            if track.drum_low < 1.0:
                # A blend with the hit high-passed twice (causal, so the hit
                # still starts from silence: no step at its first sample).
                high = s32.hp(s32.hp(sample, DRUM_LOW_HZ), DRUM_LOW_HZ)
                sample = track.drum_low * sample + (1.0 - track.drum_low) * high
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
    ], drum_bars(drums), 0.55, rt60=3.2, wet=0.45, drum_send=0.2, drum_low=0.2)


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
    bpm, 36 bars (2:24). A low horn sings the theme over a drone and a dark
    choir; the cellos take the answer; the taiko come in for the full
    statement; it sinks back to the drone so the loop comes round."""
    T, M = "D3", "aeolian"
    theme = ["1:6 5,:2 1:4 b3:4", "b6:8 5:4 4:4", "b3:4 4:4 5:4 b3:4", "2:12 -:4",
             "1:6 5,:2 1:4 b3:4", "b6:8 b7:4 1':4", "b7:4 b6:4 5:4 4:4", "5:12 -:4"]
    answer = ["1':8 b7:4 b6:4", "5:8 4:4 b3:4", "4:4 b3:4 2:4 b3:4", "1:16",
              "b3:8 4:4 5:4", "b6:6 5:2 4:8", "b3:4 2:4 1:4 5,:4", "1:16"]
    tc = ["Dm", "Bb", "Gm", "A", "Dm", "Bb", "C", "A"]
    ac = ["Bb", "Am", "Gm", "Dm", "F", "Bb", "A", "Dm"]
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.45),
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
        Channel(p["horn"], s32.low_horn, 0.45, 0.1, 0.40),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.42, -0.25, 0.30),
        Channel(p["osti"], s32.low_trem, 0.40, 0.2, 0.20),
        Channel(p["choir"], s32.dark_choir, 0.38, 0.0, 0.50, chorus=True),
        Channel(hold_roots(chords, 2, 16, 0.6), s32.cello, 0.22, 0.0, 0.15),
        Channel(tolls, s32.toll, 0.22, 0.25, 0.75),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.35),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.35),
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
        "w": dict(chords=wc, drums=limp, parts={"pluck": pluck, "whistle": dmel(w, T, M, 0.9)}),
        "a": dict(chords=ac, drums=limp, parts={"pluck": pluck, "whistle": dmel(a, T, M, 0.9), "pizz": pulse(ac, [0, 6, 10], 2, 2, 0.7)}),
        "gap": dict(chords=["Dm"] * 8, parts={"metal": every_bars(quiet, 2)}),
        "wc": dict(chords=wc, drums=limp, parts={"pluck": pluck, "whistle": dmel(w, T, M), "cello": dmel(["1:16", "b7,:16", "4,:16", "1:16", "1:16", "b6,:16", "b7,:16", "1:16"], "D2", M, 0.7)}),
        "af": dict(chords=ac, drums=limp, parts={"pluck": pluck, "whistle": dmel(a, T, M), "pizz": pulse(ac, [0, 6, 10], 2, 2, 0.8), "cello": dmel(a, "D2", M, 0.6)}),
    }
    chords, p, drums = arrange("in w a gap wc af gap".split(), sections)
    return Track("scrapmoor", 88, len(chords), [
        Channel(p["whistle"], s32.low_whistle, 0.42, 0.15, 0.40, echo=(0.34, 0.2)),
        Channel(p["pluck"], s32.pluck_dark, 0.40, -0.25, 0.25),
        Channel(p["pizz"], s32.pizz, 0.35, 0.3, 0.25),
        Channel(p["cello"], s32.cello, 0.38, -0.1, 0.30),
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
        "a": dict(chords=mc, drums=heart, parts={"cello": dmel(m, T, M), "drips": drips, "trem": pad(mc, 3, 0.3)}),
        "aw": dict(chords=mc, drums=heart, parts={"cello": dmel(m, T, M), "whistle": whistle, "trem": pad(mc, 3, 0.35)}),
        "br": dict(chords=pedal, drums=["d...............", "................"], parts={"choir": pad(pedal, 3, 0.4), "drips": drips}),
        "h": dict(chords=mc, drums=heart, parts={"horn": dmel(m, "C#3", M, 0.9), "cello": scale_events(dmel(m, "C#2", M), 0.7), "whistle": whistle, "choir": pad(mc, 3, 0.35)}),
        "out": dict(chords=pedal[:4], parts={"drips": drips[:3]}),
    }
    chords, p, drums = arrange("in a aw br h out".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.6) if (e[0] // STEPS) in (24, 28)]
    return Track("crypt", 72, len(chords), [
        Channel(p["cello"], s32.cello, 0.45, -0.2, 0.35),
        Channel(p["horn"], s32.low_horn, 0.45, 0.1, 0.45),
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
        "a": dict(chords=gc, parts={"cello": dmel(g, T, M), "rattle": rattle, "trem": pad(gc, 3, 0.3)}),
        "b": dict(chords=gc, drums=toms, parts={"cello": dmel(g, T, M), "box": box, "rattle": rattle, "trem": pad(gc, 3, 0.35)}),
        "br": dict(chords=["F#m", "F#m", "G", "G", "Em", "Em", "F#m", "F#m"], parts={"choir": pad(["F#m", "F#m", "G", "G", "Em", "Em", "F#m", "F#m"], 3, 0.45)}),
        "h": dict(chords=gc, drums=toms, parts={"horn": dmel(g, "F#3", M, 0.9), "cello": scale_events(dmel(g, T, M), 0.6), "box": box, "choir": pad(gc, 3, 0.3)}),
    }
    chords, p, drums = arrange("in a b br h".split(), sections)
    tolls = [e for e in hold_roots(chords, 2, 16, 0.7) if (e[0] // STEPS) % 4 == 0]
    return Track("graveyard", 66, len(chords), [
        Channel(p["cello"], s32.cello, 0.48, -0.15, 0.35),
        Channel(p["horn"], s32.low_horn, 0.45, 0.1, 0.45),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.35),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.45),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.35),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.35),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.45),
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
        Channel(p["horn"], s32.low_horn, 0.32, 0.05, 0.45),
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
        Channel(p["horn"], s32.low_horn, 0.52, 0.05, 0.45),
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
        Channel(p["horn"], s32.low_horn, 0.45, 0.1, 0.45),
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
        Channel(p["horn"], s32.low_horn, 0.50, 0.05, 0.35),
        Channel(p["cello"], s32.cello, 0.40, -0.25, 0.30),
        Channel(p["choir"], s32.dark_choir, 0.34, 0.0, 0.50, chorus=True),
        Channel(p["pow"], lambda f, d, v: s32.guitar_dist(f, d, v, mute=d < 0.15), 0.16, -0.1, 0.15),
    ], dbars, 0.65, rt60=2.0, wet=0.32, drum_send=0.2, drum_low=0.2, steps=12)


def _build():
    s.SR = MUSIC_SR
    return {
        "title": title_track(), "courtyard": courtyard_track(), "battle": battle_track(),
        "training": training_track(), "arena": arena_track(), "boss": boss_track(),
        "crypt": crypt_track(), "graveyard": graveyard_track(), "warcamp": warcamp_track(),
        "scrapmoor": scrapmoor_track(), "troll_caverns": troll_track(), "ember_forge": ember_track(), "dragons_roost": dragons_track(),
        "boss_choir": boss_choir_track(), "boss_knell": boss_knell_track(), "boss_marrow": boss_marrow_track(),
        "boss_cartographer": boss_cartographer_track(), "ember_cinderwick": ember_cinderwick_track(),
        "ember_brimstone": ember_brimstone_track(), "ember_magistrate": ember_magistrate_track(), "ember_axel": ember_axel_track(),
    }


TRACKS = _build()
