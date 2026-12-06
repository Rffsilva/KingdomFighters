// The battlefield's look, shared by the solo Battles mode and the online siege: the lanes, forecourt, walls and gate as the area, the gate arch, torches and drums
// as props, and the view's tweaks (zoom, the gate shown as a boss bar).
import type { Snapshot } from "../client/contract";
import { hashCell } from "./world_paint";
import { visibleSnapshot } from "./mode_kit";

const k255 = (v: number) => Math.round(Math.min(1, v / 0.72) * 255);
const tint = (r: number, g: number, b: number, m = 1) => (Math.min(255, Math.round(k255(r) * m)) << 16) | (Math.min(255, Math.round(k255(g) * m)) << 8) | Math.min(255, Math.round(k255(b) * m));


export function battleArea(battle: any, run: any, config: any): any {
    const b = battle, hx = b.field_half_x_px, hy = b.field_half_y_px, gateY = b.gate_y_px;
    const laneXs = Array.from({ length: b.lanes }, (_, l) => run.lane_x(l));
    const walls = (config.walls as any[]).map((r) => ({ x: r.position.x, y: r.position.y, w: r.size.x, h: r.size.y, height: 70 }));
    const textures = ["moss", "mud"].flatMap((k) => Array.from({ length: k === "moss" ? 8 : 8 }, (_, i) => `terrain/ground_${k}_${i}`)).concat(["terrain/floor_cobble_0", "terrain/floor_cobble_1", "terrain/floor_cobble_2", "terrain/floor_cobble_3"]);
    return {
      key: `battle:${b.field_half_x_px}`, halfWidth: hx + 420, halfHeight: hy + 200, theme: "plain", ambient: 0.9, floorTiles: [], floorTint: 0xffffff, walls, groundTextures: textures,
      ground: {
        cell: 64,
        at: (cx: number, cy: number) => {
          const x = (cx + 0.5) * 64, y = (cy + 0.5) * 64, h = hashCell(cx, cy);
          if (x < -hx || x > hx || y < -hy || y > hy) return { tex: "terrain/ground_moss_0", tint: 0x0b0d08 };
          const v = 0.92 + ((h >>> 8) % 100) / 100 * 0.16;
          if (y < gateY + 360 && y > gateY - 40) return { tex: `terrain/floor_cobble_${(h >>> 16) % 4}`, tint: tint(0.34, 0.31, 0.27, v) };
          const road = laneXs.some((lx: number) => Math.abs(x - lx) < 70);
          if (road) return { tex: `terrain/ground_mud_${(h >>> 16) % 8}`, tint: tint(0.34, 0.27, 0.2, v) };
          return { tex: `terrain/ground_moss_${(h >>> 16) % 8}`, tint: tint(0.27, 0.34, 0.21, v) };
        },
      },
    };

}

export function battleProps(battle: any, run: any): any[] {
    const b = battle, gy = b.gate_y_px;
    const props: any[] = [];
    let id = 1;
    props.push({ id: id++, x: 0, y: (gy + 30) * 100, texture: "terrain/prop_gate_arch", tint: 0xbfb6a8, scale: 1.3, shadow: true, anchor: [0.5, 0.95] });
    // The portcullis hangs in the arch while the gate holds; the more it is battered, the darker and lower it is, and at zero it is torn away.
    const left = Math.max(0, Math.min(1, Number(run.gate_milli) / Math.max(1, Number(run.gate_max) * 1000)));
    if (left > 0) props.push({ id: id++, x: 0, y: (gy + 31) * 100, texture: "terrain/prop_portcullis", tint: left > 0.5 ? 0xffffff : left > 0.25 ? 0xd8a080 : 0xb06040, scale: 1.7, shadow: false, anchor: [0.5, 0.95] });
    for (const dx of [-b.wall_gate_gap_px - 90, b.wall_gate_gap_px + 90]) props.push({ id: id++, x: dx * 100, y: (gy + 30) * 100, texture: "terrain/prop_torch", scale: 1.3, shadow: true, anchor: [0.5, 0.95], light: { radius: 240, color: 0xffa840, intensity: 1 } });
    for (let l = 0; l < b.lanes; l++) { const lx = run.lane_x(l); props.push({ id: id++, x: lx * 100, y: (b.spawn_y_px + 160) * 100, texture: "terrain/prop_war_drum", scale: 0.9, shadow: true, anchor: [0.5, 0.9] }); props.push({ id: id++, x: (lx + 90) * 100, y: (b.spawn_y_px + 200) * 100, texture: "terrain/prop_torch", scale: 1, shadow: true, anchor: [0.5, 0.95], light: { radius: 200, color: 0xff6030, intensity: 0.8 } }); }
    return props;
}

/** The built snapshot as the siege shows it: nearby fighters only, wider zoom, the gate as the boss bar. */
export function battleView(built: Snapshot, sim: any, run: any, seat = 0): Snapshot {
    let s = visibleSnapshot(built, sim, seat, 3000);
    s = { ...s, zoom: 0.85, fighters: s.fighters.filter((f) => f.id !== run.gate) };
    if (s.hud) s = { ...s, hud: { ...s.hud, party: s.hud.party?.filter((m) => m.name !== "The Gate" && m.maxHp !== run.gate_max), boss: { name: "The Gate", hp: Math.ceil(run.gate_milli / 1000), maxHp: run.gate_max, poise: 0 } } };
    return s;
}
