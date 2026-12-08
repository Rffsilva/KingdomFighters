// Entry of training.html: the Training Room in the new client. ?class=<preset id> picks the starting preset, ?renderer=webgpu.
import { loadSave } from "./local_save";
import * as G from "../gd/runtime";
import { DuelMode } from "../modes/duel_pit";
import { duelOptions } from "../ui/screens/duel";
import { TrainingMode } from "../modes/training_mode";
import { TrainingRoom } from "../modes/training_room";
import { trainingOptions } from "../ui/screens/training";
import { startPreset } from "../modes/registry";
import { Shell } from "./shell";
import { goBack } from "./back";
import { FrameOverlay } from "../modes/frame_overlay";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;

/** The saved character (the one every mode plays): offered as "Your characters" in the option pages. */
const saved = { list: () => { const sv = loadSave(); return sv ? [{ name: String(sv.sheet.name || "Hero"), sheet: sv.sheet }] : []; } };

async function main() {
  const shell = new Shell({ renderer: (q.get("renderer") as "webgl" | "webgpu") ?? "webgl" });
  status.textContent = "Loading the game data...";
  await shell.boot();
  status.textContent = "";
  const catalog = G.res("res://data/training_catalog.tres");
  const presets = (catalog.presets as any[]).map((p) => ({ name: String(p.display_name || p.resource_path?.split("/").pop()?.replace(".tres", "") || "Preset"), stats: p }));
  const apply = () => { shell.menu.closeAll(); mode.restart(); void shell.prepare(); };
  let mode: TrainingMode | DuelMode;
  if (q.get("mode") === "duel") {
    const duel = new DuelMode();
    duel.onLeave = goBack;
    duel.pauseEntries = () => [{ label: "Rival and fighter", screen: () => duelOptions(duel, presets, saved, apply) }];
    mode = duel;
  } else {
    const room = new TrainingRoom(G.res(`res://data/presets/${startPreset(q)}.tres`));
    const training = new TrainingMode(room);
    training.pauseEntries = () => [{ label: "Training options", screen: () => trainingOptions(room, presets, saved, apply) }];
    mode = training;
  }
  // The key legends follow the device in use.
  const names = { combo: "normal", unique: "unique", s1: "special_1", s2: "special_2", s3: "special_3", super: "super", dodge: "dodge", step: "step_frame" } as const;
  setInterval(() => { for (const [slot, action] of Object.entries(names)) mode.keys[slot] = shell.input.legend(action); }, 250);
  // The frame overlays of the Training Room (SF / AF / RF, stun, the dummy's AI and next attack): the old HUD's text lines.
  if (mode instanceof TrainingMode) {
    const frames = new FrameOverlay(), room = mode.room;
    setInterval(() => frames.update(room.sim, { frameByFrame: room.options.frameByFrame, stepKey: shell.input.legend("step_frame"), resetKey: "Backspace" }), 100);
  }
  await shell.start(mode);
}
main().catch((e) => { status.textContent = String(e?.stack ?? e); console.error(e); });
