// Entry of world.html: the Open World in the new client.
//   ?land=scrapmoor|barrowfields|ember_marches|warcamp|cinderspine|deepmoss|hoard_arena|hollow_arena|ember_arena|warcamp_arena|sky_roost|ulgrim_arena
//   &class=<preset id>&level=<n>&seed=<n>&renderer=webgpu
import { Shell } from "../client/shell";
import { goBack } from "../client/back";
import { dataExists, intParam, startPreset } from "./registry";
import { pageSave } from "./rewards";
import { WorldMode } from "./world_mode";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;

async function main() {
  const shell = new Shell({ renderer: (q.get("renderer") as "webgl" | "webgpu") ?? "webgl" });
  status.textContent = "Loading the game data...";
  await shell.boot();
  status.textContent = "";
  const cast = await fetch("bundle/npc_cast.json").then((r) => r.json()).catch(() => undefined);
  const mode = new WorldMode({ cast,
    region: dataExists(`res://data/world/regions/${q.get("land")}.tres`) ? q.get("land")! : "scrapmoor", preset: startPreset(q), save: pageSave(q),
    level: intParam(q, "level", 1, 30), seed: intParam(q, "seed", 0),
    onLeave: goBack,
  });
  // A tab closed, or a phone sent to the background (which often fires no pagehide), keeps what the outing earned so far: XP and coins are banked
  // (bank() pays only what is new, so the gate, a second event or the real leaving never pay twice).
  const bankNow = () => { try { mode.bank(); } catch { /* no outing yet */ } };
  window.addEventListener("pagehide", bankNow);
  document.addEventListener("visibilitychange", () => { if (document.visibilityState === "hidden") bankNow(); });
  await shell.start(mode);
  (window as any).__mode = mode;
}
main().catch((e) => { status.textContent = String(e?.stack ?? e); console.error(e); });
