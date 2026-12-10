import "./theme.css";
import { h } from "./dom";
import { MenuStack, Screen } from "./stack";
import { armory } from "./screens/armory";
import { skillBook } from "./screens/skills";
import { castle, type CastleTab } from "./screens/kingdom";
import { kingdoms } from "./screens/lobby";
import { settings } from "./screens/settings";
import { trainer, weaponMaster, blacksmith, gambler, bank, info, worldDesk } from "./screens/npcs";
import { creator } from "./screens/creator";
import { glossaryScreen } from "./screens/glossary";
import { XpRules } from "../sim/xp_rules";
import type { Game } from "./views/game";
import { armoryData } from "./views/armory";
import { skillBookData } from "./views/skills";
import { castleData } from "./views/castle";
import { throneData, treeData, estateData, rollData } from "./views/keep";
import { loadRoster } from "../client/local_save";
import { trainerData, weaponMasterData, blacksmithData, bankData, infoData, gamblerData, worldDeskData } from "./views/npcs";
import { SettingsStore } from "./views/settings";
import type { Input } from "../client/input";
import { creatorData } from "./views/creator";
import { loadFighter } from "../modes/registry";

export { MenuStack } from "./stack";
export { setBase, setArtBase } from "./dom";
export * as kit from "./kit";
export { Game } from "./views/game";
export { SettingsStore } from "./views/settings";

/** Every menu, fed from one live Game (the saved character, the Armory and the Kingdom). */
/** The class and name picked on the title's first-fighter page, when the creator is opened from its "Customize look and weapons" door (hub.html#creator). */
function titlePick(): { cls?: string; name?: string } {
  if (typeof location === "undefined" || location.hash.slice(1) !== "creator") return {};
  const f = loadFighter();
  return f ? { cls: f.classId, name: f.name } : {};
}

export function screensFor(game: Game, stack: MenuStack, settingsStore: SettingsStore = new SettingsStore(), input?: Input) {
  const door = (label: string, to: () => Screen) => h("button.btn", { "data-f": true, onclick: () => stack.push(to()) }, label);
  // The Kingdom menus' title row: the fighter's strip and the Stats page behind its button.
  stack.headerInfo = () => {
    const sh = game.sheet; if (!sh) return null;
    const p = game.fighter(), need = XpRules.xp_to_next(game.xpConfig, sh.level, game.rules.max_level);
    return { name: String(sh.name), level: sh.level, xp: sh.xp, xpNeed: need, health: game.rules.max_health(p), mana: p.has_mana?.() ? game.rules.max_mana(p) : 0, gold: game.chest.gold };
  };
  stack.statsScreen = () => ({ ...info(infoData(game)), title: `Stats · ${game.sheet.name}` });
  /** A Kingdom menu: the strip on its title row and its "?" part of the Glossary. */
  const kingdomMenu = (scr: Screen, help: string): Screen => Object.assign(scr, { strip: true, help });
  const s = {
    armory: () => kingdomMenu(armory(armoryData(game)), "attributes"),
    skillBook: () => kingdomMenu(skillBook(stack, skillBookData(game)), "skills"),
    castle: (tab: CastleTab = "Buildings") => {
      // The family's characters: the saved ones, with the one in play taken from the live game.
      const family = () => loadRoster().slots.map((c: any) => (c && String(c.name) === String(game.sheet.name) ? game.sheet : c)).concat(game.sheet).filter((c: any, i: number, a: any[]) => c && a.findIndex((x) => x && String(x.name) === String(c.name)) === i);
      return kingdomMenu(castle(castleData(game), { throne: throneData(game), tree: treeData(game, family), estate: estateData(game), roll: rollData(game, family) }, tab), "castle");
    },
    trainer: () => kingdomMenu(trainer(trainerData(game)), "stats"),
    weaponMaster: () => kingdomMenu(weaponMaster(weaponMasterData(game)), "damage"),
    blacksmith: () => kingdomMenu(blacksmith(blacksmithData(game)), "gear_levels"),
    gambler: () => kingdomMenu(gambler(gamblerData(game)), "attributes"),
    bank: () => kingdomMenu(bank(bankData(game)), "kingdom"),
    worldDesk: () => kingdomMenu(worldDesk(worldDeskData(game), (href) => { game.save(); location.href = href; }), "open_world"),
    info: () => info(infoData(game)),
    /** The Info screen: every part of the Glossary, with its pictures. */
    glossary: (part = "") => glossaryScreen(part),
    creator: () => creator(creatorData(game), () => { if (location.hash.slice(1) === "creator") location.href = "kingdom.html"; else stack.back(); }, false, titlePick()),
    /** The wardrobe: the fighter in play changes its look (face, hair, outfit), nothing else. */
    wardrobe: () => creator(creatorData(game), () => stack.back(), true),
    kingdoms: () => kingdoms(stack),
    settings: () => settings(settingsStore, input),
    /** Stand-in for the courtyard's NPC stops until the world scene exists: opens each NPC menu. */
    hub: (): Screen => ({ get title() { return `Courtyard · ${game.sheet.name}`; }, el: h("div.landing", null, door("Armory", s.armory), door("Skill book", s.skillBook), door("Castle", s.castle), door("Trainer", s.trainer), door("Weapon Master", s.weaponMaster), door("Blacksmith", s.blacksmith), door("Gambler", s.gambler), door("Bank", s.bank), door("New family", s.creator)) }),
    /** The landing menu: four doors. */
    landing: (): Screen => ({ title: "Kingdom Fighters", el: h("div.landing", null, door("Kingdom", s.hub), door("Online", s.kingdoms), door("Settings", s.settings), door("Info", () => s.glossary())), hints: [{ key: "A", label: "Choose" }] }),
  };
  return s;
}
