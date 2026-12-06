// The results card at the end of a Survivor run or a siege: what happened and what it paid, with "Play again" and "Back to the castle". DOM over the canvas;
// nothing in the headless tests (no document).
export interface ResultButton { label: string; run: () => void }

export class ResultOverlay {
  private root: HTMLDivElement | null = null;

  show(title: string, good: boolean, lines: string[], buttons: ResultButton[]): void {
    this.hide();
    if (typeof document === "undefined") return;
    const root = document.createElement("div");
    root.style.cssText = "position:fixed;inset:0;z-index:15;pointer-events:none;display:flex;align-items:center;justify-content:center;font-family:Cinzel,serif;color:#ecdfc4";
    const card = document.createElement("div");
    card.style.cssText = "pointer-events:auto;min-width:300px;max-width:440px;padding:22px 28px;border-radius:10px;background:#140f16ee;border:2px solid " + (good ? "#c9a95a" : "#8a3a3a") + ";display:flex;flex-direction:column;gap:10px;text-align:center";
    const h = document.createElement("div"); h.textContent = title; h.style.cssText = "font-size:30px;letter-spacing:.05em;color:" + (good ? "#f6e3a8" : "#e08a7a"); card.append(h);
    for (const l of lines) { const d = document.createElement("div"); d.textContent = l; d.style.cssText = "font:15px Inter,system-ui,sans-serif"; card.append(d); }
    const row = document.createElement("div"); row.style.cssText = "display:flex;gap:12px;justify-content:center;margin-top:8px";
    for (const b of buttons) {
      const el = document.createElement("button"); el.textContent = b.label; el.dataset.result = b.label;
      el.style.cssText = "padding:8px 16px;border-radius:6px;background:#2a2230;color:inherit;font:inherit;cursor:pointer;border:1px solid #7a6a8a";
      el.onclick = () => b.run(); row.append(el);
    }
    card.append(row); root.append(card); document.body.append(root); this.root = root;
  }

  hide(): void { this.root?.remove(); this.root = null; }
}
