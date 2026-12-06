# Open World bot: python world_bot.py <class> [land]. Walks the open cells (BFS) to each camp and fights what wakes; RESULT line has kills, camps visited.
import sys,time
from playwright.sync_api import sync_playwright
cls=sys.argv[1]; land=sys.argv[2] if len(sys.argv)>2 else "scrapmoor"
import os
BASE=os.environ.get("KF_BASE","https://play.kingdomfighters.dev/next/")
os.makedirs("logs",exist_ok=True); os.makedirs("shots",exist_ok=True)
log=open(f"logs/world_{cls}.log","a",encoding="utf-8")
def L(*a):
    s=" ".join(str(x) for x in a).encode("ascii","ignore").decode(); print(f"[world {cls}]",s,flush=True); log.write(s+"\n"); log.flush()
INIT="""
const hook=()=>{const m=window.__mode; if(!m||m.__hooked) return; m.__hooked=true; const o=m.step.bind(m); m.step=function(inp){window.__SI=inp.constructor; return o(inp)}};
setInterval(hook,50);
window.__wbot=(n)=>{const m=window.__mode, sim=m.sim, map=m.runner.map; const CP=map.cell_px, H=map.half_px;
 if(!m.__open){m.__open=new Set(map.open_cells.map(c=>c.x+','+c.y));}
 const cellOf=(x,y)=>[Math.floor((x+H)/CP),Math.floor((y+H)/CP)];
 const pathNext=(from,to)=>{ // BFS over open cells, returns next cell
   const key=(c)=>c[0]+','+c[1]; const prev=new Map(); const q=[from]; prev.set(key(from),null);
   for(let h=0;h<q.length;h++){const c=q[h]; if(c[0]===to[0]&&c[1]===to[1]) break; for(const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){const nc=[c[0]+dx,c[1]+dy]; const k=key(nc); if(prev.has(k)||!m.__open.has(k)) continue; prev.set(k,c); q.push(nc);} }
   if(!prev.has(key(to))) return null; let c=to; let p=prev.get(key(c)); if(p===null) return to; while(prev.get(key(p))!==null){c=p;p=prev.get(key(p));} return c; };
 for(let i=0;i<n;i++){
  const me=sim.fighters[m.me]; const px=me.pos.x/100, py=me.pos.y/100; let best=null,bd=1e18;
  for(let k=0;k<sim.fighters.length;k++){const f=sim.fighters[k]; if(k===m.me||f.health_milli<=0) continue; const d=(f.pos.x-me.pos.x)**2+(f.pos.y-me.pos.y)**2; if(d<bd){bd=d;best=f}}
  const s=new window.__SI(); s.auto_flags=0x7fffffff;
  const dir8=(dx,dy)=>((Math.round(Math.atan2(dy,dx)/(Math.PI/4))%8)+8)%8;
  const near=best?Math.sqrt(bd)/100:1e9;
  if(near<260){ s.normal=(sim.tick%2===0); }
  if(near<90){ /* in melee, hold */ }
  else if(near<420){ s.move_dir=dir8(best.pos.x/100-px,best.pos.y/100-py); }
  else { // walk the paths to the nearest unvisited camp
    m.__visited=m.__visited||new Set(); let tc=null,td=1e18;
    map.camps.forEach((c,k)=>{ if(m.__visited.has(k)) return; const ce=c.get('center'); const d=Math.hypot(ce.x-px,ce.y-py); if(d<td){td=d;tc=[k,ce]}});
    if(tc){ if(td<300) m.__visited.add(tc[0]);
      const nx=pathNext(cellOf(px,py),cellOf(tc[1].x,tc[1].y));
      let tx=tc[1].x,ty=tc[1].y; if(nx&&!(nx[0]===cellOf(px,py)[0]&&nx[1]===cellOf(px,py)[1])){tx=(nx[0]+0.5)*CP-H; ty=(nx[1]+0.5)*CP-H;}
      s.move_dir=dir8(tx-px,ty-py); }
  }
  m.step(s); }
  const f=sim.fighters[m.me]; return {tick:sim.tick,kills:(m.runner.kills!==undefined?m.runner.kills:null),visited:m.__visited?m.__visited.size:0,hp:f.health_milli,maxhp:f.max_health&&f.max_health()*1000,n:sim.fighters.length,alive:sim.fighters.filter((x,k)=>k!==m.me&&x.health_milli>0).length,pos:[Math.round(f.pos.x/100),Math.round(f.pos.y/100)]};};
"""
with sync_playwright() as p:
    b=p.chromium.launch(channel="chrome",headless=True,args=["--enable-gpu","--ignore-gpu-blocklist","--use-angle=d3d11"])
    pg=b.new_page(viewport={"width":960,"height":540}); pg.add_init_script(INIT)
    pg.on("pageerror",lambda e:L("PAGEERR",str(e)[:300]))
    pg.on("console",lambda m:L("CONSOLE",m.type,m.text[:200]) if m.type=="error" and "404" not in m.text else None)
    pg.goto(BASE+f"world.html?class={cls}&level=5&land={land}&seed=3",wait_until="domcontentloaded")
    try: pg.wait_for_function("window.__mode!==undefined && window.__SI!==undefined",timeout=120000)
    except Exception as e: L("BOOT FAIL",str(e)[:200]); pg.screenshot(path=f"shots/world_{cls}_bootfail.png"); b.close(); sys.exit()
    pg.wait_for_timeout(1500); pg.screenshot(path=f"shots/world_{cls}_{land}_start.png")
    t0=time.time(); n=0
    while time.time()-t0<45:
        st=pg.evaluate("window.__wbot(600)"); n+=1
        if n%4==0: L(st)
        if n%6==0: pg.screenshot(path=f"shots/world_{cls}_{land}_{n}.png")
    L("RESULT",st)
    b.close()
