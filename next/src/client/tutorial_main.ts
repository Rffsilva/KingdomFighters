// Entry of tutorial.html: the Tutorial in the new client. ?lesson=<n> starts at a lesson (0 = the first).
import { TutorialMode } from "../modes/tutorial_mode";
import { Shell } from "./shell";
import { goBack } from "./back";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;

async function main() {
  const shell = new Shell({ renderer: (q.get("renderer") as "webgl" | "webgpu") ?? "webgl" });
  status.textContent = "Loading the game data...";
  await shell.boot();
  status.textContent = "";
  const mode = new TutorialMode(Number(q.get("lesson") ?? 0));
  mode.legend = (a) => shell.input.legend(a as any);
  mode.pauseEntries = () => [{ label: "Lessons", screen: () => mode.listScreen(shell) }];
  mode.onLessonDone = () => setTimeout(() => { shell.input.enabled = false; shell.menu.push(mode.doneScreen(shell)); }, 600);
  mode.leave = () => { mode.destroy(); goBack(); };
  (window as any).__tutorial = mode; (window as any).__shell = shell;
  await shell.start(mode);
}
main().catch((e) => { status.textContent = String(e?.stack ?? e); console.error(e); });
