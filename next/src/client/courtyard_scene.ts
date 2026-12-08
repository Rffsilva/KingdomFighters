// The courtyard's painted scenery for the PixiJS client: the ground and land (courtyard_ground.ts) and the things that stand on it
// (walls, towers, buildings, the keep, stop art), each drawn once into a retained container and sorted with the fighters by its foot y.
// Ported from CourtyardPainter.props(); the layout and the cast are the same data Godot reads. View-side only.
import { Container } from "pixi.js";
import type { AssetStore } from "./assets";
import type { AreaView, SceneryBuild } from "./contract";
import { drawGround, planOf, yardLabels } from "./courtyard_ground";
import { Layer } from "./courtyard_kit";
import { buildCastle } from "./courtyard_castle";
import { Parts } from "./courtyard_parts";
import { workOverlay } from "./courtyard_work_view";
import { buildStops, STOP_ART } from "./courtyard_stops";
import { growthProps } from "./courtyard_growth";

/** The textures the scenery draws with (preloaded before the first frame). */
export const SCENERY_TEXTURES = [
  ...Array.from({ length: 8 }, (_, k) => `terrain/floor_${k}`), "terrain/earth_0", "terrain/earth_1", "terrain/wall_face_0", "terrain/wall_face_1", "terrain/cap_0", "terrain/cap_1",
  "castle/throne_long", "castle/brazier", "castle/lectern", "terrain/prop_gate_arch", "terrain/prop_grille", "terrain/chest_closed", "terrain/prop_weapon_rack", "terrain/prop_armor_stand", "terrain/prop_round_shield", "terrain/prop_portcullis", "terrain/prop_crossed_swords", "terrain/prop_torch", "terrain/prop_lantern", "terrain/prop_well_ring", "terrain/prop_vines_0", "terrain/prop_vines_1",
  "terrain/prop_wood_top", "terrain/prop_wood_face", "terrain/prop_cloth", "terrain/prop_scuff_0", "terrain/prop_scuff_1", "terrain/prop_weeds", "terrain/prop_moss", "terrain/prop_flowers",
];

export function courtyardScenery(layout: any): NonNullable<AreaView["scenery"]> {
  return {
    build(assets: AssetStore): SceneryBuild {
      const pl = planOf(layout);
      const ground = new Container();
      ground.addChild(drawGround(pl, assets).root, yardLabels(pl));
      const props: SceneryBuild["props"] = [], parts = new Parts();
      const add = (y: number, draw: (L: Layer) => void) => { const L = new Layer(assets); draw(L); props.push({ y, node: L.root }); };
      buildCastle(layout, parts, add, { openWorldOpen: !!layout.open_world_open });
      buildStops(layout, parts, add);
      props.push(...growthProps(layout, parts, assets));
      // What was painted, for Hal and the tests (view-side, read-only).
      const ids = new Set<string>((layout.spots?.() ?? []).map((s: any) => String(s.get("id"))));
      (globalThis as any).__courtyardFacts = { towers: parts.towers, moat: pl.outline.length > 2, keep: pl.keep.w > 0, props: props.length, stopArt: STOP_ART.filter((id) => ids.has(id)) };
      const work = workOverlay();
      props.push({ y: 1e6, node: work.node });
      return { ground, props, tick: (t) => { parts.tick(t); work.tick(); } };
    },
  };
}
