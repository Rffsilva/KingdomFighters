// Where a mode's page goes when the player leaves it: back to the castle courtyard when a courtyard door brought them here
// (`?from=kingdom`), else to the title screen. Every page uses this, so no mode is a dead end.
export const FROM_KINGDOM = "from=kingdom";

export function backHref(search: string = globalThis.location?.search ?? ""): string {
  return new URLSearchParams(search).get("from") === "kingdom" ? "kingdom.html" : "./";
}

/** A courtyard door's address, marked so the page it opens comes back to the courtyard. */
export function doorHref(href: string): string {
  return href + (href.includes("?") ? "&" : "?") + FROM_KINGDOM;
}

export function goBack(): void { location.href = backHref(); }

/** The title page: the site's index in a build; on the dev server the index is the migration spike page, so the title is launcher.html there. */
export function titleUrl(hash = ""): string {
  const dev = !!(import.meta as any).env?.DEV;
  return (dev ? "launcher.html" : "./") + (hash ? "#" + hash : "");
}
