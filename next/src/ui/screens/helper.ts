import * as G from "../../gd/runtime";
import { h } from "../dom";
import "../review_b.css";
import "../review_d.css";
import { sec } from "../kit";
import type { Screen } from "../stack";
import { readProgress } from "../../modes/progress_store";
import { doorHref } from "../../client/back";

export interface LessonRow { level: number; name: string; covers: string; done: number; total: number; start: number }

/** One row per tutorial level (First fight, More moves, Advanced): how many of its lessons are done and the first one still to play (the first when all are done). */
export function lessonRows(): LessonRow[] {
  const course = G.res("res://data/tutorial/course.tres"), done = readProgress().lessons, rows: LessonRow[] = [];
  const names: string[] = [...(course.constructor as any).LEVEL_NAMES], blurbs: string[] = [...(course.constructor as any).LEVEL_BLURBS];
  names.forEach((name, level) => {
    const idx: number[] = [...course.indices_of(level)];
    if (!idx.length) return;
    const n = idx.filter((i) => done.includes(i)).length;
    // Level 0's blurb ends in "In a party, everyone plays one of three roles:": the sentence that leads into that list is dropped.
    const covers = String(blurbs[level] ?? "").split(". ").filter((x) => !x.endsWith(":")).slice(0, 2).join(". ").replace(/\.?$/, ".");
    rows.push({ level, name, covers: covers + " " + idx.map((i) => course.lessons[i].title).join(", ") + ".", done: n, total: idx.length, start: idx.find((i) => !done.includes(i)) ?? idx[0] });
  });
  return rows;
}

export interface HelperOptions { rows?: LessonRow[]; go?: (href: string) => void; buttons: { label: string; attrs?: Record<string, unknown>; run: () => void }[] }

/** The Helper: the lesson list first (a picture row per level, pressing one plays its first unfinished lesson), then Quests, the Glossary, the tour and Info. */
export function helperScreen(o: HelperOptions): Screen {
  const rows = o.rows ?? lessonRows(), go = o.go ?? ((href: string) => { location.href = href; });
  const line = h("div.muted.small.hl-covers", null, "Press a lesson to play it. The lessons come back here when they end.");
  const lesson = (r: LessonRow) => {
    const finished = r.done >= r.total;
    return h("button.btn.qrow.hl-row" + (finished ? ".done" : ""), { "data-f": true, "data-lesson-level": r.level, title: r.covers, onfocus: () => { line.textContent = r.covers; }, onclick: () => go(doorHref(`tutorial.html?lesson=${r.start}`)) },
      finished ? h("span.tick", null, "✓") : h("span.tick"),
      h("span.qt", null, h("span.qn", null, r.name), h("div.qbar", null, h("i", { style: { width: `${Math.round(100 * r.done / r.total)}%` } }))),
      h("b.hl-count", { "data-count": true }, `${r.done} / ${r.total}`));
  };
  return { title: "The Helper", hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }], el: h("div.col", null,
    sec("Lessons"), h("div.col.hl-list", null, ...rows.map(lesson)), line,
    sec("Ask the Helper"), ...o.buttons.map((b) => h("button.btn", { "data-f": true, ...(b.attrs ?? {}), onclick: b.run }, b.label))) };
}
