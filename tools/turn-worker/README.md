# TURN login Worker

Online Versus connects the two browsers directly. When their networks block that (some mobile carriers, strict work networks), a **TURN relay** passes the traffic between them. We use **Cloudflare Realtime TURN**. Its logins need a secret API token, so this small Cloudflare Worker hands out short-lived logins and the game asks it before connecting (`TURN_URL` in `scripts/net/peerjs_transport.gd`). If the Worker doesn't answer within 4 seconds, the game connects without it.

## Setup (Cloudflare dashboard)
1. **Realtime > TURN Server > Create**: name it `kingdom-fighters`. Copy the **Turn Token ID** and the **API Token** (shown once).
2. **Workers & Pages > Create > Create Worker**: name it `kf-turn`, Deploy, then **Edit code**, replace everything with `worker.js`, Deploy.
3. In the Worker: **Settings > Variables and Secrets > Add**:
   - `TURN_KEY_ID` (type Secret): the Turn Token ID
   - `TURN_KEY_API_TOKEN` (type Secret): the API Token
   - Optional `ALLOWED_ORIGINS` (type Text): the sites allowed to ask, comma separated. Default `https://rffsilva.github.io`.
4. Open the Worker's URL (`https://kf-turn.<your-subdomain>.workers.dev`) in a browser: it should show `{"iceServers":[...]}`.
5. Put that URL in `TURN_URL`.

To try a Worker without changing the game, add `&kf_turn=<worker url>` to the game's address.
