/** One direct link between two players (scripts/net/peer_link.gd): unordered, may lose packets, opened by trading short texts through the room. */
export interface PeerLink {
  onSignal: (text: string) => void;
  onMessage: (text: string) => void;
  /** The side that `offers` speaks first. */
  start(offers: boolean): void;
  takeSignal(text: string): void;
  isOpen(): boolean;
  isDead(): boolean;
  send(text: string): void;
  poll(): void;
  close(): void;
}

export const ICE_SERVERS = [{ urls: ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"] }];
export const CHANNEL_ID = 1;

// Browser and Node alike (no Buffer in a page).
const b64 = (s: string): string => { let bin = ""; for (const b of new TextEncoder().encode(s)) bin += String.fromCharCode(b); return btoa(bin); };
const unb64 = (s: string): string => { const bin = atob(s); return new TextDecoder().decode(Uint8Array.from(bin, (c) => c.charCodeAt(0))); };

type Pc = RTCPeerConnection;

/**
 * The real link over a WebRTC data channel (scripts/net/webrtc_peer_link.gd). Same signal texts as Godot:
 * "o|"+offer, "a|"+answer, "i|media|index|candidate", each part base64. The channel is negotiated (id 1, unordered, no resends).
 * `make` builds the peer connection (the browser's RTCPeerConnection; tests pass a fake).
 */
export class RtcPeerLink implements PeerLink {
  onSignal: (text: string) => void = () => {};
  onMessage: (text: string) => void = () => {};
  private pc: Pc | null = null;
  private ch: RTCDataChannel | null = null;
  private dead = false;
  private inbox: string[] = [];
  private lateCandidates: RTCIceCandidateInit[] = [];
  private haveRemote = false;

  constructor(private make: (config: RTCConfiguration) => Pc = (c) => new RTCPeerConnection(c)) {}

  start(offers: boolean): void {
    try {
      this.pc = this.make({ iceServers: ICE_SERVERS });
      this.ch = this.pc.createDataChannel("kf", { negotiated: true, id: CHANNEL_ID, ordered: false, maxRetransmits: 0 });
    } catch {
      this.dead = true;
      return;
    }
    this.ch.onmessage = (e) => { if (typeof e.data === "string") this.inbox.push(e.data); };
    this.pc.onicecandidate = (e) => {
      const c = e.candidate;
      if (c) this.onSignal(`i|${b64(c.sdpMid ?? "")}|${c.sdpMLineIndex ?? 0}|${b64(c.candidate)}`);
    };
    if (offers) {
      void this.pc.createOffer().then(async (d) => {
        await this.pc!.setLocalDescription(d);
        this.onSignal("o|" + b64(d.sdp ?? ""));
      }).catch(() => { this.dead = true; });
    }
  }

  takeSignal(text: string): void {
    if (!this.pc || this.dead) return;
    const parts = text.split("|");
    const pc = this.pc;
    if ((parts[0] === "o" || parts[0] === "a") && parts.length === 2) {
      const type = parts[0] === "o" ? "offer" : "answer";
      void (async () => {
        await pc.setRemoteDescription({ type, sdp: unb64(parts[1]!) });
        this.haveRemote = true;
        for (const c of this.lateCandidates.splice(0)) await pc.addIceCandidate(c).catch(() => {});
        if (type === "offer") {
          const d = await pc.createAnswer();
          await pc.setLocalDescription(d);
          this.onSignal("a|" + b64(d.sdp ?? ""));
        }
      })().catch(() => { this.dead = true; });
    } else if (parts[0] === "i" && parts.length === 4) {
      const c: RTCIceCandidateInit = { sdpMid: unb64(parts[1]!), sdpMLineIndex: Number(parts[2]), candidate: unb64(parts[3]!) };
      if (this.haveRemote) void pc.addIceCandidate(c).catch(() => {});
      else this.lateCandidates.push(c);
    }
  }

  isOpen(): boolean { return this.ch !== null && this.ch.readyState === "open"; }

  isDead(): boolean {
    if (this.dead || !this.pc) return true;
    const s = this.pc.connectionState;
    return s === "failed" || s === "closed";
  }

  send(text: string): void { if (this.isOpen()) this.ch!.send(text); }

  poll(): void {
    for (const t of this.inbox.splice(0)) this.onMessage(t);
  }

  close(): void {
    try { this.ch?.close(); this.pc?.close(); } catch { /* already closed */ }
    this.ch = null;
    this.pc = null;
    this.dead = true;
  }
}
