// Runs in the page (read as text by phone_fit.cjs and by Hal's menu.review_e_phone): measures the open menu window, in the DOM.
// Returns { title, win, fitsViewport, scrollers, docScroll, hCut, small, text13, card } for the top Kingdom menu.
() => {
  const lay = document.querySelector(".kf-menu:not([hidden])");
  if (!lay) return null;
  const win = lay.querySelector(".window"), body = lay.querySelector(".body");
  const W = innerWidth, H = innerHeight;
  const wr = win.getBoundingClientRect();
  const vis = (e) => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0 && getComputedStyle(e).visibility !== "hidden"; };
  const scrollers = [];
  for (const e of [win, ...win.querySelectorAll("*")]) {
    const cs = getComputedStyle(e);
    if (/(auto|scroll)/.test(cs.overflowY) && e.scrollHeight > e.clientHeight + 2 && vis(e)) scrollers.push(`${e.tagName.toLowerCase()}.${[...e.classList].join(".")}:${e.clientHeight}/${e.scrollHeight}`);
  }
  const hCut = [];
  for (const e of win.querySelectorAll("*")) {
    if (!vis(e)) continue;
    let sx = false;
    for (let n = e.parentElement; n && n !== lay; n = n.parentElement) { const cs = getComputedStyle(n); if (/(auto|scroll)/.test(cs.overflowX)) { sx = true; break; } }
    if (sx) continue;
    const r = e.getBoundingClientRect();
    if (r.right > wr.right + 2 || r.left < wr.left - 2) hCut.push(`${e.tagName.toLowerCase()}.${[...e.classList].join(".")}`);
  }
  const small = [], text13 = [];
  const touch = matchMedia("(pointer: coarse)").matches;
  for (const e of win.querySelectorAll("[data-f],button")) {
    if (e.hasAttribute("disabled") || !vis(e) || e.closest(".hints")) continue;
    const r = e.getBoundingClientRect();
    if (Math.min(r.width, r.height) < 40 - 0.5) small.push(`${(e.textContent || e.getAttribute("aria-label") || e.className).trim().slice(0, 14)}:${Math.round(r.width)}x${Math.round(r.height)}`);
  }
  for (const e of win.querySelectorAll("*")) {
    if (![...e.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim()) || !vis(e)) continue;
    const s = parseFloat(getComputedStyle(e).fontSize);
    if (s < 13) text13.push(`${e.className}:${s}`);
  }
  // The card: the detail / compare pane. Visible when a good part of it shows inside the body's own window.
  const br = body.getBoundingClientRect();
  const cards = [...win.querySelectorAll(".card, .gl-view, .cmp, .detail")].filter(vis);
  const card = cards.length ? cards.map((c) => { const r = c.getBoundingClientRect(); const top = Math.max(r.top, br.top, 0), bot = Math.min(r.bottom, br.bottom, H); const seen = Math.max(0, bot - top); return { cls: [...c.classList].join("."), top: Math.round(r.top), seen: Math.round(seen), of: Math.round(r.height), ok: seen >= Math.min(r.height, 120) && r.left < W && r.right > 0 }; }) : null;
  const header = win.querySelector("header").getBoundingClientRect();
  return { title: lay.querySelector(".title")?.textContent, touch, win: [Math.round(wr.left), Math.round(wr.top), Math.round(wr.right), Math.round(wr.bottom)], view: [W, H],
    fitsViewport: wr.left >= -1 && wr.top >= -1 && wr.right <= W + 1 && wr.bottom <= H + 1, headerH: Math.round(header.height), bodyH: Math.round(br.height),
    docScroll: document.documentElement.scrollWidth > W + 1 || document.documentElement.scrollHeight > H + 1, scrollers, hCut: [...new Set(hCut)].slice(0, 5), small: small.slice(0, 8), text13: [...new Set(text13)].slice(0, 5), card };
}
