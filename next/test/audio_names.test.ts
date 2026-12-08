// Every sound, track, ambience bed, sting and tail the client starts exists (in the bank or as a file the site build copies), and the menu sounds keep
// the Godot rate limits (sound_player.gd ui_allowed): one sound a press, a calm ui_move.
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { parseBank, BEDS, bedFor } from '../src/client/audio';
import { UiGate, MOVE_GAP_MSEC, SLIDER_GAP_MSEC, PRESS_QUIET_FRAMES } from '../src/client/ui_sounds';
import { EVENTS, STRIKES, PHASE_CUES, VARIANTS, cue, falloff, phaseCue, wokeCue } from '../src/client/world_cues';
import { lands, trackNames, sting, campTune, landOf, bossTrack, heard, OMENS, LULLABY } from '../src/client/sound_score';
import { plan, tailFiles, spaceForBed, spaceNames, carryOf } from '../src/client/sound_space';
import { STING_NAMES, WORK_SOUNDS, buildSound, stingFor, themeTrack } from '../src/modes/mode_sounds';

const REPO = path.resolve(__dirname, '../..');
const AUDIO = path.join(REPO, 'audio');
const bank = new Set(parseBank(fs.readFileSync(path.join(AUDIO, 'sfx.bank')).buffer.slice(0) as ArrayBuffer).map(([n]) => n.replace(/_\d+$/, '')));
const file = (dir: string, name: string) => fs.existsSync(path.join(AUDIO, dir, name + '.ogg'));
const SRC = path.resolve(__dirname, '../src');
const walk = (d: string): string[] => fs.readdirSync(d, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? walk(path.join(d, e.name)) : e.name.endsWith('.ts') ? [path.join(d, e.name)] : []));

describe('names the client plays', () => {
  it('every literal sound name in a sfx(...) or play(...) call is in the bank', () => {
    const missing: string[] = [];
    let n = 0;
    for (const f of walk(SRC)) {
      const text = fs.readFileSync(f, 'utf8');
      for (const m of text.matchAll(/\b(?:sfx|sfxAt|\.play|select)\(\s*["'](\w+)["']/g)) { n++; if (!bank.has(m[1])) missing.push(`${path.relative(SRC, f)}: ${m[1]}`); }
    }
    expect(n).toBeGreaterThan(30);
    expect(missing).toEqual([]);
  });
  it('the menu sounds, the work and build sounds, the chest stings and the world cues are in the bank', () => {
    for (const s of ['ui_move', 'ui_select', 'ui_back', 'ui_open', 'ui_close', 'ui_tab', 'ui_slider', 'ui_start', 'ui_error']) expect(bank.has(s), s).toBe(true);
    for (const s of Object.values(WORK_SOUNDS)) expect(bank.has(s), s).toBe(true);
    for (const s of ['stone', 'wood', 'iron']) expect(bank.has(`castle_build_${s}`)).toBe(true);
    expect(buildSound('barracks')).toBe('castle_build_iron');
    for (const s of STING_NAMES) expect(bank.has(s), s).toBe(true);
    for (const [s] of [...Object.values(EVENTS), ...Object.values(STRIKES)]) expect(bank.has(s), s).toBe(true);
    for (const list of Object.values(PHASE_CUES)) for (const s of list) expect(bank.has(s), s).toBe(true);
    for (const [, list] of Object.values(VARIANTS)) for (const s of list) expect(bank.has(s), s).toBe(true);
    for (const s of ['jingle_levelup', 'jingle_victory', 'jingle_defeat', 'jingle_fight', 'jingle_hard_wave', 'jingle_round_win', 'quest_done', 'chest_open', 'gate_open', 'cue_snuff', 'quartermaster', 'book_open',
      'siege_horn', 'siege_wave', 'siege_gate_hit', 'siege_won', 'siege_lost', 'siege_gate_weak', 'siege_ally_down', 'siege_final_push', 'siege_horn_enemy', 'siege_gate_break', 'castle_oath', 'castle_goods']) expect(bank.has(s), s).toBe(true);
  });
  it('every track of the score is a music file, every boss track and bed too', () => {
    for (const t of trackNames()) expect(file('music', t), t).toBe(true);
    for (const b of BEDS) expect(file('ambience', b), b).toBe(true);
    expect(bedFor('scrapmoor')).toBe('scrapmoor');
    expect(bedFor('nowhere', 'crypt')).toBe('crypt');
    expect(bedFor('hall')).toBe('');
    expect(themeTrack('crypt')).toBe('crypt');
    expect(themeTrack('nope')).toBe('battle');
    expect(bossTrack('goblin_warlord')).toBe('boss_goblin_warlord');
    expect(bossTrack('unheard_of')).toBe('boss');
    for (const t of ['title', 'courtyard', 'training', 'hall', 'siege', 'arena', 'battle']) expect(trackNames()).toContain(t);
  });
  it('every sting and tune of the six lands is a file', () => {
    expect(lands().length).toBe(6);
    for (const land of lands()) {
      for (const s of [sting(land), sting(land, true), campTune(land), ...[1, 2, 3, 4].map((n) => sting(land, false, n))]) expect(file('theme', s), s).toBe(true);
      expect(landOf(trackNames().find((t) => landOf(t) === land)!)).toBe(land);
    }
    expect(sting(lands()[0], false, 9)).toBe(`omen_${lands()[0]}_${OMENS}`);
    expect(file('theme', LULLABY)).toBe(true);
    expect(sting('')).toBe('');
  });
  it('every space has its tails, and the beds know their space', () => {
    for (const t of tailFiles()) expect(file('space', t), t).toBe(true);
    for (const b of BEDS) { const s = spaceForBed(b); if (s) expect(spaceNames()).toContain(s); }
    expect(spaceForBed('crypt')).toBe('crypt');
    // A blow in a crypt: two echoes and the dark tail; a quiet sound or a sound that does not carry: nothing.
    const p = plan('crypt', 'hit_heavy', 1);
    expect(p.echoes.length).toBe(2);
    expect(p.tail).toBe('crypt_low');
    expect(plan('crypt', 'block_1', 1).tail).toBe('crypt_ring');
    expect(plan('crypt', 'hit_heavy', 0.1).echoes).toEqual([]);
    expect(carryOf('hit_taken')).toBe(0);
    expect(plan('', 'hit_heavy', 1).tail).toBe('');
  });
});

describe('world cues', () => {
  it('fade with distance and pick by their field', () => {
    expect(falloff(0, 0)).toBe(1);
    expect(falloff(1400, 0)).toBeCloseTo(0.2);
    expect(falloff(5000, 0)).toBeCloseTo(0.2);
    expect(cue({ type: 'burrow_start' })!.sound).toBe('cue_earth');
    expect(cue({ type: 'song_warn', next: 3 })!.sound).toBe('cue_song_holy');
    expect(cue({ type: 'strike_warn', kind: 'slam' })!.pitch).toBe(0.85);
    expect(cue({ type: 'plate', pos: { x: 1400, y: 0 } }, [0, 0])!.volume).toBeCloseTo(0.18);
    expect(cue({ type: 'nothing' })).toBeNull();
    expect(phaseCue('morwen', 3)!.sound).toBe('cue_morwen_veil');
    expect(phaseCue('morwen', 9)).toBeNull();
    expect(wokeCue('choir', 1)!.sound).toBe('cue_song_ranged');
    expect(wokeCue('other', 0)).toBeNull();
    expect(heard(0, 460)).toBe(1);
    expect(heard(460, 460)).toBe(0);
  });
  it('the chest sting follows the rarest piece', () => {
    expect(stingFor([])).toBe('sting_normal');
    expect(stingFor([0, 2, 1])).toBe('sting_rare');
    expect(stingFor([9])).toBe('sting_unique');
  });
});

describe('menu sound rate limits (sound_player.gd ui_allowed)', () => {
  it('ui_move is calm: a gap, and quiet around a press', () => {
    const g = new UiGate();
    expect(g.allowed('ui_move', 1000, 10)).toBe(true);
    expect(g.allowed('ui_move', 1000 + MOVE_GAP_MSEC - 1, 11)).toBe(false);
    expect(g.allowed('ui_move', 1000 + MOVE_GAP_MSEC, 12)).toBe(true);
    expect(g.allowed('ui_select', 2000, 100)).toBe(true);
    expect(g.allowed('ui_move', 2100, 100 + PRESS_QUIET_FRAMES)).toBe(false);
    expect(g.allowed('ui_move', 2200, 100 + PRESS_QUIET_FRAMES + 1)).toBe(true);
  });
  it('a slider ticks at its own gap, and a Back right after a window closed is dropped', () => {
    const g = new UiGate();
    expect(g.allowed('ui_slider', 500, 1)).toBe(true);
    expect(g.allowed('ui_slider', 500 + SLIDER_GAP_MSEC - 1, 2)).toBe(false);
    expect(g.allowed('ui_slider', 500 + SLIDER_GAP_MSEC, 3)).toBe(true);
    g.markClosed(50, 9000);
    expect(g.allowed('ui_back', 9000, 51)).toBe(false);
    expect(g.allowed('ui_back', 9100, 52)).toBe(true);
    expect(g.allowed('ui_error', 9100, 52)).toBe(true);
  });
  it('a press that opened or closed a window is silent as a press (one sound a press)', () => {
    const g = new UiGate();
    g.markWindow(7, 100);
    expect(g.selectAllowed(7, 105)).toBe(false);
    expect(g.selectAllowed(8, 120)).toBe(true);
    expect(g.selectAllowed(7, 5000)).toBe(true); // a slow tab: the same frame count much later is another press
  });
});
