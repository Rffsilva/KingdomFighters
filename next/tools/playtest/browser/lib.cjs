const { chromium } = require("../../playwright_any.cjs");
exports.open = async (url, opts = {}) => {
  const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 720 }, ...opts });
  const p = await ctx.newPage();
  const bad = [];
  p.on("pageerror", (e) => bad.push("PAGEERR " + e.message + "\n" + (e.stack || "").split("\n").slice(0, 6).join("\n")));
  p.on("console", (m) => { if (m.type() === "error" && !/Failed to load resource/.test(m.text())) bad.push("CONSOLE " + m.text().slice(0, 300)); });
  p.on("response", (r) => { if (r.status() >= 400 && !/\/art\/|packs\/manifest/.test(r.url())) bad.push("HTTP " + r.status() + " " + r.url()); });
  await p.goto((process.env.KF_BASE || "http://localhost:5199/") + url);
  return { browser, p, bad };
};
