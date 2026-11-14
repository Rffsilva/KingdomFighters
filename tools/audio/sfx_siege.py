"""The siege's sounds (Battles, step 1: defend the castle, 2026-11-11), in the
"Grit and dread" style like the rest, built from the blocks in dark.py:

  siege_horn            the Kingdom's war horn as the siege starts: a short call and a long low blast
  siege_horn_enemy      the warlord comes: two rough horns a semitone apart, lower, one long blast over a drum
  siege_gate_hit        a ram or a blade on the gate: oak boomed, a crack, the iron bands knocked (3 takes)
  siege_gate_weak       the gate's strength is low: timbers groaning, splinters giving
  siege_gate_break      the gate breaks: a splintering crash, timbers falling, a rumble
  siege_order_push      Push: two quick drum strikes and a heavy third, a shout of many throats
  siege_order_hold      Hold: one slam of a shield wall and boots planted
  siege_order_fall      Fall back to me: a short low horn, two notes falling
  siege_wave            a wave comes: far war drums and the host's roar
  siege_ally_down       a soldier of the Kingdom falls (quiet: it happens often)
  siege_final_push      out of time: the enemy's horn cut short, a drum roll quickening, the roar
  siege_won             the gate held: a crack of drums, the horns sing the close of the family's answer, a bare third
  siege_lost            the gate fell: a deep drum, a choir sinking a semitone, a low horn dying
  siege_hire            a soldier hired at the Marshal: coins in a palm, steel sheathed, boots
  attack_march          an attack begins: our low war horn, a drum, the army stepping off
  attack_ram            a ram's blow on their gate (the gate's strength drops)
  attack_taken          the land is taken: the family's call on low horns and drums
  attack_repelled       the attack fails: a falling low horn and a far gate shutting
  realm_open / _move / _collect / _march   the realm map: a map unrolled, a piece set down, a strongbox poured, a drum call
  realm_raid / realm_beaten                a raid announced (the raiders' far horn, two drums), a raid beaten (drums, our horn)

The horns are not the brass the music gave up: a lip buzz through two throat
formants, rolled off under 1.6 kHz, scooping at most a semitone into the note
and falling at the end, so nothing rises. No long ringing metal: the iron
bands knock and stop. sfx_lib.recipes() adds them.
"""
import numpy as np

import dark as dk
import sfx_lib as lib
import synth32 as s32

## The gate's takes: (pitch, crack length, wood, unused), like sfx_lib.TAKES.
GATE_TAKES = [(1.0, 1.0, 1.0, 1.0), (0.9, 1.3, 0.85, 1.0), (1.1, 0.8, 1.2, 1.0)]


def _horn(f, sec, scoop=0.6, fall=-1.0, rasp=0.22, top=1500, drive=2.2, attack=0.09, low=0.8):
    """A war horn: a buzzing lip through two formants (an "aw"), scooping up
    `scoop` semitones into the note and falling `fall` semitones over its
    last third, rolled off at `top`."""
    n = dk.n(sec)
    tt = dk.t(sec)
    semis = -scoop * np.exp(-tt / 0.05) + fall * np.clip((tt / sec - 0.66) / 0.34, 0, 1) ** 1.5
    fr = f * 2 ** (semis / 12.0)
    ph = 2 * np.pi * np.cumsum(fr) / dk.s.SR
    saw = 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    src = saw * (1 - rasp) + dk.noise(sec) * rasp
    src = src * (1 + 0.04 * np.sin(2 * np.pi * 5.2 * tt))
    voiced = dk.bp(src, 260, 720) * 1.5 + dk.bp(src, 850, 1350) * 0.6 + dk.hp(dk.lp(src, 300), 100) * low
    env = np.minimum(1, tt / attack) * np.minimum(1, (sec - tt) / 0.18) * (0.85 + 0.15 * np.minimum(1, tt / (sec * 0.5)))
    return dk.hp(dk.lp(dk.sat(voiced * env * 1.6, drive), top), 70)


def _strike(f, gain=1.0, sec=0.35):
    """A war drum: a driven body and the skin's crack."""
    return dk.mix(dk.body(f, f * 0.55, sec, dk.DRIVE, tau=sec * 0.3) * gain, (dk.crunch(0.03, 600, 2200, 0.006) * 0.4 * gain, 0, 1))


def _throats(count, f_lo, f_hi, sec, vowels, spread, seed, gain=1.0):
    """Many men shouting at once: throats a little apart in pitch and time, each falling."""
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(count):
        f0 = float(rng.uniform(f_lo, f_hi))
        parts.append((dk.throat(f0, f0 * 0.82, sec, vowels, 0.35, 0.3, 1.8) * gain / count ** 0.5, float(rng.uniform(0, spread)), 1))
    return dk.mix(*parts)


AW, OH, AH = (560, 950), (460, 820), (700, 1150)


def horn():
    """The Kingdom's war horn: the call (a short D) and the long blast (a low A
    that sinks a little), an octave under it for the weight, sounded far off
    across the field."""
    call = dk.mix(_horn(146.8, 0.42, fall=0.0), (_horn(73.4, 0.42, fall=0.0, rasp=0.3) * 0.5, 0, 1))
    blast = dk.mix(_horn(110.0, 1.35, fall=-1.2), (_horn(55.0, 1.35, fall=-1.2, rasp=0.3) * 0.55, 0, 1))
    x = dk.mix(call, (blast, 0.5, 1), (dk.body(110, 55, 0.4, tau=0.12) * 0.4, 0.5, 1))
    return dk.level(dk.room(x, dk.RT * 0.7, dk.WET * 0.8), -13.0)


def horn_enemy():
    """The warlord's horns: lower than the Kingdom's, two of them a semitone
    apart so they beat, raw with breath, one long blast falling away, a war
    drum struck under its start."""
    d = 1.9
    a = _horn(73.4, d, scoop=0.8, fall=-2.0, rasp=0.38, top=1200, drive=3.0, attack=0.16, low=0.3)
    b = _horn(77.8, d, scoop=0.8, fall=-2.0, rasp=0.38, top=1200, drive=3.0, attack=0.2, low=0.3)
    x = dk.mix(a, (b, 0.04, 0.8), (_strike(120, 1.0, 0.6), 0, 1), (dk.rumble(1.2, 220) * 0.3, 0, 1))
    return dk.level(dk.room(x, dk.RT * 0.7, dk.WET * 0.7), -12.5)


def gate_hit(take=1):
    """A blow on the gate: the oak booms under it, a crack of wood, the iron
    bands knocked once (a short knock, no ring) and dust."""
    p, c, w, g = GATE_TAKES[take - 1]
    wood = dk.resonator(185 * p, 0.35, ratios=(1.0, 2.05, 3.1), taus=(0.35, 0.18, 0.08), drop=0.97) * 0.3 * w
    bands = dk.resonator(520 * p, 0.09, ratios=(1.0, 2.76, 5.4), taus=(0.09, 0.05, 0.03), drop=0.99) * 0.05
    dust = dk.bp(dk.noise(0.3), 1400, 2800) * dk.env_dec(0.3, 0.07, 0.01) * 0.12
    x = dk.mix(dk.body(170 * p, 90 * p, 0.45, 5.0, tau=0.1), (dk.crunch(0.05 * c, 700, 2600, 0.012 * c) * 0.9, 0, 1),
               (dk.thud(0.22, 520) * 1.0, 0, 1), (dk.sub(70 * p, 45 * p, 0.3) * 0.25, 0, 1), (wood, 0, 1), (bands, 0.008, 1), (dust, 0.03, 1))
    # Every take at one loudness (test_impact_takes): the takes differ in pitch, crack and wood, not level.
    return dk.level(dk.punch(x), -14.0)


def gate_weak():
    """The gate is giving: timbers groan, one under the other, fibres tear in
    little cracks that fall away, a low knock of the bar shifting."""
    d = 1.3
    tt = dk.t(d)
    groans = [(dk.resonator(150 - 14 * k, 0.5, ratios=(1.0, 2.3, 3.7), taus=(0.5, 0.3, 0.15), drop=0.88) * 0.32, 0.05 + 0.3 * k, 1) for k in range(3)]
    creak = dk.bp(dk.noise(d), 220, 1300) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * tt)) * np.exp(-tt / 0.9) * 0.8
    rng = np.random.default_rng(31)
    splinters = [(dk.crunch(0.04, 700, 2600, 0.008) * float(0.7 - 0.08 * k), 0.15 + 0.1 * k + float(rng.random()) * 0.05, 1) for k in range(7)]
    x = dk.mix(creak, *groans, *splinters, (dk.body(160, 85, 0.4, tau=0.12) * 0.7, 0.6, 1), (dk.thud(0.25, 380) * 0.6, 0.6, 1))
    return dk.level(x, -13.0)


def gate_break():
    """The gate gives way: a splintering crash, the bar snapping, the leaves
    falling in two heavy thuds, a rumble and dust."""
    rng = np.random.default_rng(41)
    splinters = [(dk.crunch(0.05, 600, 2800, 0.01) * float(0.9 - 0.06 * k), 0.02 + 0.045 * k + float(rng.random()) * 0.02, 1) for k in range(12)]
    falls = [(dk.mix(dk.body(f, f * 0.5, 0.45, 5.0, tau=0.13), (dk.thud(0.3, 420), 0, 1)) * g, at, 1)
             for f, g, at in ((150, 0.9, 0.55), (125, 1.0, 0.85))]
    bar = dk.mix(dk.crunch(0.08, 500, 2200, 0.02), (dk.resonator(150, 0.3, ratios=(1.0, 2.05, 3.1), taus=(0.3, 0.15, 0.07), drop=0.9) * 0.3, 0, 1))
    x = dk.mix(dk.body(140, 65, 1.0, 5.0, tau=0.3), (dk.sub(60, 35, 0.8) * 0.3, 0, 1), (dk.crunch(0.15, 600, 2800, 0.04), 0, 1), (bar, 0.1, 1), *splinters, *falls,
               (dk.hp(dk.rumble(1.4, 320), 110), 0.05, 1.0), (dk.bp(dk.noise(1.2), 900, 2400) * dk.env_dec(1.2, 0.35, 0.1) * 0.15, 0.6, 1))
    return dk.level(dk.room(dk.punch(x), dk.RT * 0.8, dk.WET * 0.8), -11.0)


def order_push():
    """Push: da-da-DUM on the war drums and the battalion's shout."""
    x = dk.mix(_strike(150, 0.55, 0.18), (_strike(150, 0.6, 0.18), 0.1, 1), (_strike(125, 1.0, 0.4), 0.2, 1),
               (_throats(5, 120, 165, 0.3, (AH, AW), 0.04, 5, 0.9), 0.2, 1))
    return dk.level(dk.punch(x), -14.0)


def order_hold():
    """Hold: one slam of the shield wall, a dozen shields a hair apart, boots planted."""
    rng = np.random.default_rng(13)
    shields = [(dk.mix(dk.body(float(rng.uniform(175, 215)), 110, 0.16, 3.0, tau=0.04), (dk.crunch(0.02, 900, 2800, 0.004) * 0.5, 0, 1)) * 0.5,
                float(rng.uniform(0, 0.025)), 1) for _ in range(6)]
    knock = dk.resonator(300, 0.08, ratios=(1.0, 2.31, 3.6), taus=(0.08, 0.05, 0.03), drop=0.99) * 0.08
    x = dk.mix(*shields, (dk.thud(0.25, 400) * 1.0, 0, 1), (knock, 0.004, 1), (dk.body(95, 55, 0.3, tau=0.08) * 0.6, 0.0, 1))
    return dk.level(dk.punch(x), -14.0)


def order_fall():
    """Fall back to me: the Kingdom's horn, short and low, two notes falling."""
    x = dk.mix(_horn(110.0, 0.3, scoop=0.4, fall=0.0, attack=0.05), (_horn(82.4, 0.45, scoop=0.3, fall=-0.8, attack=0.05), 0.32, 1),
               (_horn(55.0, 0.3, scoop=0.4, fall=0.0, attack=0.05, rasp=0.3, low=0.2) * 0.3, 0, 1),
               (_horn(41.2, 0.45, scoop=0.3, fall=-0.8, attack=0.05, rasp=0.3, low=0.2) * 0.3, 0.32, 1))
    return dk.level(x, -15.0)


def wave():
    """A wave comes down the lanes: far war drums, then the host's roar."""
    drums = [(_strike(118, g, 0.45), at, 1) for at, g in ((0.0, 0.8), (0.3, 0.8), (0.6, 1.0), (0.72, 0.7))]
    roar = _throats(8, 85, 150, 0.8, (OH, AW), 0.25, 9, 1.0)
    x = dk.mix(*drums, (dk.lp(roar, 1400), 0.35, 0.9), (dk.hp(dk.rumble(1.0, 300), 110) * 0.4, 0.2, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET * 0.6), -14.0)


def ally_down():
    """A soldier of the Kingdom falls: a body and mail in the mud, a breath out."""
    breath = dk.lp(dk.noise(0.2), 700) * dk.env_dec(0.2, 0.06, 0.02) * 0.4
    mail = dk.bp(dk.noise(0.12), 1500, 2800) * dk.env_dec(0.12, 0.03, 0.002) * 0.25
    x = dk.mix(dk.body(150, 70, 0.25, 3.0, tau=0.07), (dk.thud(0.2, 380), 0, 1), (mail, 0.01, 1), (breath, 0.04, 1))
    return dk.level(x, -21.0)


def final_push():
    """Out of time: the warlord's horns cut short, a drum roll quickening into the roar."""
    blast = dk.mix(_horn(73.4, 0.6, scoop=0.6, fall=0.0, rasp=0.38, top=1200, drive=3.0, low=0.3), (_horn(77.8, 0.6, scoop=0.6, fall=0.0, rasp=0.38, top=1200, drive=3.0, low=0.3), 0.03, 0.8))
    hits, at, gap = [], 0.15, 0.22
    while at < 1.15:
        hits.append((_strike(125, 0.6 + 0.4 * at / 1.15, 0.3), at, 1))
        at += gap
        gap = max(0.06, gap * 0.78)
    roar = _throats(8, 80, 140, 0.6, (AW, OH), 0.15, 17, 1.0)
    x = dk.mix(blast, *hits, (dk.lp(roar, 1400), 0.85, 1), (_strike(110, 1.0, 0.6), 1.15, 1))
    return dk.level(dk.room(x, dk.RT * 0.5, dk.WET * 0.6), -12.0)


def won():
    """The gate held: a crack of drums and a rush of air, the Kingdom's horns
    sing the close of the family's answer (6 5 4 1 in D) and the choir lands
    on a bare, hard-won major third. Short and driven, nothing rings on."""
    step = 0.075
    notes = [(233.1, 3), (220.0, 3), (196.0, 2), (146.8, 9)]
    horns, at = [], 0.06
    for f, k in notes:
        d = k * step + (0.25 if f == 146.8 else 0.04)
        horns.append((_horn(f, d, scoop=0.3, fall=(-0.5 if f == 146.8 else 0.0), attack=0.03, top=1700), at, 0.8))
        horns.append((_horn(f / 2, d, scoop=0.3, fall=(-0.5 if f == 146.8 else 0.0), attack=0.03, rasp=0.3), at, 0.4))
        at += k * step
    air = dk.swish(0.35, 2600, 700, 0.15) * 0.6
    x = dk.mix(_strike(110, 1.0, 0.35), (air, 0, 1), *horns, (_strike(110, 1.0, 0.5), 0.06 + 8 * step, 1),
               (lib._choir((73.4, 146.8, 185.0), 0.8) * 0.4, 0.06 + 8 * step, 1))
    return dk.level(dk.room(x, dk.RT * 0.45, dk.WET * 0.5), -13.0)


def lost():
    """The gate fell: a deep drum, the dark choir's D minor sinking a semitone,
    and under it a low horn dying away."""
    a = lib._choir((73.4, 110.0, 146.8, 174.6), 0.7) * 0.5
    b = lib._choir((69.3, 103.8, 138.6, 164.8), 1.0) * 0.5
    x = dk.mix(_strike(105, 1.0, 0.8), (a, 0.05, 1), (b, 0.75, 1), (_horn(55.0, 1.5, scoop=0.3, fall=-1.5, rasp=0.3, top=900) * 0.5, 0.1, 1),
               (dk.hp(dk.rumble(1.0, 280), 110) * 0.3, 0, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET * 0.7), -14.0)


def hire():
    """A soldier hired: coins into the Marshal's palm, steel slid home, a boot planted."""
    coins = [(lib_clink(f, 0.08, 0.18), at, 1) for f, at in ((1020, 0.0), (1150, 0.05), (900, 0.09))]
    steel = dk.swish(0.16, 2300, 800, 0.5) * 0.6
    x = dk.mix(*coins, (dk.body(170, 90, 0.08, tau=0.025) * 0.5, 0.02, 1), (steel, 0.15, 1),
               (dk.resonator(420, 0.07, ratios=(1.0, 2.31, 3.6), taus=(0.07, 0.04, 0.02), drop=0.99) * 0.12, 0.3, 1),
               (dk.body(140, 70, 0.14, 2.5, tau=0.04) * 0.8, 0.36, 1), (dk.thud(0.14, 380) * 0.7, 0.36, 1))
    return dk.level(x, -16.0)


def lib_clink(f, sec=0.1, gain=0.2):
    """A coin: a short knock of thin metal (sfx_world's clink)."""
    return dk.resonator(f, sec, ratios=(1.0, 2.31, 3.6), taus=(sec, sec * 0.6, sec * 0.4), drop=0.998) * gain


# --- The attack's and the realm map's sounds (2026-11-13): short, low, no bells -------------------------------

def attack_march():
    """Our war horn and the army stepping off: one long low blast over a drum, then boots in step
    (four planted thuds, mail shaking). Falls at the end like all the horns."""
    horn_ = dk.mix(_horn(110.0, 0.8, scoop=0.5, fall=-1.0, top=1400), (_horn(55.0, 0.8, scoop=0.5, fall=-1.0, rasp=0.3) * 0.5, 0, 1))
    boots = [(dk.mix(dk.body(130 - 6 * k, 70, 0.14, 2.5, tau=0.04), (dk.thud(0.14, 340), 0, 0.8)) * (0.55 + 0.1 * k), 0.4 + 0.19 * k, 1) for k in range(4)]
    mail = dk.bp(dk.noise(0.6), 1200, 3000) * dk.env_dec(0.6, 0.18, 0.05) * 0.08
    x = dk.mix((_strike(100, 0.9, 0.4), 0, 1), (horn_, 0.02, 1), *boots, (mail, 0.35, 1))
    return dk.level(dk.room(x, dk.RT * 0.5, dk.WET * 0.6), -13.0)


def attack_ram():
    """The ram's heavy blow on their gate: a rope creaking back, then the iron head into oak, a deep boom and
    one crack, timbers shuddering. Deeper and slower than a blade on the gate; no ring."""
    creak = dk.bp(dk.noise(0.2), 160, 700) * (0.5 + 0.5 * np.sin(2 * np.pi * 14 * dk.t(0.2))) * dk.env_dec(0.2, 0.08, 0.02) * 0.35
    wood = dk.resonator(140, 0.4, ratios=(1.0, 2.05, 3.1), taus=(0.3, 0.15, 0.07), drop=0.95) * 0.3
    x = dk.mix((creak, 0, 1), (dk.body(120, 52, 0.55, 5.0, tau=0.14), 0.12, 1.2), (dk.crunch(0.05, 600, 2400, 0.012), 0.12, 0.8),
               (dk.thud(0.25, 380), 0.12, 1), (dk.sub(62, 38, 0.4) * 0.35, 0.12, 1), (wood, 0.12, 1),
               (dk.hp(dk.rumble(0.5, 240), 90) * 0.4, 0.13, 1))
    return dk.level(dk.punch(x), -12.5)


def attack_taken():
    """The land is taken: the family's call (1 3 5 6 5 3, D F A Bb A F) on low horns, heavy drums under it,
    the last note a long D that falls away. Short, nothing rings on."""
    step = 0.09
    notes = [(146.8, 3), (174.6, 3), (220.0, 2), (233.1, 3), (220.0, 3), (174.6, 2)]
    horns, at = [], 0.05
    for f, k in notes:
        d = k * step + 0.03
        horns.append((_horn(f / 2, d, scoop=0.3, fall=0.0, attack=0.04, top=1500, rasp=0.28), at, 0.9))
        horns.append((_horn(f / 4, d, scoop=0.3, fall=0.0, attack=0.04, rasp=0.3) * 0.5, at, 1))
        at += k * step
    last = _horn(73.4, 1.0, scoop=0.3, fall=-1.5, attack=0.05, top=1300, rasp=0.3)
    beats = [(_strike(105 if k % 2 == 0 else 90, 0.9 if k % 2 == 0 else 0.6, 0.3), 0.05 + 0.36 * k, 1) for k in range(5)]
    x = dk.mix(*beats, *horns, (last, at, 1), (_strike(80, 1.0, 0.7), at, 1), (lib._choir((73.4, 110.0, 146.8), 0.8) * 0.35, at, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET * 0.7), -12.5)


def attack_repelled():
    """The attack fails: a low horn falling away, a far drum, and far off the defenders' gate shutting
    (a dull boom, the bar dropped, muffled by the distance)."""
    horn_ = dk.mix(_horn(82.4, 1.3, scoop=0.3, fall=-4.0, top=1000, rasp=0.3), (_horn(41.2, 1.3, scoop=0.3, fall=-4.0, rasp=0.3, top=700) * 0.5, 0, 1))
    gate = dk.lp(dk.mix(dk.body(95, 50, 0.6, 4.0, tau=0.15), (dk.crunch(0.08, 500, 1800, 0.02), 0.02, 0.8), (dk.thud(0.3, 300), 0, 1),
                        (dk.resonator(130, 0.3, ratios=(1.0, 2.05, 3.1), taus=(0.25, 0.12, 0.06), drop=0.9) * 0.2, 0.02, 1)), 900) * 0.8
    x = dk.mix((_strike(90, 0.8, 0.6), 0, 1), (horn_, 0.05, 1), (gate, 1.05, 1), (dk.hp(dk.rumble(0.9, 200), 90) * 0.3, 1.05, 1))
    return dk.level(dk.room(x, dk.RT * 0.8, dk.WET * 0.8), -14.0)


def realm_open():
    """A heavy map unrolled on the table: leather and parchment rolling out, the table's wood knocked as it
    lies flat, a weight (a stone) set on its corner."""
    tt = dk.t(0.7)
    roll = dk.bp(dk.noise(0.7), 300, 2200) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * tt)) * np.minimum(1, tt / 0.1) * np.exp(-tt / 0.45) * 0.45
    flap = dk.swish(0.25, 1800, 300, 0.3) * 0.5
    x = dk.mix((roll, 0, 1), (flap, 0.55, 1), (dk.body(150, 90, 0.2, 2.5, tau=0.05) * 0.7, 0.06, 1), (dk.thud(0.15, 350), 0.06, 0.7),
               (dk.body(120, 70, 0.3, 3.0, tau=0.08), 0.78, 1), (dk.thud(0.2, 300), 0.78, 0.8),
               (dk.crunch(0.03, 700, 2200, 0.008) * 0.4, 0.78, 1))
    return dk.level(dk.room(x, dk.RT * 0.3, dk.WET * 0.4), -17.0)


def realm_move():
    """A soft piece set down on the table: a short wooden knock with felt in it."""
    x = dk.mix(dk.body(210, 140, 0.12, 2.0, tau=0.03), (dk.thud(0.08, 450) * 0.8, 0, 1), (dk.crunch(0.015, 600, 1800, 0.004) * 0.2, 0, 1))
    return dk.level(x, -26.0)


def realm_collect():
    """A strongbox of coins poured: the lid knocked up, coins running in a falling stream onto coins,
    each a short knock of thin metal, a last few settling; the box's wood under them."""
    rng = np.random.default_rng(23)
    count = 26
    coins = []
    for k in range(count):
        at = 0.08 + 0.6 * (k / count) ** 0.8 + float(rng.random()) * 0.02
        f = float(rng.uniform(430, 600)) * (1.0 - 0.2 * k / count)
        coins.append((lib_clink(f, 0.06, 0.1 + 0.08 * float(rng.random())), at, 1))
    pour = dk.bp(dk.noise(0.7), 900, 2600) * dk.env_dec(0.7, 0.3, 0.05) * 0.12
    x = dk.mix((dk.body(160, 90, 0.18, 2.5, tau=0.04) * 0.8, 0, 1), (dk.thud(0.12, 380), 0, 0.8), (pour, 0.05, 1), *coins,
               (dk.body(130, 80, 0.15, 2.5, tau=0.04) * 0.5, 0.75, 1))
    return dk.level(dk.room(x, dk.RT * 0.3, dk.WET * 0.4), -16.0)


def realm_march():
    """The Attack button accepted: a short drum call, two quick strikes and a heavy one."""
    x = dk.mix(_strike(130, 0.6, 0.12), (_strike(130, 0.65, 0.12), 0.09, 1), (_strike(100, 1.0, 0.3), 0.19, 1))
    return dk.level(dk.room(dk.punch(x), dk.RT * 0.3, dk.WET * 0.4), -15.0)


def realm_raid():
    """A raid is announced on the realm map: the raiders' horn far off, rough and low, answered by two slow drums."""
    horn_ = _horn(73.4, 0.9, scoop=0.4, fall=-1.5, top=900, rasp=0.45)
    x = dk.mix((dk.lp(horn_, 1100) * 0.9, 0, 1), (_strike(85, 0.7, 0.35), 0.62, 1), (_strike(80, 0.9, 0.4), 0.9, 1))
    return dk.level(dk.room(x, dk.RT * 0.9, dk.WET * 0.9), -15.0)


def realm_beaten():
    """A raid is beaten: three drum strikes closing in and our own horn, short and level, over them."""
    horn_ = dk.mix(_horn(98.0, 0.6, scoop=0.15, fall=0.0, top=1100, rasp=0.25), (_horn(146.8, 0.6, scoop=0.15, fall=0.0, top=1100, rasp=0.2) * 0.5, 0, 1))
    x = dk.mix((_strike(120, 0.6, 0.14), 0, 1), (_strike(120, 0.7, 0.14), 0.12, 1), (_strike(95, 1.0, 0.35), 0.26, 1), (horn_, 0.3, 0.9))
    return dk.level(dk.room(dk.punch(x), dk.RT * 0.5, dk.WET * 0.6), -15.0)


def recipes():
    r = {
        "siege_horn": horn, "siege_horn_enemy": horn_enemy, "siege_gate_hit": gate_hit,
        "siege_gate_weak": gate_weak, "siege_gate_break": gate_break,
        "siege_order_push": order_push, "siege_order_hold": order_hold, "siege_order_fall": order_fall,
        "siege_wave": wave, "siege_ally_down": ally_down, "siege_final_push": final_push,
        "siege_won": won, "siege_lost": lost, "siege_hire": hire,
        "attack_march": attack_march, "attack_ram": attack_ram, "attack_taken": attack_taken, "attack_repelled": attack_repelled,
        "realm_open": realm_open, "realm_move": realm_move, "realm_collect": realm_collect, "realm_march": realm_march,
        "realm_raid": realm_raid, "realm_beaten": realm_beaten,
    }
    for take in range(2, len(GATE_TAKES) + 1):
        r["siege_gate_hit_%d" % take] = lambda k=take: gate_hit(k)
    return r
