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
    try {
      const r = await fetch(this.base + url);
      if (r.ok) this.bankBytes = await r.arrayBuffer();
    } catch { return; } // no network: the game plays on without effects rather than failing in the background
    if (this.ctx) this.decodeBank();
  }

  private closed = false;

  unlock(): void {
    // A view that ended (close) must not wake the sound again with a late first press: that would open one more audio context.
    if (this.closed) return;
    if (!this.ctx) {
      const AC = window.AudioContext ?? (window as any).webkitAudioContext;
      this.ctx = new AC();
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
    this.musicBus.gain.value = curve(this.volumes.music) * Math.pow(10, -10 / 20); // MUSIC_TRIM_DB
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

  /** Plays a sound; `at` places it in the world (px), fading and panning relative to the listener. */
  play(name: string, at?: [number, number], gain = 1): void {
    if (!this.ctx || this.ctx.state !== "running") return;
    const count = this.takeCount(name);
    const pick = count > 1 ? 1 + Math.floor(Math.random() * count) : 1;
    const buf = this.buffers.get(pick === 1 ? name : `${name}_${pick}`);
    if (!buf) return;
    // Do not stack the same sound inside one frame: a crowd of identical hits is loud, not louder.
    const now = this.ctx.currentTime;
    if (now - (this.lastPlayed.get(name) ?? -1) < 0.03) return;
    this.lastPlayed.set(name, now);
    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    src.playbackRate.value = 0.96 + Math.random() * 0.08;
    const g = this.ctx.createGain();
    g.gain.value = gain;
    let node: AudioNode = g;
    src.connect(g);
    if (at) {
      const dx = at[0] - this.listener[0], dy = at[1] - this.listener[1];
      const dist = Math.hypot(dx, dy);
      g.gain.value = gain * Math.max(0.15, 1 - dist / 900);
      const pan = this.ctx.createStereoPanner();
      pan.pan.value = Math.max(-0.8, Math.min(0.8, dx / 700));
      g.connect(pan);
      node = pan;
    }
    node.connect(this.sfxBus);
    src.start();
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

  /** A 24 s ambience bed (audio/ambience/<name>.ogg), one per place. */
  async playAmbience(name: string): Promise<void> {
    if (!this.ctx || this.ambience?.name === name) return;
    const ask = ++this.ambienceAsk;
    const r = await fetch(`${this.base}audio/ambience/${name}.ogg`);
    if (!r.ok) return;
    const buf = await this.ctx.decodeAudioData(await r.arrayBuffer());
    if (ask !== this.ambienceAsk) return;
    const t = this.ctx.currentTime;
    if (this.ambience) { this.ambience.gain.gain.linearRampToValueAtTime(0, t + 2); const o = this.ambience.src; setTimeout(() => { try { o.stop(); } catch { /* stopped */ } }, 2100); }
    const src = this.ctx.createBufferSource();
    src.buffer = buf; src.loop = true;
    const gain = this.ctx.createGain();
    gain.gain.value = 0; gain.gain.linearRampToValueAtTime(1, t + 2);
    src.connect(gain).connect(this.ambienceBus);
    src.start();
    this.ambience = { name, src, gain };
  }

  /** Loops a music track, crossfading from the one that plays. */
  async playMusic(name: string, url = `audio/music/${name}.ogg`): Promise<void> {
    if (!this.ctx) return;
    // The newest ask wins: a track still loading when the scene changes again must not start under the new one.
    const ask = ++this.musicAsk;
    if (this.music?.name === name) return;
    let buf = this.musicCache.get(name);
    if (!buf) {
      const r = await fetch(this.base + url);
      if (!r.ok) return;
      buf = await this.ctx.decodeAudioData(await r.arrayBuffer());
      this.musicCache.set(name, buf);
    }
    // The adaptive stem (<track>_fight.ogg: war drums and bass, exactly as long): silent until a fight is on.
    let stemBuf = this.musicCache.get(`${name}_fight`);
    if (!stemBuf) {
      try {
        const r2 = await fetch(`${this.base}audio/music/${name}_fight.ogg`);
        if (r2.ok) { stemBuf = await this.ctx.decodeAudioData(await r2.arrayBuffer()); this.musicCache.set(`${name}_fight`, stemBuf); }
      } catch { /* none */ }
    }
    if (ask !== this.musicAsk || !this.ctx) return;
    const t = this.ctx.currentTime;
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
    gain.gain.linearRampToValueAtTime(1, t + 1.5);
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

  stopMusic(): void {
    this.musicAsk++;
    if (this.stem && this.ctx) { const o = this.stem.src; this.stem.gain.gain.linearRampToValueAtTime(0, this.ctx.currentTime + 1); setTimeout(() => { try { o.stop(); } catch { /* stopped */ } }, 1100); this.stem = null; }
    if (!this.music || !this.ctx) return;
    const m = this.music;
    m.gain.gain.linearRampToValueAtTime(0, this.ctx.currentTime + 1);
    setTimeout(() => { try { m.src.stop(); } catch { /* stopped */ } }, 1100);
    this.music = null;
  }
}
