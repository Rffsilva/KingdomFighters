// What the Open World sounds like: a port of the sound half of scripts/game/world.gd (_read_events, _boss_music, _boss_beaten, _setup_ambience):
// the jingles, the boss mechanics' warnings by ear (WorldCues), the field bosses' and the gods' phase tracks, the fall sting, the land's bed and space.
// View side only: the runner reports events, nothing here changes a rule.
import { bedFor } from "../client/audio";
import { fall, sfx } from "../client/sfx";
import { campTune, landOf, sting, trackNames } from "../client/sound_score";
import { spaceForRegion } from "../client/sound_space";
import { cue, phaseCue, wokeCue } from "../client/world_cues";

const TRACKS = new Set(trackNames());
const plain = (e: any): Record<string, any> => { const o: Record<string, any> = {}; for (const k of e.keys()) o[String(k)] = e.get(k); return o; };
const ids = (d: any): string => String(d?.id ?? "");

export class WorldSounds {
  /** The track now asked for (the region's, a field boss's or a god phase's own). */
  music: string;
  readonly bed: string;
  readonly space: string;
  constructor(private region: any, private map: any, private runner: any, private me: number, private sim: any, private units: number) {
    this.music = String(region.music || "scrapmoor");
    this.bed = bedFor(String(region.id), String(region.theme ?? ""));
    this.space = spaceForRegion(String(region.id), region.god != null);
    if (region.god != null) {
      // The god is awake from the first tick: its own track, when it has one.
      const unit = String(region.god.unit).replace(String(region.unit_prefix ?? ""), "");
      const t = String(region.boss_music.$get(unit, ""));
      if (t && TRACKS.has(t)) this.music = t;
    }
  }
  /** The region's camp tune a musician plays (the Godot world's life is not drawn here, so nobody plays it): kept for the day it is. */
  get campTune(): string { return campTune(landOf(String(this.region.music))); }

  private listener(): [number, number] { const p = this.sim.fighters[this.me].pos; return [p.x / this.units, p.y / this.units]; }
  private first(list: any): void { for (const t of list) if (TRACKS.has(String(t))) { this.music = String(t); return; } }
  private bossMusic(camp: any): void {
    if (!camp.$has("boss")) return;
    const t = String(this.region.boss_music.$get(camp.get("boss"), ""));
    if (t && TRACKS.has(t)) this.music = t;
  }

  /** One runner event. */
  read(ev: any): void {
    const e = plain(ev), t = String(e.type);
    const w = cue({ ...e, type: t, pos: e.pos ? { x: Number(e.pos.x), y: Number(e.pos.y) } : null }, this.listener());
    if (w) sfx(w.sound, w.volume, w.pitch);
    if (e.music) this.first(e.music);
    const region = this.region, map = this.map;
    switch (t) {
      case "camp_woke": {
        sfx("jingle_fight");
        const camp = this.runner.camps[e.camp], field = camp.get("field");
        const wc = field ? wokeCue(ids(field), Number(field.song ?? 0)) : null;
        if (wc) sfx(wc.sound, wc.volume, wc.pitch);
        const own = String(region.boss_music.$get(map.camps[e.camp].get("boss"), ""));
        if (own && TRACKS.has(own)) this.music = own;
        this.bossMusic(map.camps[e.camp]);
        break;
      }
      case "camp_cleared": case "camp_reset":
        if (t === "camp_cleared" && !map.camps[e.camp].$has("boss")) sfx("jingle_round_win"); // (a boss's camp has its own ending: the sting)
        if (map.camps[e.camp].$has("boss") && !map.arena) this.music = String(region.music);
        break;
      case "boss_beaten": {
        // The killing blow: the music is cut, one toll, then the sting; a god's fall is the family's tune whole, a field boss's the god's theme as far as the braziers have won it.
        const land = landOf(String(region.music));
        fall(sting(land, !!map.arena, map.arena ? 0 : Number(this.runner.braziers_lit())));
        this.music = String(region.music);
        break;
      }
      case "patrol_spotted": case "ambush": sfx("jingle_fight"); break;
      case "jam": sfx("gate_open", 0.8); break;
      case "restock": if (e.fighter === this.me) sfx("quartermaster"); break;
      case "phase_start": {
        const pc = phaseCue(ids(region.god), Number(e.phase));
        if (pc) sfx(pc.sound, pc.volume, pc.pitch); else sfx("jingle_fight");
        if (region.god.phase_music.$size() >= Number(e.phase)) this.music = String(region.god.phase_music[Number(e.phase) - 1]);
        break;
      }
      case "fell": if (!map.arena) sfx("jingle_defeat"); break;
    }
  }
}
