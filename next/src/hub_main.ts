// The castle menus (Armory, Skill book, Castle, Trainer, Weapon Master, Blacksmith, Gambler, Bank, New family) on the shared browser save.
// A first visit makes the launcher's pick; every change saves, so the Kingdom, Training Room and the rest play the same character.
import "./ui/theme.css";
import { MenuStack, SettingsStore, screensFor, setArtBase, setBase } from "./ui/index";
import { Game, installBundle } from "./ui/views/game";
import { loadFighter } from "./modes/registry";
import { registerServiceWorker } from "./client/boot";

setBase("./"); setArtBase("./art/");
registerServiceWorker();
installBundle().then(() => {
  const f = loadFighter();
  const game = Game.load() ?? Game.fresh(f?.classId ?? "barbarian", f?.name || "Hero");
  game.onChange = () => {};
  game.save();
  const stack = new MenuStack();
  (window as any).__stack = stack; (window as any).__game = game;
  const settings = new SettingsStore();
  const applyBig = () => document.documentElement.classList.toggle("bigtext", settings.values.bigText);
  settings.onChange = applyBig; applyBig();
  const s = screensFor(game, stack, settings);
  const home = () => s.hub();
  stack.push(home());
  stack.onEmpty = () => { location.href = "./"; };
  document.body.dataset.ready = "1";
}).catch((e) => { document.body.textContent = "The menus need the data bundle: " + e; });
