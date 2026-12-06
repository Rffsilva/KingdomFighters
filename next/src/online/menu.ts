// online.html's menu: sign in, your Kingdoms, the Kingdom's room, and the game view when the room starts a run or a duel.
import "../ui/theme.css";
import { MenuStack } from "../ui/stack";
import { setArtBase, setBase } from "../ui/dom";
import { signIn, kingdoms, room } from "../ui/screens/online";
import { Game } from "../ui/views/game";
import { loadFighter } from "../modes/registry";
import { registerServiceWorker, bootData } from "../client/boot";
import { OnlineSession, DEFAULT_URL, type KingdomRow } from "./session";
import { RunView } from "./run_view";

export async function openOnline(): Promise<void> {
  setBase("./"); setArtBase("./art/");
  registerServiceWorker();
  await bootData();
  const q = new URLSearchParams(location.search);
  const f = loadFighter();
  const game = Game.load() ?? Game.fresh(f?.classId ?? "barbarian", f?.name || "Hero");
  const session = new OnlineSession(q.get("kf_server") ?? DEFAULT_URL, () => game.sheet, q.get("direct") !== "0");
  const stack = new MenuStack();
  (window as any).__online = session;
  let view: RunView | null = null;
  let starting = false;
  const watch = setInterval(async () => {
    const r = session.room;
    if (!r || view || starting || !(r.descent || r.duel)) return;
    starting = true;
    stack.layer.hidden = true;
    const v = new RunView(r, () => game.chest ? { sheet: game.sheet, chest: game.chest } : null, () => session.room);
    v.onExit = () => { game.save(); v.stop(); view = null; if (session.room) { session.room.descent = null; session.room.duel = null; session.room.hook(); session.room.startPump(); } stack.layer.hidden = false; };
    try { await v.start(); view = v; } catch (e) { stack.layer.hidden = false; console.error(e); }
    starting = false;
  }, 250);
  const enter = async (k: KingdomRow) => { if (await session.enter(k)) stack.push(room(stack, session)); };
  stack.onEmpty = () => { clearInterval(watch); session.leave(); location.href = "./"; };
  const home = () => kingdoms(stack, session, enter);
  stack.push((await session.resume()) ? home() : signIn(stack, session, home));
  document.body.dataset.ready = "1";
}
