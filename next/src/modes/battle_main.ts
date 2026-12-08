// Entry of battles.html: a siege in the new client. ?threat=1..5&race=goblin|orc|...&class=<preset id>&level=<n>&seed=<n>
import { Shell } from "../client/shell";
import { goBack } from "../client/back";
import { startPreset } from "./registry";
import { loadKingdom } from "./kingdom_store";
import { pageSave } from "./rewards";
import { BattleMode } from "./battle_mode";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;

async function main() {
  const shell = new Shell({ renderer: (q.get("renderer") as "webgl" | "webgpu") ?? "webgl" });
  status.textContent = "Loading the game data...";
  await shell.boot();
  status.textContent = "";
  const mode = new BattleMode({
    preset: startPreset(q), save: pageSave(q), kingdom: q.has("class") ? undefined : loadKingdom(), level: q.has("level") ? Number(q.get("level")) : undefined, seed: q.has("seed") ? Number(q.get("seed")) : undefined,
    threat: Number(q.get("threat") ?? 1), race: q.get("race") ?? "", onLeave: goBack,
  });
  mode.legend = (a) => shell.input.legend(a as any) || (shell.input.device === "gamepad" && a === "order" ? "R3" : "");
  await shell.start(mode);
  (window as any).__mode = mode;
}
main().catch((e) => { status.textContent = String(e?.stack ?? e); console.error(e); });
