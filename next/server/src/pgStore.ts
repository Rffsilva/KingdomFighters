import type { Doc } from "./store.js";

/** The one thing PgStore needs from a Postgres client (pg's Pool and PGlite both have it). */
export interface Db {
  query(text: string, params?: unknown[]): Promise<{ rows: any[] }>;
}

/**
 * The same documents as SaveStore (accounts, Kingdoms, vault, runs...), kept in one Postgres table:
 * `docs(name text primary key, data jsonb, updated timestamptz)`. The server's code reads and writes
 * documents synchronously, so every document is loaded into memory at start-up and reads come from
 * there; each write updates memory at once and is saved by a queue that keeps writes in order, one
 * at a time. `flush()` waits for the queue: call it before the process exits. One server process
 * owns the database (a second one would not see the first one's writes).
 */
export class PgStore {
  private docs = new Map<string, Doc>();
  private queue: Promise<void> = Promise.resolve();
  /** The last save error, if any (reported, then cleared by the next good save). */
  lastError: unknown = null;

  private constructor(private db: Db) {}

  static async open(db: Db): Promise<PgStore> {
    await db.query("create table if not exists docs (name text primary key, data jsonb not null, updated timestamptz not null default now())");
    const store = new PgStore(db);
    const res = await db.query("select name, data from docs");
    for (const r of res.rows) store.docs.set(r.name, typeof r.data === "string" ? JSON.parse(r.data) : r.data);
    return store;
  }

  /** The names of the documents (for the migration check and tools). */
  names(): string[] {
    return [...this.docs.keys()];
  }

  read(name: string): Doc {
    const d = this.docs.get(name);
    return d ? JSON.parse(JSON.stringify(d)) : {};
  }

  write(name: string, data: Doc): boolean {
    const json = JSON.stringify(data);
    this.docs.set(name, JSON.parse(json));
    this.enqueue(() => this.db.query(
      "insert into docs (name, data, updated) values ($1, $2::jsonb, now()) on conflict (name) do update set data = excluded.data, updated = now()",
      [name, json]));
    return true;
  }

  remove(name: string): void {
    this.docs.delete(name);
    this.enqueue(() => this.db.query("delete from docs where name = $1", [name]));
  }

  /** Waits until every write so far is saved. */
  flush(): Promise<void> {
    return this.queue;
  }

  private enqueue(job: () => Promise<unknown>): void {
    this.queue = this.queue.then(async () => {
      for (let attempt = 0; ; attempt++) {
        try {
          await job();
          this.lastError = null;
          return;
        } catch (e) {
          this.lastError = e;
          console.error("save to Postgres failed:", e instanceof Error ? e.message : e);
          if (attempt >= 4) return;
          await new Promise((r) => setTimeout(r, 500 * 2 ** attempt));
        }
      }
    });
  }
}
