import { describe, expect, it } from "vitest";
import { PGlite } from "@electric-sql/pglite";
import { PgStore } from "../src/pgStore.js";

describe("PgStore", () => {
  it("keeps documents across a restart, in order, and removes them", async () => {
    const db = new PGlite();
    const a = await PgStore.open(db);
    expect(a.read("accounts")).toEqual({});
    a.write("accounts", { n: 1 });
    a.write("accounts", { n: 2, deep: { x: [1, 2] } });
    a.write("kingdom-k1", { name: "K" });
    a.write("gone", { v: 1 });
    a.remove("gone");
    expect(a.read("accounts").n).toBe(2);
    await a.flush();
    const b = await PgStore.open(db);
    expect(b.read("accounts")).toEqual({ n: 2, deep: { x: [1, 2] } });
    expect(b.read("kingdom-k1")).toEqual({ name: "K" });
    expect(b.read("gone")).toEqual({});
    expect(b.names().sort()).toEqual(["accounts", "kingdom-k1"]);
  });

  it("hands out copies, so a caller's edit never changes the stored document", async () => {
    const s = await PgStore.open(new PGlite());
    s.write("d", { list: [1] });
    s.read("d").list.push(2);
    expect(s.read("d").list).toEqual([1]);
  });
});
