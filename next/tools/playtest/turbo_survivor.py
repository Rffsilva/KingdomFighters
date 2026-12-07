# Survivor leveling bot: python turbo_survivor.py <class> [budget_seconds]. Plays Survivor runs by stepping the mode in a fast in-page loop
# (no rendering), picks cards, kites away from the nearest foe, until the saved fighter is level 5. Needs: pip install playwright, Chrome.
import sys,time,random
from playwright.sync_api import sync_playwright
cls=sys.argv[1]; budget=int(sys.argv[2]) if len(sys.argv)>2 else 1500
import os
BASE=os.environ.get("KF_BASE","https://play.kingdomfighters.dev/next/")
os.makedirs("logs",exist_ok=True); os.makedirs("shots",exist_ok=True)
log=open(f"logs/{cls}.log","a",encoding="utf-8")
def L(*a):
    s=" ".join(str(x) for x in a).encode("ascii","ignore").decode(); print(f"[{cls}]",s,flush=True); log.write(s+"\n"); log.flush()
def sheet(pg):
    return pg.evaluate("(()=>{try{const d=JSON.parse(localStorage.getItem('kf.next.save.v2'));const sh=d.slots[d.active];return [sh.level,sh.xp??null]}catch(e){return null}})()")
INIT="""
const hook=()=>{const m=window.__mode; if(!m||m.__hooked) return; m.__hooked=true; const o=m.step.bind(m); m.step=function(inp){window.__SI=inp.constructor; return o(inp)}};
setInterval(hook,50);
window.__chunk=(n)=>{const m=window.__mode;const dirs=[0,2,4,6];for(let i=0;i<n;i++){
  if(m.overlay.open) break; if(m.run.won||m.run.fell) break;
  const sim=m.sim, me=sim.fighters[0]; let bd=1e18,bf=null; for(let k=1;k<sim.fighters.length;k++){const f=sim.fighters[k]; if(f.health_milli<=0) continue; const d=(f.pos.x-me.pos.x)**2+(f.pos.y-me.pos.y)**2; if(d<bd){bd=d;bf=f}}
  const s=new window.__SI(); let dx=0,dy=0; if(bf&&bd<(500*100)**2){dx=me.pos.x-bf.pos.x; dy=me.pos.y-bf.pos.y;}
  const half=m.cfg.field_half_px*100; const lim=half*0.75; if(Math.abs(me.pos.x)>lim) dx-=Math.sign(me.pos.x)*1e6*(Math.abs(me.pos.x)-lim)/half; if(Math.abs(me.pos.y)>lim) dy-=Math.sign(me.pos.y)*1e6*(Math.abs(me.pos.y)-lim)/half;
  if(dx||dy) s.move_dir=((Math.round(Math.atan2(dy,dx)/(Math.PI/4))%8)+8)%8; else s.move_dir=dirs[Math.floor(m.run.tick/150)%4];
  m.step(s);}
  const f=m.sim.fighters[0];
  return {t:m.run.tick,rl:m.run.run_level,k:m.run.kills,hp:f.health_milli,cards:m.overlay.open,over:!!(m.run.won||m.run.fell),won:!!m.run.won,act:m.run.act}};
"""
with sync_playwright() as p:
    b=p.chromium.launch(channel="chrome",headless=True,args=["--enable-gpu","--ignore-gpu-blocklist","--use-angle=d3d11"])
    pg=b.new_page(viewport={"width":960,"height":540})
    pg.add_init_script(INIT)
    pg.on("pageerror",lambda e:L("PAGEERR",str(e)[:300]))
    pg.on("console",lambda m:L("CONSOLE",m.type,m.text[:200]) if m.type=="error" and "404" not in m.text else None)
    pg.on("crash",lambda: L("PAGE CRASH"))
    pg.goto(BASE,wait_until="networkidle")
    pg.evaluate("localStorage.removeItem('kf.next.save.v1');localStorage.removeItem('kf.next.save.v2')"); pg.reload(wait_until="networkidle")
    pg.click(f"button.cls:has-text('{cls.title()}')"); pg.fill("input[type=text]","T"+cls[:5])
    pg.click("a.mode:has-text('Kingdom')"); pg.wait_for_url("**/kingdom.html*")
    try: pg.wait_for_function("window.__kingdom!==undefined",timeout=120000)
    except Exception as e: L("KINGDOM boot fail",e)
    pg.wait_for_timeout(2500); pg.screenshot(path=f"shots/{cls}_courtyard.png")
    L("save after kingdom visit",sheet(pg))
    t0=time.time(); run=0
    while time.time()-t0<budget:
        lv=sheet(pg)
        if lv and lv[0]>=5: L("REACHED LEVEL",lv); break
        run+=1
        pg.goto(BASE+"survivor.html",wait_until="domcontentloaded")
        try: pg.wait_for_function("window.__mode!==undefined && window.__SI!==undefined",timeout=120000)
        except Exception as e: L("SURVIVOR boot fail",e); break
        L("run",run,"start",lv); n=0
        while time.time()-t0<budget:
            st=pg.evaluate("window.__chunk(1200)"); n+=1
            if n%10==0: L(st); pg.screenshot(path=f"shots/{cls}_surv{run}_{n}.png")
            if st["cards"]:
                pg.wait_for_timeout(450)
                for _ in range(random.randint(0,2)): pg.keyboard.press("ArrowRight")
                pg.keyboard.press("Enter"); pg.wait_for_timeout(100)
            if st["over"]:
                L("run over",st); pg.wait_for_timeout(500); pg.screenshot(path=f"shots/{cls}_surv{run}_end.png"); break
        L("after run save",sheet(pg))
    L("FINAL",sheet(pg))
    b.close()
