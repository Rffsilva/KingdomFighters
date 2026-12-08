export const UNREACHABLE = "Could not reach the game server.";

/** The slice of the WebSocket API used (the browser's, or `ws` in tests). */
export interface WsLike {
  readyState: number;
  send(data: string): void;
  close(): void;
  onopen: ((ev: any) => void) | null;
  onmessage: ((ev: { data: any }) => void) | null;
  onclose: ((ev: any) => void) | null;
  onerror: ((ev: any) => void) | null;
}
export type WsFactory = (url: string) => WsLike;

/**
 * The client side of the room's websocket (scripts/net/ws_hub_transport.gd): the first text opens a room
 * (G|CREATE, G|JOIN|code, or S|{enter}), the answer is G|OK|code or G|ERR|why, then texts are "c"+ctl or "i"+inp.
 */
export class WsHubTransport {
  roomCode = "";
  /** The reason the server gave when it hung up ("replaced": the account entered from another window; "removed": no longer a member). */
  closeReason = "";
  onConnected: () => void = () => {};
  onFailed: (why: string) => void = () => {};
  onClosed: () => void = () => {};
  onMessage: (peer: string, channel: "ctl" | "inp", text: string) => void = () => {};
  private ws: WsLike | null = null;
  private inRoom = false;
  private timer: ReturnType<typeof setTimeout> | null = null;

  constructor(private url: string, private factory: WsFactory = (u) => new WebSocket(u) as unknown as WsLike, private connectTimeoutMs = 10000) {}

  host(): void { this.open("G|CREATE"); }
  join(code: string): void { this.roomCode = code; this.open("G|JOIN|" + code); }
  enter(kingdom: string, token: string): void {
    this.roomCode = kingdom;
    this.open("S|" + JSON.stringify({ op: "enter", token, kingdom }));
  }

  private open(first: string): void {
    this.close();
    let ws: WsLike;
    try { ws = this.factory(this.url); } catch { this.onFailed(UNREACHABLE); return; }
    this.ws = ws;
    this.timer = setTimeout(() => { if (this.ws === ws && !this.inRoom) this.drop(UNREACHABLE); }, this.connectTimeoutMs);
    ws.onopen = () => { if (this.ws === ws) ws.send(first); };
    ws.onmessage = (ev) => { if (this.ws === ws) this.receive(String(ev.data)); };
    ws.onerror = () => {};
    ws.onclose = (ev) => {
      if (this.ws !== ws) return;
      this.closeReason = String(ev?.reason ?? "");
      const was = this.inRoom;
      this.clear();
      if (was) this.onClosed(); else this.onFailed(UNREACHABLE);
    };
  }

  send(channel: "ctl" | "inp", text: string): void {
    if (this.ws && this.inRoom && this.ws.readyState === 1) this.ws.send((channel === "ctl" ? "c" : "i") + text);
  }

  private receive(text: string): void {
    if (!this.inRoom) {
      const parts = text.split("|");
      if (parts[0] !== "G") return;
      if (parts.length >= 3 && parts[1] === "OK") {
        this.roomCode = parts.slice(2).join("|");
        this.inRoom = true;
        if (this.timer) clearTimeout(this.timer);
        this.onConnected();
      } else this.drop(parts.length >= 3 ? parts.slice(2).join("|") : "The game server refused.");
      return;
    }
    if (text.length > 0) this.onMessage("", text[0] === "c" ? "ctl" : "inp", text.slice(1));
  }

  private drop(why: string): void { this.close(); this.onFailed(why); }

  private clear(): void {
    if (this.timer) clearTimeout(this.timer);
    this.timer = null;
    this.ws = null;
    this.inRoom = false;
  }

  close(): void {
    const ws = this.ws;
    this.clear();
    try { ws?.close(); } catch { /* closed */ }
  }
}
