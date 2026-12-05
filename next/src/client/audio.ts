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
  volumes = { master: 0.8, sfx: 0.9, music: 0.35 };
  /** The listener, in sim px, so sounds pan and fade with distance. */
  listener: [number, number] = [0, 0];

  constructor(private base = "") {}

  /** Fetch the bank (can run before the gesture; decoding waits for the context). */
  async loadBank(url = "audio/sfx.bank"): Promise<void> {
    const r = await fetch(this.base + url);
    if (r.ok) this.bankBytes = await r.arrayBuffer();
    if (this.ctx) this.decodeBank();
  }

  unlock(): void {
    if (!this.ctx) {
      const AC = window.AudioContext ?? (window as any).webkitAudioContext;
      this.ctx = new AC();
      this.master = this.ctx.createGain();
      this.sfxBus = this.ctx.createGain();
      this.musicBus = this.ctx.createGain();
      this.sfxBus.connect(this.master);
      this.musicBus.connect(this.master);
      this.master.connect(this.ctx.destination);
      this.applyVolumes();
      if (this.bankBytes) this.decodeBank();
    }
    if (this.ctx.state === "suspended") void this.ctx.resume();
  }

  setVolumes(v: Partial<typeof this.volumes>): void {
    Object.assign(this.volumes, v);
    this.applyVolumes();
  }
  private applyVolumes(): void {
    if (!this.ctx) return;
    this.master.gain.value = this.volumes.master;
    this.sfxBus.gain.value = this.volumes.sfx;
    this.musicBus.gain.value = this.volumes.music;
  }

  private decodeBank(): void {
    const buf = this.bankBytes;
    if (!buf || !this.ctx) return;
    for (const [name, rate, samples] of parseBank(buf)) {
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

  /** Loops a music track, crossfading from the one that plays. */
  async playMusic(name: string, url = `audio/music/${name}.ogg`): Promise<void> {
    if (!this.ctx) return;
    if (this.music?.name === name) return;
    let buf = this.musicCache.get(name);
    if (!buf) {
      const r = await fetch(this.base + url);
      if (!r.ok) return;
      buf = await this.ctx.decodeAudioData(await r.arrayBuffer());
      this.musicCache.set(name, buf);
    }
    const t = this.ctx.currentTime;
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
    src.start();
    this.music = { name, src, gain };
  }

  stopMusic(): void {
    if (!this.music || !this.ctx) return;
    const m = this.music;
    m.gain.gain.linearRampToValueAtTime(0, this.ctx.currentTime + 1);
    setTimeout(() => { try { m.src.stop(); } catch { /* stopped */ } }, 1100);
    this.music = null;
  }
}
