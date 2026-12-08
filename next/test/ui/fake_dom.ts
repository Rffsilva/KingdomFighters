// A tiny stand-in for the DOM, enough for `h()` and the tile builders: elements with a class, attributes, children and text.
class FakeNode { children: any[] = []; attrs: Record<string, string> = {}; className = ""; style: Record<string, string> = {}; textContent = ""; tagName: string;
  constructor(tag: string) { this.tagName = tag.toUpperCase(); }
  setAttribute(k: string, v: string) { this.attrs[k] = v; }
  addEventListener() {}
  append(...k: any[]) { for (const c of k) this.children.push(typeof c === "string" ? new FakeText(c) : c); }
  get classList() { const self = this; return { add: (...c: string[]) => { self.className = (self.className + " " + c.join(" ")).trim(); } }; }
  all(): FakeNode[] { return this.children.flatMap((c: any) => (c instanceof FakeNode ? [c, ...c.all()] : [])); }
  has(cls: string) { return this.all().filter((n) => n.className.split(" ").includes(cls)); }
}
class FakeText { constructor(public data: string) {} }
export function installFakeDom() {
  (globalThis as any).document = { createElement: (t: string) => new FakeNode(t), createTextNode: (t: string) => new FakeText(t) };
}
export type { FakeNode };
