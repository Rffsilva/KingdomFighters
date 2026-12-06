import { mkdirSync, readFileSync, writeFileSync, renameSync, rmSync, existsSync } from "node:fs";
import { join } from "node:path";

export type Doc = Record<string, any>;

/** What the server needs from its saves: files (SaveStore) or Postgres (PgStore). Synchronous on purpose. */
export interface DocStore {
  read(name: string): Doc;
  write(name: string, data: Doc): boolean;
  remove(name: string): void;
}

/**
 * One JSON file per document in a folder (on Fly.io the volume at /data), written to a
 * temporary file and renamed so a crash never leaves half a file. Same file names and
 * formats as the Godot server's SaveStore, so the saved data carries over.
 */
export class SaveStore implements DocStore {
  constructor(public dir: string) {
    mkdirSync(dir, { recursive: true });
  }

  private path(name: string): string {
    return join(this.dir, `${name}.json`);
  }

  read(name: string): Doc {
    const p = this.path(name);
    if (!existsSync(p)) return {};
    try {
      const parsed = JSON.parse(readFileSync(p, "utf8"));
      return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {};
    } catch {
      return {};
    }
  }

  remove(name: string): void {
    rmSync(this.path(name), { force: true });
  }

  write(name: string, data: Doc): boolean {
    const p = this.path(name);
    const temp = p + ".tmp";
    try {
      writeFileSync(temp, JSON.stringify(data));
      renameSync(temp, p);
      return true;
    } catch {
      return false;
    }
  }
}
