// Entry of tutorial.html: the Tutorial in the new client. ?lesson=<n> starts at a lesson (0 = the first).
import { TutorialMode } from "../modes/tutorial_mode";
import { readProgress } from "../modes/progress_store";
import { Shell } from "./shell";
import { goBack } from "./back";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;

async function main() {
  const shell = new Shell({ renderer: (q.get("renderer") as "webgl" | "webgpu") ?? "webgl" });
  status.textContent = "Loading the game data...";
  await shell.boot();
  status.textContent = "";
  // The tutorial opens on the first lesson not finished yet (all finished: the first); ?lesson=<n> names one.
  const first = new TutorialMode(0);
  const done = readProgress().lessons;
  const open = q.has("lesson") ? Number(q.get("lesson")) || 0 : Math.max(0, [...Array(first.count).keys()].findIndex((i) => !done.includes(i)));
  first.destroy();
  const mode = new TutorialMode(open);
  mode.legend = (a) => shell.input.legend(a as any);
  mode.pauseEntries = () => [{ label: "Lessons", screen: () => mode.listScreen(shell) }];
  // The lesson's end card takes the input; when its last page closes the player has it back (the pause menu does this by itself).
  const emptied = shell.menu.onEmpty;
  shell.menu.onEmpty = () => { shell.input.enabled = true; emptied?.(); };
  mode.onLessonDone = () => setTimeout(() => { shell.input.enabled = false; shell.menu.push(mode.doneScreen(shell)); }, 600);
  mode.leave = () => { mode.destroy(); goBack(); };
  (window as any).__tutorial = mode; (window as any).__shell = shell;
  await shell.start(mode);
}
main().catch((e) => { status.textContent = String(e?.stack ?? e); console.error(e); });
