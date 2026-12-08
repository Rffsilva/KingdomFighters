import { existsSync } from "node:fs";
import { Gateway } from "./gateway.js";
import { ServerState } from "./serverState.js";
import { SaveStore, type DocStore } from "./store.js";
import { PgStore } from "./pgStore.js";
import { BrevoMailer } from "./mailer.js";
import { IdleWatch } from "./idleWatch.js";
import { DEFAULT_RULES } from "./rules.js";

/**
 * The game server's entry. Arguments, like the Godot server's:
 *   port=8080   where to listen
 *   data=/data  where accounts and Kingdoms are saved (default: /data when it exists, else ./server-data)
 *   accounts=0  anonymous rooms by code, no accounts (tests, local play)
 *   idle_exit=10  stop after this many minutes with nobody connected (Fly starts it again on the next connection); 0: never
 * Password reset mail goes through Brevo when BREVO_API_KEY and MAIL_FROM are in the environment.
 */
const PAGE = "https://play.kingdomfighters.dev/";
const log = (text: string) => console.error(text);

function args(argv: string[]): Record<string, string> {
  const out: Record<string, string> = {};
  for (const a of argv) {
    const at = a.indexOf("=");
    if (at > 0) out[a.slice(0, at)] = a.slice(at + 1);
  }
  return out;
}

/** Postgres when DATABASE_URL is set (Neon: the saves live there), else one JSON file per document in `dataDir`. */
async function openStore(dataDir: string): Promise<DocStore> {
  const url = process.env.DATABASE_URL ?? "";
  if (url === "") return new SaveStore(dataDir);
  const { default: pgLib } = await import("pg");
  const pool = new pgLib.Pool({ connectionString: url, max: 3, ssl: /localhost|127\.0\.0\.1/.test(url) ? false : { rejectUnauthorized: true } });
  return PgStore.open(pool);
}

export interface Hooks { attach?(state: ServerState): void }

export async function start(hooks: Hooks = {}): Promise<void> {
  const a = args(process.argv.slice(2));
  const port = Number(a.port ?? process.env.PORT ?? 8080);
  const dataDir = a.data ?? (existsSync("/data") ? "/data" : "./server-data");
  const accounts = a.accounts !== "0";
  const idle = new IdleWatch(Number(a.idle_exit ?? 0));

  let state: ServerState | null = null;
  let pg: PgStore | null = null;
  if (accounts) {
    const store = await openStore(dataDir);
    pg = store instanceof PgStore ? store : null;
    state = new ServerState(store, DEFAULT_RULES);
    hooks.attach?.(state);
    const mail = new BrevoMailer(process.env.BREVO_API_KEY ?? "", process.env.MAIL_FROM ?? "", process.env.MAIL_FROM_NAME || "Kingdom Fighters");
    if (mail.enabled()) {
      state.mailer = mail;
      log(`password reset mail is on (from ${process.env.MAIL_FROM})`);
    } else log("password reset mail is off (BREVO_API_KEY and MAIL_FROM not set): players use their recovery key");
    const bootstrap = state.ensureBootstrap();
    if (bootstrap !== "") {
      const app = process.env.FLY_APP_NAME ?? "";
      const server = app !== "" ? `?kf_server=wss://${app}.fly.dev&` : "?";
      log(`No accounts yet. Bootstrap access link (one use): ${PAGE}${server}access=${bootstrap}`);
    }
    const swept = state.sweepGuests();
    if (swept > 0) log(`removed ${swept} guest account(s) nobody can sign in to any more`);
    log(pg ? "saving accounts and Kingdoms in Postgres" : `saving accounts and Kingdoms in ${dataDir}`);
  }
  const gateway = new Gateway(state);
  gateway.onRoomOpened = (code) => log(`room ${code} opened`);
  gateway.onRoomClosed = (code) => log(`room ${code} closed`);
  const bound = await gateway.listen(port);
  log(`room server listening on port ${bound}`);

  // 60 ticks a second, drift-corrected: a late timer catches up (at most 10 ticks at once).
  const STEP = 1000 / 60;
  let next = performance.now() + STEP;
  let stopping = false;
  const stop = async (why: string, code = 0) => {
    if (stopping) return;
    stopping = true;
    log(why);
    clearInterval(timer);
    await gateway.close();
    await pg?.flush();
    process.exit(code);
  };
  const timer = setInterval(() => {
    let n = 0;
    while (performance.now() >= next && n < 10) {
      gateway.tick();
      if (idle.tick(gateway.connections())) {
        void stop(`nobody connected for ${idle.minutes} minutes: stopping until the next connection`);
        return;
      }
      next += STEP;
      n++;
    }
    if (n === 10) next = performance.now() + STEP;
  }, 8);
  // Whatever slips through must not end the process (and every room with it): it is written down, and the server goes on.
  process.on("uncaughtException", (e) => log(`uncaught: ${e instanceof Error ? e.stack ?? e.message : String(e)}`));
  process.on("unhandledRejection", (e) => log(`unhandled: ${e instanceof Error ? e.stack ?? e.message : String(e)}`));
  process.on("SIGINT", () => void stop("SIGINT: closing the rooms"));
  process.on("SIGTERM", () => void stop("SIGTERM: closing the rooms"));
}
