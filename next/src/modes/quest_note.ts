// The tracked quest as a two line note at the top of a Survivor run (scripts/game/quest_tracker.gd; the courtyard and the dungeon page draw the same
// lines in kingdom_main.ts). Read only: the courtyard is where quests finish and pay. DOM over the canvas; nothing without a document.
import * as Quests from "./quests";
import { questContext } from "./progress_store";

export class QuestNote {
  private el: HTMLElement | null = null;
  /** Reads the tracked quest of `save` and shows its lines ("" hides the note). */
  show(save: { sheet: any; chest: any } | undefined): void {
    if (typeof document === "undefined") return;
    let lines: string[] = ["", ""];
    try { if (save) lines = Quests.trackerLines({ sheet: save.sheet, chest: save.chest, kingdom: save.chest.realm, ctx: questContext(save.chest) }); } catch { /* no quests to show */ }
    if (!this.el) {
      this.el = document.createElement("div");
      this.el.style.cssText = "position:fixed;left:14px;top:12px;max-width:46vw;pointer-events:none;z-index:5;font:600 16px Cinzel,serif;color:#f6e3a8;text-shadow:0 1px 3px #000,0 0 6px #000";
      document.body.appendChild(this.el);
    }
    const [a, b] = lines;
    this.el.replaceChildren(...(a ? [a, Object.assign(document.createElement("div"), { textContent: b, style: "font:400 13px Inter,sans-serif;color:#ecdfc4cc;margin-top:3px" })] : []));
  }
  hide(): void { this.el?.replaceChildren(); }
}
