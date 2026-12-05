// Opens an anonymous-room websocket and expects "G|OK|code" (or, with accounts on, a refusal that starts with "G|ERR|").
// Usage: node tools/smoke.mjs ws://127.0.0.1:8080
import { WebSocket } from "ws";
const ws = new WebSocket(process.argv[2] ?? "ws://127.0.0.1:8080");
const t = setTimeout(() => { console.error("smoke: timeout"); process.exit(1); }, 8000);
ws.on("open", () => ws.send("G|CREATE"));
ws.on("message", (d) => { const m = d.toString(); console.log("smoke:", m); clearTimeout(t); process.exit(m.startsWith("G|") ? 0 : 1); });
ws.on("error", (e) => { console.error("smoke:", e.message); process.exit(1); });
