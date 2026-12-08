// The first minutes of a new player, measured: a bot goes from the title screen to the first hit, the first kill, the first level up
// and the first drop, in headless Chromium, and prints each milestone in game seconds (sim ticks / 60; the bot steps the sim in the
// page, so the numbers do not depend on how fast this machine draws). A human is slower than the bot: read the numbers as a floor.
//   node tools/first_minutes.mjs [baseUrl] [class]     (default http://localhost:5173/ barbarian; run `npm run dev` first)
//   PAGE='kingdom.html?fresh=1&theme=0&floor=1&seed=3' skips the title and measures that page (picking the first floor's seed).
//   JSON=1 prints one JSON object; SHOTS=<dir> saves a picture at each milestone.
import { createRequire } from "node:module";
import { mkdirSync } from "node:fs";
const { chromium } = createRequire(import.meta.url)("./playwright_any.cjs");
const base = process.argv[2] ?? "http://localhost:5173/";
const cls = process.argv[3] ?? "barbarian";
const shots = process.env.SHOTS;
if (shots) mkdirSync(shots, { recursive: true });

const INIT = `
const hook=()=>{const m=window.__kingdom; if(!m||m.__hooked) return; m.__hooked=true; const o=m.step.bind(m); m.step=function(inp){window.__SI=inp.constructor; return o(inp)}};
setInterval(hook,50);
const DIRS=[[1,0],[1,1],[0,1],[-1,1],[-1,0],[-1,-1],[0,-1],[1,-1]];
const dirTo=(dx,dy)=>((Math.round(Math.atan2(dy,dx)/(Math.PI/4))%8)+8)%8;
window.__kfm={ticks:0,marks:{}};
const mark=(k)=>{ if(window.__kfm.marks[k]===undefined) window.__kfm.marks[k]=window.__kfm.ticks; };
// Courtyard: walk to a spot's area over a coarse grid that keeps clear of the walls. Returns the spot under the feet.
window.__walkTo=(id,n)=>{const m=window.__kingdom, sc=m.scene; if(!sc||!sc.layout) return {err:'nocourtyard'};
  const C=16, hw=sc.sim.config.arena_half_width, hh=sc.sim.config.arena_half_height, W=Math.ceil(2*hw/C), H=Math.ceil(2*hh/C);
  if(!sc.__grid){const g=new Uint8Array(W*H); for(const r of sc.sim.config.walls){const p=r.position,s=r.size,pad=14;
    for(let y=Math.floor((p.y-pad+hh)/C);y<=Math.floor((p.y+s.y+pad+hh)/C);y++) for(let x=Math.floor((p.x-pad+hw)/C);x<=Math.floor((p.x+s.x+pad+hw)/C);x++) if(x>=0&&y>=0&&x<W&&y<H) g[y*W+x]=1;} sc.__grid=g;}
  let area=null; for(const s of sc.layout.spots()) if(String(s.get('id'))===id) area=s.get('area');
  if(!area) return {err:'nospot'};
  const gx=area.position.x+area.size.x/2, gy=area.position.y+area.size.y-8, g=sc.__grid; // in front of the spot: its middle can be the NPC or a counter
  const cell=(x,y)=>[Math.max(0,Math.min(W-1,Math.floor((x+hw)/C))),Math.max(0,Math.min(H-1,Math.floor((y+hh)/C)))];
  if(!sc.__dist){const d=new Int32Array(W*H).fill(-1); const [tx,ty]=cell(gx,gy); const q=[ty*W+tx]; d[q[0]]=0;
    for(let h=0;h<q.length;h++){const c=q[h],cx=c%W,cy=(c/W)|0; for(const [dx,dy] of DIRS){const nx=cx+dx,ny=cy+dy; if(nx<0||ny<0||nx>=W||ny>=H||d[ny*W+nx]>=0||g[ny*W+nx]) continue;
      if(dx&&dy&&(g[cy*W+nx]||g[ny*W+cx])) continue; d[ny*W+nx]=d[c]+1; q.push(ny*W+nx);}} sc.__dist=d;}
  for(let i=0;i<n;i++){ const f=sc.feet(); if(sc.spot()?.id===id) break;
    const [cx,cy]=cell(f.x,f.y); const d=sc.__dist; let best=-1,bd=d[cy*W+cx]<0?1e9:d[cy*W+cx];
    for(let k=0;k<8;k++){const nx=cx+DIRS[k][0],ny=cy+DIRS[k][1]; if(nx<0||ny<0||nx>=W||ny>=H)continue; const v=d[ny*W+nx]; if(v>=0&&v<bd){bd=v;best=k;}}
    const s=new window.__SI(); s.move_dir=best>=0?dirTo((cx+DIRS[best][0]+0.5)*C-hw-f.x,(cy+DIRS[best][1]+0.5)*C-hh-f.y):dirTo(gx-f.x,gy-f.y);
    m.step(s); window.__kfm.ticks++; }
  return {spot:sc.spot()?.id??null,feet:sc.feet(),ticks:window.__kfm.ticks};
};
// Dungeon: the playtest bot (BFS to the nearest monster, every combat option on, then the chest), with the milestones marked.
window.__fight=(n)=>{const m=window.__kingdom, sc=m.scene; if(!sc||!sc.runner) return {err:'noscene'};
 const map=sc.map, V=map.start_tiles[0].constructor, W=map.size.x,H=map.size.y, half=map.half_size_px(), ts=map.tile_size;
 for(let i=0;i<n;i++){
  if(sc.outcome==='fell'||m.scene!==sc) break;
  const me=sc.sim.fighters[0], px=me.pos.x/100, py=me.pos.y/100, tx=Math.floor((px+half.x)/ts), ty=Math.floor((py+half.y)/ts);
  let target=null, near=1e9, nearest=1e9; const foes=[];
  for(let k=1;k<sc.sim.fighters.length;k++){const f=sc.sim.fighters[k]; if(f.health_milli>0) foes.push(f); if(f.__h0===undefined) f.__h0=f.health_milli; else if(f.health_milli<f.__h0) mark('first_hit');}
  if(sc.runner.kills>0) mark('first_kill');
  if(sc.runner.finished) mark('cleared');
  if(sc.runner.finished){ const t=sc.runner.chest_feature(0).get('tile'); target={x:t.x,y:t.y}; }
  else for(const f of foes){const fx=Math.floor((f.pos.x/100+half.x)/ts), fy=Math.floor((f.pos.y/100+half.y)/ts), d=(fx-tx)**2+(fy-ty)**2; if(d<near){near=d;target={x:fx,y:fy};}}
  for(const f of foes){const d=Math.hypot(f.pos.x/100-px,f.pos.y/100-py); if(d<nearest)nearest=d;}
  if(nearest<400) mark('first_sight');
  const s=new window.__SI(); s.auto_flags=0x7fffffff;
  if(target){
    if(!sc.__dist||sc.__tkey!==target.x+','+target.y||i%20===0){
      const dist=new Int32Array(W*H).fill(-1); const q=[target.y*W+target.x]; dist[q[0]]=0;
      for(let h=0;h<q.length;h++){const c=q[h],cx=c%W,cy=(c/W)|0; for(const [dx,dy] of DIRS){const nx=cx+dx,ny=cy+dy; if(nx<0||ny<0||nx>=W||ny>=H||dist[ny*W+nx]>=0||!map.is_floor(new V(nx,ny))) continue;
        if(dx&&dy&&(!map.is_floor(new V(cx+dx,cy))||!map.is_floor(new V(cx,cy+dy)))) continue; dist[ny*W+nx]=dist[c]+1; q.push(ny*W+nx);}}
      sc.__dist=dist; sc.__tkey=target.x+','+target.y; }
    const dist=sc.__dist; let best=-1,bd=dist[ty*W+tx]<0?1e9:dist[ty*W+tx];
    for(let d=0;d<8;d++){const nx=tx+DIRS[d][0],ny=ty+DIRS[d][1]; if(nx<0||ny<0||nx>=W||ny>=H)continue; const v=dist[ny*W+nx]; if(v>=0&&v<bd){bd=v;best=d;}}
    if(best>=0) best=dirTo((tx+DIRS[best][0]+0.5)*ts-half.x-px,(ty+DIRS[best][1]+0.5)*ts-half.y-py);
    if(sc.__lp&&Math.abs(sc.__lp[0]-px)+Math.abs(sc.__lp[1]-py)<0.3) sc.__stuck=(sc.__stuck||0)+1; else sc.__stuck=0; sc.__lp=[px,py];
    if(sc.__stuck>40) best=(sc.sim.tick>>5)%8;
    s.move_dir=(nearest<110&&!sc.runner.finished)?-1:best;
    if(nearest<260) s.normal=(sc.sim.tick%2===0);
    if(sc.runner.finished&&sc.runner.at_chest(0)) { s.move_dir=-1; mark('at_chest'); }
  }
  m.step(s); window.__kfm.ticks++;
  if(m.character.level>(window.__kfm.level0??(window.__kfm.level0=m.character.level))) mark('level_up');
  if(sc.runner.finished&&sc.runner.at_chest(0)) { mark('cleared'); mark('at_chest'); break; }
 }
 const f0=sc.sim.fighters[0];
 return {tick:sc.sim.tick,hp:f0.health_milli,kills:sc.runner.kills,finished:!!sc.runner.finished,outcome:sc.outcome,atChest:!!(sc.runner.finished&&sc.runner.at_chest(0)),level:m.character.level,foes:sc.sim.fighters.length-1};
};
`;

const errors = [];
const b = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
await p.addInitScript(INIT);
p.on("pageerror", (e) => errors.push(e.message));
const shot = async (name) => { if (shots) await p.screenshot({ path: `${shots}/${name}.png` }); };
const out = { class: cls, clicks: 0, steps: [], seconds: {}, errors };
const step = (s) => out.steps.push(s);
const ready = () => p.waitForFunction(() => window.__kingdom?.scene && window.__SI, null, { timeout: 120000 });
const scene = () => p.evaluate(() => { const m = window.__kingdom; return m.scene?.runner ? "dungeon" : m.scene?.layout ? "courtyard" : "none"; });
const interact = async () => { await p.keyboard.down("KeyP"); await p.waitForTimeout(150); await p.keyboard.up("KeyP"); };

if (process.env.PAGE) { // skip the title: PAGE='kingdom.html?fresh=1&theme=0&floor=1&seed=3' measures one floor
  await p.goto(base + process.env.PAGE, { waitUntil: 'load' });
} else {
// 1. The title screen: Play, a name, a class, Begin.
await p.goto(base + (process.env.TITLE ?? "launcher.html"), { waitUntil: "load" }); // the site build serves the launcher as index.html: TITLE="" there
await p.evaluate(() => localStorage.clear());
await p.reload({ waitUntil: "load" });
await shot("1_title");
await p.getByRole("button", { name: "Play" }).click(); out.clicks++; step("title: Play");
if (await p.locator("input.name").count()) {
  await p.locator("input.name").fill("Testers"); step("type the family name");
  await p.locator(".cls", { hasText: new RegExp(cls, "i") }).click(); out.clicks++; step(`pick ${cls}`);
  await shot("2_creator");
  await p.getByRole("button", { name: "Begin" }).click(); out.clicks++; step("Begin");
}
}
await p.waitForURL(/kingdom\.html/, { timeout: 30000 });
await ready();
await p.waitForFunction(() => window.__kf?.ready, null, { timeout: 120000 }); // the art is loaded and the game loop runs
await p.waitForTimeout(500);
await shot("3_arrival");
out.arrives = await scene();
step(`arrives in: ${out.arrives}`);

// 2. If the game starts in the courtyard, the player must find the Gatekeeper and pick a floor.
if (out.arrives === "courtyard") {
  let w = null;
  for (let i = 0; i < 60 && w?.spot !== "gatekeeper"; i++) w = await p.evaluate(() => window.__walkTo("gatekeeper", 300));
  out.seconds.walk_to_gatekeeper = +(w.ticks / 60).toFixed(1);
  step(`walk to the Gatekeeper: ${out.seconds.walk_to_gatekeeper} s`);
  if (w.spot !== "gatekeeper") errors.push("the bot did not reach the Gatekeeper");
  await interact();
  await p.waitForTimeout(400);
  await shot("4_descent");
  if (process.env.DEBUG) console.log(w, await p.evaluate(() => [window.__kingdom.scene.spot(), window.__kingdom.freeze, window.__kf, document.body.innerText.slice(0, 200)]));
  await p.locator("button.btn:not([disabled])", { hasText: "Floor 1" }).first().click(); out.clicks++; step("Descent: Floor 1");
  await p.waitForFunction(() => window.__kingdom.scene?.runner, null, { timeout: 30000 });
}
const t0 = await p.evaluate(() => (window.__kfm.fight0 = window.__kfm.ticks));
out.seconds.fight_door = +(t0 / 60).toFixed(1);

// 3. The floor: first hit, first kill, the clear, the chest.
let st = null;
for (let i = 0; i < 400; i++) {
  st = await p.evaluate(() => window.__fight(600));
  if (st.err || st.outcome === "fell" || st.atChest) break;
}
await shot("5_chest");
if (st?.atChest) {
  // The chest answers half a second after the floor falls, and the last swing may have carried the fighter out of its reach: walk back and press.
  for (let i = 0; i < 6 && !(await p.evaluate(() => !!window.__kingdom.summary)); i++) {
    await p.waitForTimeout(900);
    await p.evaluate(() => window.__fight(120));
    await interact();
    await p.waitForTimeout(600);
  }
  await shot("6_summary");
  out.summary = await p.evaluate(() => { const s = window.__kingdom.summary; return s && { xp: s.xp, levels: s.levels, gold: s.gold, items: s.items }; });
  await p.evaluate(() => { const k = window.__kfm; if (window.__kingdom.character.level > k.level0 && k.marks.level_up === undefined) k.marks.level_up = k.ticks; if (window.__kingdom.summary?.items?.length) k.marks.first_drop = k.ticks; });
} else errors.push(`the floor did not end at the chest: ${JSON.stringify(st)}`);
const k = await p.evaluate(() => ({ ...window.__kfm, level: window.__kingdom.character.level, drops: window.__kfm.drops ?? null }));
for (const [name, t] of Object.entries(k.marks)) out.seconds[name] = +(t / 60).toFixed(1);
out.level = k.level; out.kills = st?.kills; out.fell = st?.outcome === "fell";
await b.close();

if (process.env.JSON === "1") console.log(JSON.stringify(out));
else {
  console.log(`First minutes, ${cls} (bot, game seconds from arriving in the game):`);
  console.log(`  clicks before playing: ${out.clicks}   arrives in: ${out.arrives}`);
  for (const key of ["walk_to_gatekeeper", "fight_door", "first_sight", "first_hit", "first_kill", "level_up", "first_drop", "cleared", "at_chest"])
    console.log(`  ${key.padEnd(20)} ${out.seconds[key] ?? "never"}`);
  console.log(`  level at the end: ${out.level}   kills: ${out.kills}   fell: ${out.fell}   chest: ${JSON.stringify(out.summary ?? null)}`);
  if (errors.length) console.log("  errors:\n   " + errors.join("\n   "));
}
process.exit(errors.length ? 1 : 0);
