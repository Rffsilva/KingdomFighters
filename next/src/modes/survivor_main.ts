// Entry of survivor.html: Survivor in the new client. ?class=<preset id or archetype>&level=<n>&seed=<n>
import { Shell } from "../client/shell";
import { goBack } from "../client/back";
import { intParam, startPreset } from "./registry";
import { pageSave } from "./rewards";
import { SurvivorMode } from "./survivor_mode";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;

async function main() {
  const shell = new Shell({ renderer: (q.get("renderer") as "webgl" | "webgpu") ?? "webgl" });
  status.textContent = "Loading the game data...";
  await shell.boot();
  status.textContent = "";
  const mode = new SurvivorMode({
    preset: startPreset(q), save: pageSave(q), level: intParam(q, "level", 1, 30), seed: intParam(q, "seed", 0),
    onLeave: goBack,
  });
  mode.legendName = (a) => shell.input.legend(a as any);
  mode.touch = () => shell.input.device === "touch";
  // A tab closed in the middle of a run pays what it earned, as leaving by the menu does.
  window.addEventListener("pagehide", () => { try { mode.settleOnClose(); } catch { /* no run yet */ } });
  await shell.start(mode);
  (window as any).__mode = mode;
}
main().catch((e) => { status.textContent = String(e?.stack ?? e); console.error(e); });
