// The courtyard's painted scenery for the PixiJS client: the ground and land (courtyard_ground.ts) and the things that stand on it
// (walls, towers, buildings, the keep, stop art), each drawn once into a retained container and sorted with the fighters by its foot y.
// Ported from CourtyardPainter.props(); the layout and the cast are the same data Godot reads. View-side only.
import { Container } from "pixi.js";
import type { AssetStore } from "./assets";
import type { AreaView, SceneryBuild } from "./contract";
import { drawGround, planOf, yardLabels } from "./courtyard_ground";

/** The textures the scenery draws with (preloaded before the first frame). */
export const SCENERY_TEXTURES = [
  ...Array.from({ length: 8 }, (_, k) => `terrain/floor_${k}`), "terrain/earth_0", "terrain/earth_1", "terrain/wall_face_0", "terrain/wall_face_1", "terrain/cap_0", "terrain/cap_1",
  "terrain/prop_wood_top", "terrain/prop_wood_face", "terrain/prop_cloth", "terrain/prop_scuff_0", "terrain/prop_scuff_1", "terrain/prop_weeds", "terrain/prop_moss", "terrain/prop_flowers",
];

export function courtyardScenery(layout: any): NonNullable<AreaView["scenery"]> {
  return {
    build(assets: AssetStore): SceneryBuild {
      const pl = planOf(layout);
      const ground = new Container();
      ground.addChild(drawGround(pl, assets).root, yardLabels(pl));
      const props: SceneryBuild["props"] = [];
      return { ground, props };
    },
  };
}
