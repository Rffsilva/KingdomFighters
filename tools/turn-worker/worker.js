// Kingdom Fighters TURN login Worker (Cloudflare Workers).
// The game (Online Versus) calls it before connecting; it asks Cloudflare
// Realtime TURN for short-lived logins and returns { iceServers: [...] }.
// The API token stays here as a secret, never in the game's web page.
//
// Secrets: TURN_KEY_ID, TURN_KEY_API_TOKEN (from Realtime > TURN Server).
// Variable (optional): ALLOWED_ORIGINS, comma separated
//   (default: https://rffsilva.github.io).

const TTL_SECONDS = 4 * 60 * 60;

export default {
  async fetch(request, env) {
    const allowed = (env.ALLOWED_ORIGINS || 'https://rffsilva.github.io')
      .split(',').map((o) => o.trim());
    const origin = request.headers.get('Origin') || '';
    const cors = {
      'Access-Control-Allow-Origin': allowed.includes(origin) ? origin : allowed[0],
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Vary': 'Origin',
    };
    if (request.method === 'OPTIONS') return new Response(null, { headers: cors });
    if (request.method !== 'GET') return new Response('Method not allowed', { status: 405, headers: cors });
    // Only the game's own pages get logins.
    if (origin && !allowed.includes(origin)) return new Response('Forbidden', { status: 403, headers: cors });

    const res = await fetch(
      `https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_KEY_ID}/credentials/generate-ice-servers`,
      {
        method: 'POST',
        headers: { Authorization: `Bearer ${env.TURN_KEY_API_TOKEN}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ ttl: TTL_SECONDS }),
      },
    );
    if (!res.ok) return new Response('TURN error', { status: 502, headers: cors });
    const body = await res.json();
    return new Response(JSON.stringify({ iceServers: body.iceServers }), {
      headers: { ...cors, 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
    });
  },
};
