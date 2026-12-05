// The canonical text of a value: the same function as `_canon` in tools/sim_trace.gd (see the format there).
import * as G from '../src/gd/runtime';

export function canon(v: any): string {
  if (v === null || v === undefined) return 'n';
  switch (typeof v) {
    case 'boolean': return v ? 't' : 'f';
    case 'number': return String(v);
    case 'bigint': return String(v);
    case 'string': return '"' + v + '"';
  }
  if (v instanceof G.V2i) return `(${v.x},${v.y})`;
  if (v instanceof G.R2i) return `[${v.position.x},${v.position.y},${v.size.x},${v.size.y}]r`;
  if (Array.isArray(v)) return '[' + v.map(canon).join(',') + ']';
  if (v instanceof G.GDDict) {
    const items = v.entries().map(([k, x]) => canon(k) + ':' + canon(x));
    items.sort(cmp);
    return '{' + items.join(',') + '}';
  }
  if (v instanceof G.Resource) {
    if (v.resource_path !== '') return '@' + v.resource_path;
    const id = (v as any).id;
    return '@anon:' + (id !== undefined && id !== null ? String(id) : '');
  }
  return '@obj';
}
// code-point order, like GDScript's String comparison
function cmp(a: string, b: string): number {
  return a < b ? -1 : a > b ? 1 : 0;
}
