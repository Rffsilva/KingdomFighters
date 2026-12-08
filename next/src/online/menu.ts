// online.html's menu: sign in, your Kingdoms, the Kingdom's room, and the game view when the room starts a run or a duel.
import "../ui/theme.css";
import { MenuStack } from "../ui/stack";
import { setArtBase, setBase } from "../ui/dom";
import { signIn, kingdoms, room, welcome } from "../ui/screens/online";
import { Game } from "../ui/views/game";
import { loadFighter } from "../modes/registry";
import { registerServiceWorker, bootData } from "../client/boot";
import { OnlineSession, DEFAULT_URL, type KingdomRow } from "./session";
import { RunView } from "./run_view";
import { goBack } from "../client/back";
import { menuAudio } from "../client/sfx";

export async function openOnline(): Promise<void> {
  setBase("./"); setArtBase("./art/");
  registerServiceWorker();
  await bootData();
  const q = new URLSearchParams(location.search);
  const f = loadFighter();
  const game = Game.load() ?? Game.fresh(f?.classId ?? "barbarian", f?.name || "Hero");
  const session = new OnlineSession(q.get("kf_server") ?? DEFAULT_URL, () => game.sheet, q.get("direct") !== "0");
  const stack = new MenuStack();
  menuAudio("title");
  (window as any).__online = session;
  let view: RunView | null = null;
  let starting = false;
  const watch = setInterval(async () => {
    const r = session.room;
    if (!r || view || starting || !(r.descent || r.duel)) return;
    starting = true;
    stack.layer.hidden = true;
    let v: RunView | null = null;
    try {
      const made = new RunView(r, () => game.chest ? { sheet: game.sheet, chest: game.chest } : null, () => session.room);
      v = made;
      made.onExit = () => { game.save(); made.stop(); view = null; if (session.room) { session.room.descent = null; session.room.duel = null; session.room.hook(); session.room.startPump(); } stack.layer.hidden = false; };
      await made.start(); view = made;
    } catch (e) {
      // The picture could not start (no graphics): the run is left, or this check would open a new view every quarter second for ever.
      console.error(e);
      try { v?.stop(); } catch { /* it never got so far */ }
      try { r.leaveDescent(); } catch { /* the link is gone */ }
      r.duel = null; r.hook(); r.startPump();
      stack.layer.hidden = false;
      session.notice = "The game could not start on this device."; session.onChange();
    }
    starting = false;
  }, 250);
  const enter = async (k: KingdomRow) => { if (await session.enter(k)) stack.push(room(stack, session)); };
  stack.onEmpty = () => { clearInterval(watch); session.leave(); goBack(); };
  const home = () => kingdoms(stack, session, enter);
  // A friend link (?join=<code>, &at=<gate>): straight into that Kingdom's courtyard. Signed in, it takes no click; otherwise one card
  // asks for a name and makes a guest account. The link leaves the address bar so a reload or a shared screenshot does not replay it.
  const join = q.get("join") ?? "", at = q.get("at");
  if (join) { q.delete("join"); q.delete("at"); history.replaceState(null, "", location.pathname + (q.size ? `?${q}` : "")); }
  /** Enters the link's Kingdom: the room over the Kingdoms page (Back leaves the room to it). */
  const follow = async (): Promise<boolean> => {
    stack.replace(home());
    if (!(await session.follow(join, at))) return false;
    stack.push(room(stack, session));
    void session.chase(at);
    return true;
  };
  const resumed = await session.resume();
  if (!join) stack.push(resumed ? home() : signIn(stack, session, home));
  else if (resumed) { stack.push(home()); await follow(); }
  else {
    const info = await session.linkInfo(join);
    const signInThenFollow = () => signIn(stack, session, () => { setTimeout(() => void follow(), 0); return home(); });
    if (!info.valid) { session.notice = "That invite link has expired. Ask your friend for a new one."; stack.push(signIn(stack, session, home)); }
    else stack.push(welcome(session, info, f?.name ?? "", async (name) => {
      // A retry after the room could not be entered goes on with the guest already made (one more press made one more account).
      if (!session.signedIn && !(await session.playAsGuest(join, name))) return false;
      if (!f?.name) { game.sheet.name = name; game.save(); }
      return follow();
    }, () => stack.replace(signInThenFollow())));
  }
  document.body.dataset.ready = "1";
}
