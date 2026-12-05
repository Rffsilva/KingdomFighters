import type { Doc } from "../store.js";

/** The name of a vault character (a roster slot). */
export function characterName(sheet: Doc): string {
  return String(sheet.name ?? "").slice(0, 24);
}
