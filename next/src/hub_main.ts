// The castle menus (Armory, Skill book, Castle, Trainer, Weapon Master, Blacksmith, Gambler, Bank, New family) on the shared browser save.
import { titleUrl } from "./client/back";
// A first visit makes the launcher's pick; every change saves, so the Kingdom, Training Room and the rest play the same character.
import "./ui/theme.css";
import { MenuStack, SettingsStore, screensFor, setArtBase, setBase } from "./ui/index";
import { Game, installBundle } from "./ui/views/game";
import { loadFighter } from "./modes/registry";
import { registerServiceWorker } from "./client/boot";
import { menuAudio, volumesOf } from "./client/sfx";
import { pageAudio } from "./client/audio";

setBase("./"); setArtBase("./art/");
registerServiceWorker();
installBundle().then(() => {
  const f = loadFighter();
  const saved = Game.load();
  const game = saved ?? Game.fresh(f?.classId ?? "barbarian", f?.name?.trim() || "Hero");
  game.onChange = () => {};
  // Settings and Info from a title with no character yet must not make one ("Hero" would show up as a saved fighter).
  const bare = !saved && ["settings", "info", "creator"].includes(location.hash.slice(1));
  // The creator on an empty save still saves what it makes (and only that).
  if (bare) game.persist = location.hash.slice(1) === "creator"; else game.save();
  const stack = new MenuStack();
  menuAudio("title");
  (window as any).__stack = stack; (window as any).__game = game;
  const settings = new SettingsStore();
  const applyBig = () => document.documentElement.classList.toggle("bigtext", settings.values.bigText);
  // The Fullscreen switch works here too (a click is the gesture the browser wants); leaving with Esc turns the switch off again.
  const applyFull = () => {
    const want = settings.values.fullscreen, full = !!document.fullscreenElement;
    if (want && !full) document.documentElement.requestFullscreen?.().catch(() => settings.set("fullscreen", false));
    else if (!want && full) document.exitFullscreen?.().catch(() => {});
  };
  settings.onChange = (v) => { applyBig(); applyFull(); pageAudio().setVolumes(volumesOf(v)); }; applyBig();
  // Walking out of the page leaves fullscreen too: that must not turn the switch off (the next page takes the screen back on its first press, as this one does).
  let leaving = false;
  addEventListener("pagehide", () => { leaving = true; });
  addEventListener("beforeunload", () => { leaving = true; });
  document.addEventListener("fullscreenchange", () => { if (!leaving && !document.fullscreenElement && settings.values.fullscreen) settings.set("fullscreen", false); });
  // A browser only allows fullscreen on a press: a page opened with the switch on shows it on, so the first press takes the screen.
  const retake = () => { if (settings.values.fullscreen && !document.fullscreenElement) document.documentElement.requestFullscreen?.().catch(() => {}); };
  addEventListener("keydown", retake, { once: true }); addEventListener("pointerdown", retake, { once: true });
  const s = screensFor(game, stack, settings);
  const home = () => s.hub();
  // hub.html#settings / #info open that screen first (the title screen's Settings and Info doors); leaving goes back to the title.
  const first = (s as Record<string, () => any>)[location.hash.slice(1) === "info" ? "glossary" : location.hash.slice(1)];
  stack.push(first ? first() : home());
  // Back out of the creator that "Customize look and weapons" opened goes back to the first-fighter page (its name and class are kept), not the title's first page.
  stack.onEmpty = () => { location.href = titleUrl(location.hash.slice(1) === "creator" ? "play" : ""); };
  document.body.dataset.ready = "1";
}).catch((e) => { document.body.textContent = "The menus need the data bundle: " + e; });
