# Dungeon bot: python dungeon_bot.py <class> [theme 0-5] [level]. Walks the floor's tile grid (BFS) to the nearest monster, fights with all combat options on,
# then walks to the chest. Logs RESULT lines; screenshots in shots/.
import sys,time,json
from playwright.sync_api import sync_playwright
cls=sys.argv[1]; theme=sys.argv[2] if len(sys.argv)>2 else "0"; level=sys.argv[3] if len(sys.argv)>3 else "5"
import os
BASE=os.environ.get("KF_BASE","https://play.kingdomfighters.dev/next/")
os.makedirs("logs",exist_ok=True); os.makedirs("shots",exist_ok=True)
log=open(f"logs/dun_{cls}.log","a",encoding="utf-8")
def L(*a):
    s=" ".join(str(x) for x in a).encode("ascii","ignore").decode(); print(f"[dun {cls}]",s,flush=True); log.write(s+"\n"); log.flush()
INIT="""
const hook=()=>{const m=window.__kingdom; if(!m||m.__hooked) return; m.__hooked=true; const o=m.step.bind(m); m.step=function(inp){window.__SI=inp.constructor; return o(inp)}};
setInterval(hook,50);
const DIRS=[[1,0],[1,1],[0,1],[-1,1],[-1,0],[-1,-1],[0,-1],[1,-1]];
window.__bot=(n)=>{const m=window.__kingdom, sc=m.scene; if(!sc||!sc.runner) return {err:'noscene'};
 const map=sc.map; const V=map.start_tiles[0].constructor; const W=map.size.x,H=map.size.y, half=map.half_size_px(), ts=map.tile_size;
 for(let i=0;i<n;i++){
  if(sc.outcome==='fell'||m.scene!==sc) break;
  const me=sc.sim.fighters[0]; const px=me.pos.x/100, py=me.pos.y/100;
  const tx=Math.floor((px+half.x)/ts), ty=Math.floor((py+half.y)/ts);
  let target=null, near=1e9;
  const foes=[]; for(let k=1;k<sc.sim.fighters.length;k++){const f=sc.sim.fighters[k]; if(f.health_milli>0) foes.push(f);}
  if(sc.runner.finished){ const cf=sc.runner.chest_feature(0); const t=cf.get('tile'); target={x:t.x,y:t.y}; }
  else { for(const f of foes){const fx=Math.floor((f.pos.x/100+half.x)/ts), fy=Math.floor((f.pos.y/100+half.y)/ts); const d=(fx-tx)**2+(fy-ty)**2; if(d<near){near=d;target={x:fx,y:fy,f}}} }
  const s=new window.__SI(); s.auto_flags=0x7fffffff;
  let nearest=1e9; for(const f of foes){const d=Math.hypot(f.pos.x/100-px,f.pos.y/100-py); if(d<nearest)nearest=d;}
  if(target){
    // BFS from target over floor tiles, then step downhill from my tile
    if(!sc.__dist||sc.__tkey!==target.x+','+target.y||i%20===0){
      const dist=new Int32Array(W*H).fill(-1); const q=[target.y*W+target.x]; dist[q[0]]=0;
      for(let h=0;h<q.length;h++){const c=q[h],cx=c%W,cy=(c/W)|0; for(const [dx,dy] of DIRS){const nx=cx+dx,ny=cy+dy; if(nx<0||ny<0||nx>=W||ny>=H) continue; if(dist[ny*W+nx]>=0) continue; if(!map.is_floor(new V(nx,ny))) continue;
        if(dx&&dy){ if(!map.is_floor(new V(cx+dx,cy))||!map.is_floor(new V(cx,cy+dy))) continue;}
        dist[ny*W+nx]=dist[c]+1; q.push(ny*W+nx);}}
      sc.__dist=dist; sc.__tkey=target.x+','+target.y; }
    const dist=sc.__dist; let best=-1,bd=dist[ty*W+tx]<0?1e9:dist[ty*W+tx];
    for(let d=0;d<8;d++){const nx=tx+DIRS[d][0],ny=ty+DIRS[d][1]; if(nx<0||ny<0||nx>=W||ny>=H)continue; const v=dist[ny*W+nx]; if(v>=0&&v<bd){bd=v;best=d}}
    if(best>=0){const cx=(tx+DIRS[best][0]+0.5)*ts-half.x, cy=(ty+DIRS[best][1]+0.5)*ts-half.y; const ang=Math.atan2(cy-py,cx-px); best=((Math.round(ang/(Math.PI/4))%8)+8)%8;}
    if(sc.__lp&&Math.abs(sc.__lp[0]-px)+Math.abs(sc.__lp[1]-py)<0.3){sc.__stuck=(sc.__stuck||0)+1}else{sc.__stuck=0} sc.__lp=[px,py];
    if(sc.__stuck>40){ best=(sc.sim.tick>>5)%8; }
    if(!(nearest<110&&!sc.runner.finished)) s.move_dir=best; else s.move_dir=-1;
    if(nearest<260){ s.normal=(sc.sim.tick%2===0); }
    if(sc.runner.finished && sc.runner.at_chest(0)){ s.move_dir=-1; }
  }
  m.step(s);
 }
 const f0=sc.sim.fighters[0];
 return {tick:sc.sim.tick,pos:[Math.round(f0.pos.x/100),Math.round(f0.pos.y/100)],hp:f0.health_milli,kills:sc.runner.kills,finished:!!sc.runner.finished,failed:!!sc.runner.failed,outcome:sc.outcome,atChest:!!(sc.runner.finished&&sc.runner.at_chest(0)),foes:sc.sim.fighters.filter((f,k)=>k>0&&f.health_milli>0).length};
};
"""
with sync_playwright() as p:
    b=p.chromium.launch(channel="chrome",headless=True,args=["--enable-gpu","--ignore-gpu-blocklist","--use-angle=d3d11"])
    pg=b.new_page(viewport={"width":960,"height":540})
    pg.add_init_script(INIT)
    pg.on("pageerror",lambda e:L("PAGEERR",str(e)[:300]))
    pg.on("console",lambda m:L("CONSOLE",m.type,m.text[:200]) if m.type=="error" and "404" not in m.text else None)
    pg.goto(BASE+f"kingdom.html?class={cls}&level={level}&fresh=1&theme={theme}&floor=1&seed=7",wait_until="domcontentloaded")
    pg.wait_for_function("window.__kingdom!==undefined && window.__kingdom.scene && window.__SI!==undefined",timeout=120000)
    pg.wait_for_timeout(1500)
    pg.screenshot(path=f"shots/dun_{cls}_start.png")
    t0=time.time(); last=None; stuck=0
    while time.time()-t0<200:
        st=pg.evaluate("window.__bot(300)"); n=globals().get('n',0)+1
        if n%5==1 or st.get('finished'): L(st)
        if st.get("err"): pg.wait_for_timeout(500); continue
        if st["tick"]==(last or {}).get("tick"): stuck+=1
        last=st
        if int(st["tick"])%3000<300: pg.screenshot(path=f"shots/dun_{cls}_{st['tick']}.png")
        if st["outcome"]=="fell": L("FELL"); pg.screenshot(path=f"shots/dun_{cls}_fell.png"); break
        if st['finished']:
            pg.screenshot(path=f"shots/dun_{cls}_cleared.png"); L('RESULT cleared floor, kills',st['kills'],'hp',st['hp'],'tick',st['tick']); break
        if st["atChest"]:
            pg.keyboard.press("p"); pg.wait_for_timeout(1500); pg.screenshot(path=f"shots/dun_{cls}_chest.png"); L("INTERACT at chest"); break
    L("body:",pg.inner_text("body")[:300].replace("\n"," | "))
    L("RESULT end",st); L("save",pg.evaluate("(()=>{try{const d=JSON.parse(localStorage.getItem('kf.next.save.v2'));const sh=d.slots[d.active];return [sh.level,sh.xp,d.chest.gold]}catch(e){return null}})()"))
    b.close()
