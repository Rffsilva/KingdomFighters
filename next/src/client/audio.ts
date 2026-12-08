// Audio: the sound effect bank (audio/sfx.bank, "KFSB"), music tracks (audio/music/*.ogg) and ambience, on WebAudio with three
// buses (master, sfx, music). The bank holds mono PCM; a sound with takes (`name`, `name_2`, ...) plays a random one. The browser keeps
// sound locked until a gesture: call `unlock()` from the first key press or tap. Sound is view-side: the sim only reports events.
/**
 * Port of SoundBank.load_file: header "KFSB", u16 version, u32 mix rate, u16 count; then per sound a name (u8 length + ascii), u32 offset and
 * u32 size; then the sample data (16-bit signed since version 2, 8-bit unsigned before). Returns [name, mix rate, mono samples -1..1].
 */
export function parseBank(buf: ArrayBuffer): [string, number, Float32Array][] {
  const dv = new DataView(buf);
  if (buf.byteLength < 12 || String.fromCharCode(dv.getUint8(0), dv.getUint8(1), dv.getUint8(2), dv.getUint8(3)) !== "KFSB") return [];
  const version = dv.getUint16(4, true);
  const rate = dv.getUint32(6, true);
  const count = dv.getUint16(10, true);
  let at = 12;
  const entries: [string, number, number][] = [];
  for (let i = 0; i < count; i++) {
    const n = dv.getUint8(at);
    let name = "";
    for (let j = 0; j < n; j++) name += String.fromCharCode(dv.getUint8(at + 1 + j));
    at += 1 + n;
    entries.push([name, dv.getUint32(at, true), dv.getUint32(at + 4, true)]);
    at += 8;
  }
  return entries.map(([name, off, size]) => {
    const n = version >= 2 ? size >> 1 : size;
    const out = new Float32Array(n);
    for (let i = 0; i < n; i++) out[i] = version >= 2 ? dv.getInt16(at + off + i * 2, true) / 32768 : (dv.getUint8(at + off + i) - 128) / 128;
    return [name, rate, out] as [string, number, Float32Array];
  });
}

import { UiGate, frameCount } from "./ui_sounds";
import { plan as spacePlan } from "./sound_space";

/** What the page asked of the sound, newest last (`window.__audioLog`): the tests and the Hal bot read it. Kinds: sfx, music, ambience, fall, tune, duck. */
export interface AudioNote { kind: string; name: string; t: number; ok: boolean }
export function noteAudio(kind: string, name: string, ok = true): void {
  if (typeof window === "undefined") return;
  const w = window as any;
  const log: AudioNote[] = (w.__audioLog ??= []);
  log.push({ kind, name, t: Math.round(performance.now()), ok });
  if (log.length > 600) log.splice(0, 200);
}

/** The ambience beds (files in audio/ambience/, 24 s loops), one per place; music tracks of the places with none fade the bed out. */
export const BEDS = ["courtyard", "crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost", "scrapmoor", "scrapmoor_rain", "siege"];
/** The ambience bed for a place: its own (a region's id) or its theme's, when the file exists. */
export function bedFor(place: string, theme = ""): string {
  for (const n of [place, theme]) if (BEDS.includes(n)) return n;
  return "";
}
const FIRST_FADE = 4.0, FALL_CUT = 0.08, FALL_RETURN = 3.5, FALL_OVERLAP_MS = 1200;
const ECHO_REPEAT_MS = 140, ECHO_QUEUE = 12, TAIL_MS = 160, REPEAT_MS = 30;

/** The music bus's resting gain for the slider value (the curve, then the track trim): what a duck comes back to, whatever happens during it. */
export const MUSIC_TRIM = Math.pow(10, -10 / 20);
export const musicLevel = (music: number): number => music * music * MUSIC_TRIM;
/** How many decoded tracks (a track and its fight stem are two) stay in memory: a decoded track is about 20 MB, and a long session visits dozens. */
export const MUSIC_KEEP = 6;
/** Puts a decoded track last in the cache and drops the oldest ones past `keep`, never the playing track and its stem. */
export function trimTracks<T>(cache: Map<string, T>, key: string, buf: T, playing: string, keep = MUSIC_KEEP): void {
  cache.delete(key); cache.set(key, buf);
  for (const k of [...cache.keys()]) {
    if (cache.size <= keep) break;
    if (k === playing || k === `${playing}_fight` || k === key) continue;
    cache.delete(k);
  }
}

export class GameAudio {
  private ctx: AudioContext | null = null;
  private master!: GainNode;
  private sfxBus!: GainNode;
  private musicBus!: GainNode;
  private buffers = new Map<string, AudioBuffer>();
  private takes = new Map<string, number>();
  private bankBytes: ArrayBuffer | null = null;
  private music: { name: string; src: AudioBufferSourceNode; gain: GainNode } | null = null;
  private musicCache = new Map<string, AudioBuffer>();
  private lastPlayed = new Map<string, number>();
  private gate = new UiGate();
  /** The track asked for (it plays once sound is unlocked and its file is there), and the bed. */
  wanted = ""; wantedBed = ""; space = "";
  private fallUntil = 0; private afterFall = "";
  private sting: { src: AudioBufferSourceNode } | null = null;
  private fileCache = new Map<string, AudioBuffer>();
  private tune: { name: string; src: AudioBufferSourceNode; gain: GainNode } | null = null;
  private tuneSeen = 0;
  private lastEcho = new Map<string, number>();
  private echoes = 0;
  private lastTail = -1000; private lastTailVolume = 0;
  closed = false;
  private everPlayed = false;
  /**
   * Slider values 0..1. Defaults as in sound_player.gd: Master at half, music 45%, and the music always LOW under the effects
   * (MUSIC_TRIM_DB). Sliders follow loudness: the gain is the value squared (VOLUME_CURVE 2).
   */
  volumes = { master: 0.5, sfx: 0.9, music: 0.45, ambience: 0.6 };
  private ambienceBus!: GainNode;
  private ambience: { name: string; src: AudioBufferSourceNode; gain: GainNode } | null = null;
  private stem: { src: AudioBufferSourceNode; gain: GainNode } | null = null;
  private musicAsk = 0;
  private ambienceAsk = 0;
  private fighting = false;
  private fightUntil = 0;
  private dipGain!: GainNode;
  /** The listener, in sim px, so sounds pan and fade with distance. */
  listener: [number, number] = [0, 0];

  constructor(private base = "") {}

  /** Fetch the bank (can run before the gesture; decoding waits for the context). */
  async loadBank(url = "audio/sfx.bank"): Promise<void> {
    if (this.bankBytes) return;
    try {
      const r = await fetch(this.base + url);
      if (r.ok) this.bankBytes = await r.arrayBuffer();
    } catch { return; } // no network: the game plays on without effects rather than failing in the background
    if (this.ctx) this.decodeBank();
  }


  unlock(): void {
    // A view that ended (close) must not wake the sound again with a late first press: that would open one more audio context.
    if (this.closed) return;
    if (!this.ctx) {
      const AC = window.AudioContext ?? (window as any).webkitAudioContext;
      // No WebAudio (or the browser refuses another context): the game is silent, and a press is not an error.
      if (!AC) return;
      try { this.ctx = new AC(); } catch { this.ctx = null; return; }
      this.master = this.ctx.createGain();
      this.sfxBus = this.ctx.createGain();
      this.musicBus = this.ctx.createGain();
      this.ambienceBus = this.ctx.createGain();
      this.dipGain = this.ctx.createGain();
      this.sfxBus.connect(this.master);
      this.musicBus.connect(this.dipGain);
      this.ambienceBus.connect(this.dipGain);
      this.dipGain.connect(this.master);
      this.master.connect(this.ctx.destination);
      this.applyVolumes();
      if (this.bankBytes) this.decodeBank();
    }
    // "interrupted" is Safari's word for a call or an alarm that took the sound away: it needs the same resume.
    if (this.ctx.state !== "running" && this.ctx.state !== "closed" && !this.hidden) void this.ctx.resume().catch(() => {});
  }

  /** True while the sound plays (the browser let the context run). */
  get running(): boolean { return !!this.ctx && this.ctx.state === "running"; }
  private hidden = false;
  /** A hidden tab is silent (the game stands still there, so its music must too); it sounds again when shown. */
  setHidden(hidden: boolean): void {
    this.hidden = hidden;
    if (!this.ctx) return;
    if (hidden && this.ctx.state === "running") void this.ctx.suspend();
    else if (!hidden && this.ctx.state !== "running" && this.ctx.state !== "closed") void this.ctx.resume().catch(() => {});
  }

  setVolumes(v: Partial<typeof this.volumes>): void {
    Object.assign(this.volumes, v);
    this.applyVolumes();
  }
  private applyVolumes(): void {
    if (!this.ctx) return;
    const curve = (v: number) => v * v;
    this.master.gain.value = curve(this.volumes.master);
    this.sfxBus.gain.value = curve(this.volumes.sfx);
    // A duck in progress would come back to the old level: the schedule is dropped when the slider moves.
    this.musicBus.gain.cancelScheduledValues?.(this.ctx.currentTime);
    this.musicBus.gain.value = musicLevel(this.volumes.music); // MUSIC_TRIM_DB
    this.ambienceBus.gain.value = curve(this.volumes.ambience) * Math.pow(10, -12 / 20); // AMBIENCE_TRIM_DB
  }

  private decodeBank(): void {
    const buf = this.bankBytes;
    if (!buf || !this.ctx) return;
    let sounds: [string, number, Float32Array][] = [];
    try { sounds = parseBank(buf); } catch { /* a cut-off download: no effects, but the key press that woke the sound goes on */ }
    for (const [name, rate, samples] of sounds) {
      const ab = this.ctx.createBuffer(1, samples.length, rate);
      ab.copyToChannel(samples as Float32Array<ArrayBuffer>, 0);
      this.buffers.set(name, ab);
    }
    this.takes.clear();
  }

  has(name: string): boolean {
    return this.buffers.has(name);
  }
  names(): string[] {
    return [...this.buffers.keys()].sort();
  }

  private takeCount(name: string): number {
    let n = this.takes.get(name);
    if (n !== undefined) return n;
    n = 1;
    while (this.buffers.has(`${name}_${n + 1}`)) n++;
    this.takes.set(name, n);
    return n;
  }

  /** Plays a sound; `at` places it in the world (px), fading and panning relative to the listener. `delayMs` starts it later, `pitch` multiplies its rate. */
  play(name: string, at?: [number, number], gain = 1, pitch = 1, delayMs = 0): void {
    if (delayMs > 0) { setTimeout(() => this.play(name, at, gain, pitch), delayMs); return; }
    // The menu sounds have their rate limits (one sound a press, a calm ui_move): the same gate as sound_player.gd's ui_allowed.
    if (name.startsWith("ui_") && !this.gate.allowed(name, performance.now(), frameCount())) return;
    noteAudio("sfx", name, !!this.ctx && this.ctx.state === "running");
    if (!this.ctx || this.ctx.state !== "running") return;
    const count = this.takeCount(name);
    const pick = count > 1 ? 1 + Math.floor(Math.random() * count) : 1;
    const buf = this.buffers.get(pick === 1 ? name : `${name}_${pick}`);
    if (!buf || gain <= 0.01) return;
    // Do not stack the same sound inside one frame: a crowd of identical hits is loud, not louder.
    const now = this.ctx.currentTime;
    if (now - (this.lastPlayed.get(name) ?? -1) < REPEAT_MS / 1000) return;
    this.lastPlayed.set(name, now);
    this.start(buf, at, gain, pitch * (0.96 + Math.random() * 0.08), this.sfxBus);
    this.excite(name, buf, gain, pitch);
  }

  /** The window of a menu opened or closed this frame (the press that did it stays silent, and a Back of the same press is dropped). */
  windowOpened(): void { this.gate.markWindow(frameCount()); this.play("ui_open"); }
  windowClosed(): void { this.gate.markClosed(frameCount()); this.play("ui_close"); }
  /** A button's press, asked at the end of its frame: silent when the press opened or closed a window. */
  select(frame = frameCount(), sound = "ui_select", volume = 1, at = performance.now()): void { if (this.gate.selectAllowed(frame, at)) this.play(sound, undefined, volume); }

  private start(buf: AudioBuffer, at: [number, number] | undefined, gain: number, rate: number, bus: AudioNode, when = 0): void {
    const ctx = this.ctx!;
    const src = ctx.createBufferSource();
    src.buffer = buf;
    src.playbackRate.value = rate;
    const g = ctx.createGain();
    g.gain.value = gain;
    let node: AudioNode = g;
    src.connect(g);
    if (at) {
      const dx = at[0] - this.listener[0], dy = at[1] - this.listener[1];
      g.gain.value = gain * Math.max(0.15, 1 - Math.hypot(dx, dy) / 900);
      const pan = ctx.createStereoPanner();
      pan.pan.value = Math.max(-0.8, Math.min(0.8, dx / 700));
      g.connect(pan);
      node = pan;
    }
    node.connect(bus);
    src.start(when || 0);
  }

  /** The space of the place answers a sound: its echoes come back later and quieter and a baked tail of the room starts under it (SoundPlayer._excite). */
  private excite(name: string, buf: AudioBuffer, volume: number, pitch: number): void {
    if (!this.space || !this.ctx) return;
    const p = spacePlan(this.space, name, volume);
    const now = performance.now();
    if (p.echoes.length && now - (this.lastEcho.get(name) ?? -1000) >= ECHO_REPEAT_MS) {
      this.lastEcho.set(name, now);
      for (const [ms, vol] of p.echoes) {
        if (this.echoes >= ECHO_QUEUE) break;
        if (vol <= 0.01) continue;
        this.echoes++;
        setTimeout(() => { this.echoes--; if (this.ctx && this.ctx.state === "running") this.start(buf, undefined, vol, pitch, this.sfxBus); }, ms);
      }
    }
    if (p.tail && (now - this.lastTail >= TAIL_MS || p.tailVolume > this.lastTailVolume * 1.5)) {
      this.lastTail = now; this.lastTailVolume = p.tailVolume;
      noteAudio("space", p.tail);
      void this.file(`audio/space/${p.tail}.ogg`).then((b) => { if (b && this.ctx && this.ctx.state === "running") this.start(b, undefined, p.tailVolume, 1, this.sfxBus); });
    }
  }

  /** A decoded file from the site (a tail, a sting, a tune), fetched once. Never throws: a missing file is silence. */
  private async file(url: string): Promise<AudioBuffer | null> {
    const hit = this.fileCache.get(url);
    if (hit) return hit;
    if (!this.ctx) return null;
    try {
      const r = await fetch(this.base + url);
      if (!r.ok) return null;
      const b = await this.ctx.decodeAudioData(await r.arrayBuffer());
      this.fileCache.set(url, b);
      return b;
    } catch { return null; }
  }

  /** A boss fell: the music is cut at once, `stingName` (a file in audio/theme/: a bar of silence, one toll, a tune) plays alone, and the track that was
   *  playing (or the one asked for meanwhile) comes back after it over FALL_RETURN seconds. */
  async playFall(stingName: string): Promise<void> {
    if (!stingName) return;
    noteAudio("fall", stingName, !!this.ctx);
    if (!this.ctx) return;
    const b = await this.file(`audio/theme/${stingName}.ogg`);
    if (!b || !this.ctx) return;
    const back = this.fallUntil > 0 ? this.afterFall : this.wanted;
    this.stopMusic(FALL_CUT, false);
    this.afterFall = back;
    this.sting?.src.stop?.();
    const src = this.ctx.createBufferSource();
    src.buffer = b;
    src.connect(this.musicBus);
    src.start();
    this.sting = { src };
    const ms = Math.max(b.duration * 1000 - FALL_OVERLAP_MS, 1);
    this.fallUntil = performance.now() + ms;
    setTimeout(() => {
      if (!this.fallUntil || performance.now() < this.fallUntil - 5) return;
      this.fallUntil = 0;
      const t = this.afterFall; this.afterFall = "";
      if (t) void this.playMusic(t, undefined, FALL_RETURN);
    }, ms);
  }

  /** A tune somebody plays in the world (audio/theme/<name>.ogg, looping), heard at `volume` (0..1, by how far its player is). A scene calls it every
   *  step while the tune should sound; "" or 0 stops it, and so does not asking any more (400 ms). */
  playTune(name: string, volume: number): void {
    if (!this.ctx) return;
    if (!name || volume <= 0.01) {
      if (this.tune) { const t = this.tune; this.tune = null; t.gain.gain.linearRampToValueAtTime(0, this.ctx.currentTime + 0.1); setTimeout(() => { try { t.src.stop(); } catch { /* stopped */ } }, 150); }
      return;
    }
    this.tuneSeen = performance.now();
    if (this.tune?.name !== name) {
      if (this.tune) { try { this.tune.src.stop(); } catch { /* stopped */ } this.tune = null; }
      noteAudio("tune", name);
      const mine = { name, src: null as unknown as AudioBufferSourceNode, gain: this.ctx.createGain() };
      this.tune = mine; // taken at once, so a second ask while the file loads does not start it twice
      void this.file(`audio/theme/${name}.ogg`).then((b) => {
        if (!b || !this.ctx || this.tune !== mine) return;
        const src = this.ctx.createBufferSource(); src.buffer = b; src.loop = true;
        src.connect(mine.gain).connect(this.musicBus); src.start();
        mine.src = src;
      });
    }
    if (this.tune) this.tune.gain.gain.value = volume;
  }
  /** Called every frame: a tune its scene stopped asking for stops. */
  tickTune(): void { if (this.tune && performance.now() - this.tuneSeen > 400) this.playTune("", 0); }

  /** The music steps back for `seconds` (a jingle plays over it) and comes back over 0.8 s. */
  duckMusic(seconds: number, toDb = -14): void {
    noteAudio("duck", String(seconds));
    if (!this.ctx) return;
    // The resting level, never the gain as it is now: a second duck during the first would otherwise come back to the ducked level for good.
    const t = this.ctx.currentTime, p = this.musicBus.gain, v = musicLevel(this.volumes.music);
    p.cancelScheduledValues(t);
    p.setValueAtTime(v, t);
    p.linearRampToValueAtTime(v * Math.pow(10, toDb / 20), t + 0.15);
    p.setValueAtTime(v * Math.pow(10, toDb / 20), t + 0.15 + seconds);
    p.linearRampToValueAtTime(v, t + 0.15 + seconds + 0.8);
  }

  /** One cue of the SoundDirector: a sound at a place, with its own volume, pitch, delay and start offset. */
  playCue(c: { sound: string; pos: [number, number]; volume: number; pitch: number; delay_ms?: number; from_ms?: number; dip?: number }): void {
    if (!this.ctx || this.ctx.state !== "running") return;
    const buf = this.buffers.get(c.sound);
    const pick = buf ? c.sound : (() => { const n = this.takeCount(c.sound); return n > 1 ? `${c.sound}_${1 + Math.floor(Math.random() * n)}` : c.sound; })();
    const b = this.buffers.get(pick) ?? buf;
    if (!b) return;
    const src = this.ctx.createBufferSource();
    src.buffer = b;
    src.playbackRate.value = c.pitch;
    const g = this.ctx.createGain();
    const dx = c.pos[0] / 100 - this.listener[0], dy = c.pos[1] / 100 - this.listener[1];
    g.gain.value = c.volume * Math.max(0.15, 1 - Math.hypot(dx, dy) / 900);
    const pan = this.ctx.createStereoPanner();
    pan.pan.value = Math.max(-0.8, Math.min(0.8, dx / 700));
    src.connect(g).connect(pan).connect(this.sfxBus);
    const when = this.ctx.currentTime + (c.delay_ms ?? 0) / 1000;
    src.start(when, (c.from_ms ?? 0) / 1000);
    if (c.dip) this.dip(c.dip);
    this.excite(c.sound, b, c.volume, c.pitch);
  }

  /** The music and the ambience step back for `seconds` (a heavy blow comes), so it lands in a pocket of quiet. */
  dip(seconds: number): void {
    if (!this.ctx) return;
    const t = this.ctx.currentTime, p = this.dipGain.gain;
    p.cancelScheduledValues(t);
    p.setValueAtTime(p.value, t);
    p.linearRampToValueAtTime(Math.pow(10, -6 / 20), t + 0.12);
    p.linearRampToValueAtTime(1, t + 0.12 + seconds + 0.7);
  }

  /** Told by the view each step blows land or a monster swings near the player: the fight stem of the track comes in. */
  setFighting(on: boolean): void {
    if (on) this.fightUntil = performance.now() + 6000;
    const now = performance.now();
    const want = on || now < this.fightUntil;
    if (want === this.fighting || !this.ctx || !this.stem) { if (want !== this.fighting) this.fighting = want; return; }
    this.fighting = want;
    const t = this.ctx.currentTime;
    this.stem.gain.gain.cancelScheduledValues(t);
    this.stem.gain.gain.linearRampToValueAtTime(want ? 1 : 0, t + (want ? 0.7 : 5));
  }
  /** Call every frame with no hits: lets the stem leave 6 s after the last sign of a fight. */
  tickFight(): void { if (this.fighting && performance.now() >= this.fightUntil) this.setFighting(false); }

  /** A 24 s ambience bed (audio/ambience/<name>.ogg), one per place; "" fades it out. Its place's space (echoes, tails) follows it. */
  async playAmbience(name: string, fade = 2.5): Promise<void> {
    if (!BEDS.includes(name)) { this.stopAmbience(fade); return; }
    this.wantedBed = name;
    noteAudio("ambience", name, !!this.ctx);
    if (!this.ctx || this.ambience?.name === name) return;
    const ask = ++this.ambienceAsk;
    const buf = await this.file(`audio/ambience/${name}.ogg`);
    if (!buf || ask !== this.ambienceAsk || !this.ctx) return;
    const t = this.ctx.currentTime;
    if (this.ambience) { this.ambience.gain.gain.linearRampToValueAtTime(0, t + fade); const o = this.ambience.src; setTimeout(() => { try { o.stop(); } catch { /* stopped */ } }, fade * 1000 + 100); }
    const src = this.ctx.createBufferSource();
    src.buffer = buf; src.loop = true;
    const gain = this.ctx.createGain();
    gain.gain.value = 0; gain.gain.linearRampToValueAtTime(1, t + fade);
    src.connect(gain).connect(this.ambienceBus);
    src.start();
    this.ambience = { name, src, gain };
  }
  stopAmbience(fade = 2): void {
    this.wantedBed = "";
    this.ambienceAsk++;
    if (!this.ambience || !this.ctx) return;
    noteAudio("ambience", "");
    const a = this.ambience;
    this.ambience = null;
    a.gain.gain.linearRampToValueAtTime(0, this.ctx.currentTime + fade);
    setTimeout(() => { try { a.src.stop(); } catch { /* stopped */ } }, fade * 1000 + 100);
  }
  get currentAmbience(): string { return this.wantedBed; }

  /** Loops a music track, crossfading from the one that plays. */
  async playMusic(name: string, url = `audio/music/${name}.ogg`, fade?: number): Promise<void> {
    noteAudio("music", name, !!this.ctx);
    // A boss just fell: the sting plays alone, this track comes in after it.
    if (this.fallUntil > 0 && name !== this.afterFall) { this.afterFall = name; this.wanted = name; return; }
    this.wanted = name;
    if (!this.ctx) return;
    // The newest ask wins: a track still loading when the scene changes again must not start under the new one.
    const ask = ++this.musicAsk;
    if (this.music?.name === name) return;
    let buf = this.musicCache.get(name);
    if (buf) trimTracks(this.musicCache, name, buf, this.music?.name ?? ""); // used again: the newest
    else {
      const r = await fetch(this.base + url);
      if (!r.ok) return;
      buf = await this.ctx.decodeAudioData(await r.arrayBuffer());
      trimTracks(this.musicCache, name, buf, this.music?.name ?? "");
    }
    // The adaptive stem (<track>_fight.ogg: war drums and bass, exactly as long): silent until a fight is on.
    let stemBuf = this.musicCache.get(`${name}_fight`);
    if (!stemBuf) {
      try {
        const r2 = await fetch(`${this.base}audio/music/${name}_fight.ogg`);
        if (r2.ok) { stemBuf = await this.ctx.decodeAudioData(await r2.arrayBuffer()); trimTracks(this.musicCache, `${name}_fight`, stemBuf, this.music?.name ?? ""); }
      } catch { /* none */ }
    }
    if (ask !== this.musicAsk || !this.ctx) return;
    const t = this.ctx.currentTime;
    // The first track of a session comes in slowly, so the first press never starts music at full level.
    const fadeIn = fade ?? (this.music || this.everPlayed ? 1.5 : FIRST_FADE);
    this.everPlayed = true;
    if (this.stem) { const o = this.stem.src; this.stem.gain.gain.linearRampToValueAtTime(0, t + 1.5); setTimeout(() => { try { o.stop(); } catch { /* stopped */ } }, 1600); this.stem = null; }
    if (this.music) {
      this.music.gain.gain.linearRampToValueAtTime(0, t + 1.5);
      const old = this.music.src;
      setTimeout(() => { try { old.stop(); } catch { /* already stopped */ } }, 1600);
    }
    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    src.loop = true;
    const gain = this.ctx.createGain();
    gain.gain.value = 0;
    gain.gain.linearRampToValueAtTime(1, t + fadeIn);
    src.connect(gain).connect(this.musicBus);
    src.start(t + 0.05);
    this.music = { name, src, gain };
    if (stemBuf) {
      const ss = this.ctx.createBufferSource();
      ss.buffer = stemBuf; ss.loop = true;
      const sg = this.ctx.createGain();
      sg.gain.value = this.fighting ? 1 : 0;
      ss.connect(sg).connect(this.musicBus);
      ss.start(t + 0.05);
      this.stem = { src: ss, gain: sg };
    }
  }

  /** Ends the sound for good (a view that is torn down): the browser allows only a few audio contexts per page. */
  close(): void {
    this.closed = true;
    this.musicAsk++; this.ambienceAsk++;
    const ctx = this.ctx;
    this.ctx = null; this.music = null; this.stem = null; this.ambience = null;
    try { void ctx?.close(); } catch { /* closed */ }
  }

  stopMusic(fade = 1, forget = true): void {
    this.musicAsk++;
    if (forget) { this.wanted = ""; this.afterFall = ""; this.fallUntil = 0; }
    if (this.stem && this.ctx) { const o = this.stem.src; this.stem.gain.gain.linearRampToValueAtTime(0, this.ctx.currentTime + fade); setTimeout(() => { try { o.stop(); } catch { /* stopped */ } }, fade * 1000 + 100); this.stem = null; }
    if (!this.music || !this.ctx) return;
    const m = this.music;
    m.gain.gain.linearRampToValueAtTime(0, this.ctx.currentTime + fade);
    setTimeout(() => { try { m.src.stop(); } catch { /* stopped */ } }, fade * 1000 + 100);
    this.music = null;
  }
}

/**
 * Wakes the sound on a press, for the whole life of the page. iPhone and iPad only let a sound start from the end of a touch (touchend, click) and
 * not from the start of one, and take the sound away again after a call or the app in the background (it needs a new press then). So every kind of press
 * is listened to (captured, so a card that stops the event still counts) and each one asks the sound to run again while it does not. `first` runs once.
 */
export function wakeOnPress(audio: GameAudio, first?: () => void): () => void {
  let done = false;
  const wake = () => {
    if (audio.closed) return;
    audio.unlock();
    if (!done) { done = true; first?.(); }
  };
  const kinds = ["keydown", "pointerdown", "pointerup", "touchend", "click"];
  for (const k of kinds) window.addEventListener(k, wake, { capture: true, passive: true });
  return () => { for (const k of kinds) window.removeEventListener(k, wake, { capture: true } as EventListenerOptions); };
}

let page: GameAudio | null = null;
/** The page's one GameAudio (a page keeps one sound: the browser allows a few audio contexts, and the menus, the shell and the online view all talk to it). */
export function pageAudio(): GameAudio {
  if (!page || page.closed) page = new GameAudio();
  return page;
}
